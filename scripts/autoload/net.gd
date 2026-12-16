extends Node
## Co-op (owner request 2026-12-14), Godot high-level multiplayer over ENet as planned in TECHNICAL_ARCHITECTURE.md:
## the host is authoritative. Up to MAX_PLAYERS players; solo is simply no peer.
##
## Host: runs the whole saloon (customers, clock, money, stock, story) like solo. It sends each joining player
##   the save (Game.to_dict) and the live state, then every STATE_EVERY the live state (Game.net_state), every
##   SNAP_EVERY the customers (position, state, order, patience) and the tables' dirt, and every customer spawn
##   / departure. Its own Game is the truth.
## Client: plays in its own copy of the town. Its Game never moves the clock and never saves; every Game mutator
##   it calls (buying, taking a serving, earning...) is forwarded to the host (`forward`, at the top of those
##   functions) and the result comes back with the next state. Its customers are puppets (Customer.puppet) of
##   the host's; serving or calming one sends an intent (customer_action). The story director, staff and spawning
##   are host only: the client sees those people move (StoryMirror) and reads the host's notes (relay_note), but
##   cutscenes, story talks, the tornado's funnel and other props stay on the host's screen.
## Everyone: sends its player's pose POSE_EVERY to the others, who show a RemotePlayer for it (name, held item,
##   on horseback, lying dead drunk: E on it gives mouth-to-mouth, Blackout.revive on that player's machine).

signal peers_changed
signal status_changed(text: String)

const PORT := 24565
const MAX_PLAYERS := 4
const POSE_EVERY := 0.05
const SNAP_EVERY := 0.1
const STATE_EVERY := 0.5
## Game functions a client forwards to the host instead of running (see Game: `if Net.forward(...)`).
const FORWARDED := [
	&"earn", &"spend", &"pay", &"add_xp", &"spend_skill_point", &"finish_minigame", &"record_drink", &"tutorial_event",
	&"buy_furniture", &"buy_buff", &"buy_gear", &"buy_gun", &"groom", &"befriend", &"change_reputation",
	&"record_customer_served", &"hire", &"dismiss", &"record_wrong_drink", &"record_unhappy", &"record_incident",
	&"book_event", &"buy_upgrade", &"buy_servings", &"buy_ingredient", &"buy_container", &"start_mix", &"take_serving",
	&"order_crate", &"collect_parcels", &"buy_license", &"deposit", &"withdraw", &"borrow", &"repay", &"rest", &"donate",
	&"open_saloon", &"last_call", &"next_day", &"set_saloon_name", &"add_stain", &"scrub_stain", &"pay_installment",
	&"repair_table", &"courier", &"record_arrival", &"pact_offer", &"pact_choice", &"mine_gold", &"gamble",
	&"iduna_start", &"iduna_recruit", &"iduna_finish", &"buy_seed", &"garden_plant", &"garden_water", &"garden_harvest",
	&"roll_joint", &"weed_answer", &"take_doc_gift", &"take_curio", &"bond_advance", &"place_item", &"remove_placed",
]

var my_name := "Cowboy"
var names := {} ## peer id -> player name (everyone, the host included)
var world: Node = null ## the SaloonWorld in play (set by SaloonWorld), null in the menus
var remote := {} ## peer id -> RemotePlayer in `world`
var mirror: StoryMirror ## client: the host's staff and story people
var _applying := false
var _asker := 0 ## host: the guest whose request is running
var _notes := {} ## client: note text -> when it was last shown (ms)
var _pose_t := 0.0
var _snap_t := 0.0
var _state_t := 0.0
var _next_customer := 1
var _welcomed := false
## UPnP (owner 2026-12-14: "I don't want to open my ports"): hosting asks the router to forward PORT by itself.
var upnp_enabled := true ## off in headless runs (tests, benches): no router is touched
var public_address := "" ## the host's internet address once the router opened the port ("" = not known)
var router_state := "" ## "", "trying", "open", "failed", "cgnat"
var _upnp: UPNP
var _upnp_port := 0
var _upnp_thread: Thread


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void:
		_drop_peer()
		status_changed.emit(tr("NET_FAILED")))
	multiplayer.server_disconnected.connect(_on_server_gone)
	upnp_enabled = DisplayServer.get_name() != "headless" and OS.get_environment("CAPTURE_ONLY") == ""


# ---------------------------------------------------------------- session
func active() -> bool:
	return multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) \
		and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func is_host() -> bool:
	return active() and multiplayer.is_server()


func is_client() -> bool:
	return active() and not multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id() if active() else 1


func player_count() -> int:
	return names.size() if active() else 1


func host(port := PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		status_changed.emit(tr("NET_HOST_FAILED") % port)
		return err
	multiplayer.multiplayer_peer = peer
	names = {1: my_name}
	_next_customer = 1
	_partners()
	status_changed.emit(tr("NET_HOSTING") % port)
	peers_changed.emit()
	open_router(port)
	return OK


## Asks the router (UPnP) to forward `port` (UDP) to this machine, on a thread: discovery takes up to ~2 s.
## The result comes back in _router_done: a notice with the address friends type in, or why it failed.
func open_router(port: int) -> void:
	if not upnp_enabled or router_state == "trying":
		return
	router_state = "trying"
	public_address = ""
	status_changed.emit(tr("NET_ROUTER_TRYING"))
	_upnp_thread = Thread.new()
	_upnp_thread.start(_router_work.bind(port))


## On the thread. Returns the UPNP that holds the mapping (null = none), so closing the game can undo it.
func _router_work(port: int) -> UPNP:
	var u := UPNP.new()
	var err := u.discover(2000, 2, "InternetGatewayDevice")
	var gw := u.get_gateway() if err == UPNP.UPNP_RESULT_SUCCESS else null
	if gw == null or not gw.is_valid_gateway():
		_router_done.call_deferred(null, port, "")
		return null
	u.delete_port_mapping(port, "UDP") # a mapping left by a crashed session
	if u.add_port_mapping(port, port, "How To Drink", "UDP", 0) != UPNP.UPNP_RESULT_SUCCESS:
		_router_done.call_deferred(null, port, "")
		return null
	_router_done.call_deferred(u, port, u.query_external_address())
	return u


func _router_done(u: UPNP, port: int, address: String) -> void:
	if _upnp_thread:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	if not is_host(): # left meanwhile
		if u:
			u.delete_port_mapping(port, "UDP")
		router_state = ""
		return
	_upnp = u
	_upnp_port = port if u else 0
	public_address = address
	if u == null:
		router_state = "failed"
		_router_notice(tr("NET_ROUTER_FAILED"))
	elif address == "" or is_private_address(address):
		router_state = "cgnat"
		_router_notice(tr("NET_ROUTER_CGNAT"))
	else:
		router_state = "open"
		_router_notice(tr("NET_ROUTER_OPEN") % address)


func _router_notice(text: String) -> void:
	status_changed.emit(text)
	if world and is_instance_valid(world):
		Game.notify(text)
	else:
		_router_pending = text


var _router_pending := "" ## a router notice that came before the town was up (shown by world_ready)


## A private, carrier-grade NAT or link-local IPv4: not reachable from the internet.
static func is_private_address(a: String) -> bool:
	var p := a.split(".")
	if p.size() != 4:
		return false
	var x := int(p[0])
	var y := int(p[1])
	return x == 10 or x == 127 or (x == 192 and y == 168) or (x == 172 and y >= 16 and y <= 31) \
		or (x == 100 and y >= 64 and y <= 127) or (x == 169 and y == 254)


func _close_router() -> void:
	if _upnp and _upnp_port > 0:
		_upnp.delete_port_mapping(_upnp_port, "UDP")
	_upnp = null
	_upnp_port = 0
	_router_pending = ""
	public_address = ""
	if router_state != "trying":
		router_state = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if _upnp_thread and _upnp_thread.is_started():
			var u: UPNP = _upnp_thread.wait_to_finish()
			_upnp_thread = null
			if u and _upnp == null: # closed before _router_done ran
				_upnp = u
				_upnp_port = PORT
		_close_router()


func join(address: String, port := PORT) -> Error:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges() if address.strip_edges() != "" else "127.0.0.1", port)
	if err != OK:
		status_changed.emit(tr("NET_FAILED"))
		return err
	multiplayer.multiplayer_peer = peer
	_welcomed = false
	status_changed.emit(tr("NET_JOINING") % address)
	return OK


func leave() -> void:
	_close_router()
	if multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	_drop_peer()


func _drop_peer() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	names = {}
	for id: int in remote.keys():
		if is_instance_valid(remote[id]):
			remote[id].queue_free()
	remote = {}
	_partners()
	peers_changed.emit()


## This machine's LAN addresses (IPv4), shown to the host so friends can type one in. Captures show an example
## address instead (no real address in the repository's screenshots).
static func local_addresses() -> Array:
	if OS.get_environment("CAPTURE_ONLY") != "":
		return ["192.168.1.20"]
	var out := []
	for a: String in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out


func _partners() -> void:
	Blackout.coop_partners = maxi(0, player_count() - 1)


func _on_peer_connected(id: int) -> void:
	if is_host():
		status_changed.emit(tr("NET_PLAYER_JOINED") % player_count())


func _on_peer_disconnected(id: int) -> void:
	if names.has(id):
		if world:
			Game.notify(tr("NET_LEFT") % String(names[id]))
		names.erase(id)
	if remote.has(id):
		if is_instance_valid(remote[id]):
			remote[id].queue_free()
		remote.erase(id)
	_partners()
	if is_host():
		_names.rpc(names)
	peers_changed.emit()


func _on_connected() -> void:
	_hello.rpc_id(1, my_name)


func _on_server_gone() -> void:
	_drop_peer()
	status_changed.emit(tr("NET_HOST_LEFT"))
	if world and world.is_inside_tree():
		Game.ui_blocking = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


@rpc("any_peer", "reliable")
func _hello(player_name: String) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	names[id] = player_name.strip_edges().substr(0, 20) if player_name.strip_edges() != "" else "Cowboy"
	_partners()
	_names.rpc(names)
	_welcome.rpc_id(id, Game.to_dict(), Game.net_state(), _customer_list())
	if world:
		Game.notify(tr("NET_JOINED") % String(names[id]))
	peers_changed.emit()


@rpc("authority", "reliable")
func _names(all: Dictionary) -> void:
	names = all
	_partners()
	peers_changed.emit()


## The client joins the host's game: its save and live state, then the town is built. On the first morning the newcomer
## rides in with the arrival cinematic too, like the host.
@rpc("authority", "reliable")
func _welcome(save: Dictionary, state: Dictionary, customers: Array) -> void:
	_welcomed = true
	Game.from_dict(save)
	Game.apply_net_state(state)
	Game.intro_pending = first_morning()
	_pending_customers = customers
	status_changed.emit(tr("NET_JOINED_GAME"))
	await LoadingScreen.open(get_tree(), "saloon_night", "LOAD_TITLE")
	if not active(): # the host left meanwhile: _on_server_gone goes back to the menu
		LoadingScreen.done()
		return
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## Day 1, before the doors open.
static func first_morning() -> bool:
	return Game.day == 1 and Game.phase == Game.Phase.PREP


var _pending_customers := []


## Called by SaloonWorld once it is built: clients create the host's customers already in the saloon.
func world_ready(w: Node) -> void:
	world = w
	remote = {}
	mirror = null
	if is_client():
		mirror = StoryMirror.new()
		mirror.name = "StoryMirror"
		w.add_child(mirror)
	if _router_pending != "":
		if is_host():
			Game.notify.call_deferred(_router_pending)
		_router_pending = ""
	if is_client():
		_spawn_pending()
		_want_customers.rpc_id(1) # any that arrived while this town was being built


func _spawn_pending() -> void:
	var pending := _pending_customers
	_pending_customers = []
	for c: Array in pending:
		_c_spawn(c[0], c[1], c[2], c[3], c[4], c[5], c[6])


@rpc("any_peer", "reliable")
func _want_customers() -> void:
	if is_host():
		_c_list.rpc_id(multiplayer.get_remote_sender_id(), _customer_list())


@rpc("authority", "reliable")
func _c_list(customers: Array) -> void:
	_pending_customers.append_array(customers)
	if world:
		_spawn_pending()


func world_gone(w: Node) -> void:
	if world == w:
		world = null
		remote = {}


# ---------------------------------------------------------------- game state
## Client side of Game's mutators: true = sent to the host, the caller does nothing locally.
func forward(method: StringName, args: Array = []) -> bool:
	if not is_client() or _applying:
		return false
	_request.rpc_id(1, method, args)
	return true


@rpc("any_peer", "reliable")
func _request(method: StringName, args: Array) -> void:
	if not is_host() or not method in FORWARDED:
		return
	_asker = multiplayer.get_remote_sender_id()
	Game.callv(method, args)
	_asker = 0
	_state_t = STATE_EVERY # the result goes out at once


@rpc("authority", "reliable")
func _state(state: Dictionary) -> void:
	_applying = true
	Game.apply_net_state(state)
	_applying = false


@rpc("authority", "reliable")
func _day_ended(report: Dictionary) -> void:
	_applying = true
	Game.day_ended.emit(report)
	_applying = false


func _process(delta: float) -> void:
	if not active() or world == null or not is_instance_valid(world):
		return
	_pose_t += delta
	if _pose_t >= POSE_EVERY:
		_pose_t = 0.0
		var p: Player = world.get("player")
		if p:
			_pose.rpc(p.global_position, p.rotation.y, p.held, p.mount != null, p.crouching, p.blackout.down if p.blackout else false,
				Vector2(p.velocity.x, p.velocity.z).length(), p.high)
	if is_host():
		_snap_t += delta
		if _snap_t >= SNAP_EVERY:
			_snap_t = 0.0
			_c_snap.rpc(_customer_snaps(), _table_dirt())
			_m_snap.rpc(StoryMirror.collect(world).map(StoryMirror.snap))
		_state_t += delta
		if _state_t >= STATE_EVERY:
			_state_t = 0.0
			_state.rpc(Game.net_state())


## Host: the day summary opens on every screen.
func day_ended(report: Dictionary) -> void:
	if is_host() and not _applying:
		_day_ended.rpc(report)


# ---------------------------------------------------------------- players
@rpc("any_peer", "unreliable_ordered")
func _pose(pos: Vector3, yaw: float, held: String, mounted: bool, crouch: bool, down: bool, speed: float, high := 0.0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if world == null or not is_instance_valid(world) or id == my_id():
		return
	var rp: RemotePlayer = remote.get(id)
	if rp == null or not is_instance_valid(rp):
		rp = RemotePlayer.make(id, String(names.get(id, "Cowboy")))
		world.add_child(rp)
		rp.global_position = pos
		remote[id] = rp
	rp.apply(pos, yaw, held, mounted, crouch, down, speed)
	rp.visual.set_red_eyes(clampf((high - Player.RED_EYES_FROM + 0.4) / 0.8, 0.0, 1.0) if high >= Player.RED_EYES_FROM else 0.0)


## Mouth-to-mouth on a remote player lying dead drunk (RemotePlayer's prompt): their machine brings them round.
func revive(id: int) -> void:
	if active():
		_revive.rpc_id(id, String(names.get(my_id(), my_name)))


@rpc("any_peer", "reliable")
func _revive(by_name: String) -> void:
	var p: Player = world.get("player") if world else null
	if p and p.blackout and p.blackout.revive(self):
		Game.notify_minor(tr("NET_CPR_BY") % by_name)


## A free dart I threw (DartThrow.use): the others fly the same dart on their machine (it can hit them).
func dart(from: Vector3, vel: Vector3) -> void:
	if active():
		_dart.rpc(from, vel)


@rpc("any_peer", "reliable")
func _dart(from: Vector3, vel: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if world == null or not is_instance_valid(world) or id == my_id():
		return
	DartThrow.remote_throw(world, from, vel, String(names.get(id, "Cowboy")), remote.get(id))


## Something I threw (drop key): the others see the same item fly and land on their copy of the world.
func throw_item(item: String, from: Vector3, vel: Vector3) -> void:
	if active():
		_throw_item.rpc(item, from, vel)


@rpc("any_peer", "reliable")
func _throw_item(item: String, from: Vector3, vel: Vector3) -> void:
	if world == null or not is_instance_valid(world) or multiplayer.get_remote_sender_id() == my_id():
		return
	var vis := Player.make_item_visual(item)
	if vis == null:
		return
	world.add_child(vis)
	vis.global_position = from
	ThrownItem.launch(vis, world, vel, not Smoking.is_smoke(item), Contact.item_kind(item))


## A slap I landed on a customer, a townsman or the staff: the others replay it on their copy (same hit count,
## same knock-out). Sent as the path under the world: Customers/C3, R_amos, Staff/Staff_waiter.
func slap(c: Node, dir: Vector3) -> void:
	if active() and world != null and is_instance_valid(world) and (c is Customer or c is Resident or c is Staff):
		_slap.rpc(String(world.get_path_to(c)), dir)


@rpc("any_peer", "reliable")
func _slap(path: String, dir: Vector3) -> void:
	if world == null or not is_instance_valid(world) or multiplayer.get_remote_sender_id() == my_id():
		return
	var c := world.get_node_or_null(NodePath(path)) as Node3D
	if c:
		Slap.hit(c, dir)


## A thirsty train passenger (Train.WindowPassenger) was served here: the others mark the same one.
func train_served(i: int) -> void:
	if active():
		_train_served.rpc(i)


@rpc("any_peer", "reliable")
func _train_served(i: int) -> void:
	var t: Train = world.get_node_or_null("Train") as Train if world != null and is_instance_valid(world) else null
	if t and multiplayer.get_remote_sender_id() != my_id():
		t.served_remote(i)


# ---------------------------------------------------------------- customers
## Host: a unique name for a new customer, the same node name on every machine.
func name_customer(c: Node) -> void:
	c.name = "C%d" % _next_customer
	_next_customer += 1


func customer_spawned(c: Customer) -> void:
	if is_host():
		_c_spawn.rpc(String(c.name), c.type_id, int(c.get_meta("seed", 0)), c.position, c.arch_override, c.display_name,
			String(c.data.get("drink", "")))


func _customer_list() -> Array:
	var out := []
	if world and world.get("customers"):
		for c in world.customers.get_children():
			if c is Customer and not c.is_queued_for_deletion():
				out.append([String(c.name), c.type_id, int(c.get_meta("seed", 0)), c.global_position, c.arch_override, c.display_name, String(c.data.get("drink", ""))])
	return out


@rpc("authority", "reliable")
func _c_spawn(cname: String, type_id: String, seed_value: int, pos: Vector3, arch: String, display: String, drink: String) -> void:
	if world == null or not is_instance_valid(world):
		_pending_customers.append([cname, type_id, seed_value, pos, arch, display, drink]) # the town is still loading
		return
	if world.customers.has_node(cname):
		return
	var c := Customer.new()
	c.puppet = true
	c.name = cname
	c.arch_override = arch
	c.display_name = display
	c.setup(world, type_id, seed_value)
	if drink != "":
		c.data.drink = drink
	c.position = pos
	world.customers.add_child(c)


func _customer_snaps() -> Array:
	var out := []
	for c in world.customers.get_children():
		if c is Customer and not c.is_queued_for_deletion():
			out.append((c as Customer).net_snap())
	return out


func _table_dirt() -> Array:
	var out := []
	for t in world.get("tables"):
		out.append(t.dirty)
	return out


@rpc("authority", "unreliable_ordered")
func _c_snap(snaps: Array, dirt: Array) -> void:
	if world == null or not is_instance_valid(world):
		return
	var seen := {}
	for s: Array in snaps:
		seen[s[0]] = true
		var c := world.customers.get_node_or_null(NodePath(String(s[0]))) as Customer
		if c:
			c.net_apply(s)
	for c in world.customers.get_children():
		if c is Customer and c.puppet and not seen.has(String(c.name)):
			c.net_missing()
	var tables: Array = world.get("tables")
	for i in mini(dirt.size(), tables.size()):
		if tables[i].dirty != bool(dirt[i]):
			tables[i].set_dirty(bool(dirt[i]))


## Client: an action on a puppet customer, done by the host on the real one ("deliver" a drink, sell a "smoke").
func customer_action(c: Customer, kind: String, arg: String) -> void:
	_c_act.rpc_id(1, String(c.name), kind, arg)


@rpc("any_peer", "reliable")
func _c_act(cname: String, kind: String, arg: String) -> void:
	if not is_host() or world == null:
		return
	var c := world.customers.get_node_or_null(NodePath(cname)) as Customer
	if c == null:
		return
	match kind:
		"incident": # a guest settles a troublemaker; duels stay with the host
			if arg in ["calm", "escort", "sheriff"] and c.state == Customer.State.ROWDY:
				Game.notify(c.resolve_incident(arg))
		"deliver":
			c.deliver(arg, 1.0)
		"smoke":
			if c.state == Customer.State.CONSUMING and c.smoke_want == arg:
				c.smoke_sold(arg)


# ---------------------------------------------------------------- the host's people and notes
@rpc("authority", "unreliable_ordered")
func _m_snap(snaps: Array) -> void:
	if world == null or not is_instance_valid(mirror):
		return
	var ask := mirror.apply(snaps)
	if not ask.is_empty():
		_want_looks.rpc_id(1, ask)


@rpc("any_peer", "reliable")
func _want_looks(ids: Array) -> void:
	if not is_host() or world == null:
		return
	var to := multiplayer.get_remote_sender_id()
	for v: CharacterVisual in StoryMirror.collect(world):
		if v.get_instance_id() in ids:
			_m_look.rpc_id(to, v.get_instance_id(), v.look, v.global_position, v.global_rotation.y, StoryMirror.label_of(v, world))


@rpc("authority", "reliable")
func _m_look(id: int, look: Dictionary, pos: Vector3, yaw: float, text: String) -> void:
	if world and is_instance_valid(mirror):
		mirror.add_person(id, look, pos, yaw, text)


## Host: an important note goes to every guest, a minor one only to the guest whose action caused it. Notes are
## written in the host's language.
func relay_note(text: String, important: bool) -> void:
	if text == "" or not active():
		return
	if is_client():
		_notes[text] = Time.get_ticks_msec()
	elif important:
		_note.rpc(text)
	elif _asker != 0:
		_note.rpc_id(_asker, text)


@rpc("authority", "reliable")
func _note(text: String) -> void:
	if Time.get_ticks_msec() - int(_notes.get(text, -10000)) < 3000: # already said here
		return
	Game.notify(text)


## Client: a dirty table cleared (its mugs are now in this player's hands).
func table_cleared(t: Node) -> void:
	if is_client() and world:
		_t_clear.rpc_id(1, (world.get("tables") as Array).find(t))


@rpc("any_peer", "reliable")
func _t_clear(i: int) -> void:
	if is_host() and world and i >= 0 and i < (world.get("tables") as Array).size():
		world.tables[i].set_dirty(false)
