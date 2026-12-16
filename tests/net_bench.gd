extends Node
## Co-op check with two real game processes (tools/run_net_test.ps1): `-- host` and `-- client` on 127.0.0.1.
## The host hosts a fresh saloon; the client joins and checks: the host's state arrived, the host is shown as a
## RemotePlayer, a purchase is forwarded and paid on the host, a customer the host seats is served through the
## client's puppet (paid on the host), and the client passed out dead drunk is brought round by the host's
## mouth-to-mouth. Each prints "NET CHECK ok|FAIL <what>" lines, then "NET DONE <failures>". With `internet` too: through the router, by the public address.

const PORT := 24599
var role := ""
var fails := 0


func _ready() -> void:
	role = "client" if "client" in OS.get_cmdline_user_args() else "host"
	var checker := Node.new() # survives the change to the game scene
	checker.name = "NetBench"
	checker.set_script(load("res://tests/net_bench_run.gd"))
	checker.set("role", role)
	get_tree().root.add_child.call_deferred(checker)
