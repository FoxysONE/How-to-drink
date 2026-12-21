extends Node3D

const STYLES := {
	"cactus_fizz": [0.115, 0.035, 0.026, "6eae59", "bedfa3"],
	"sarsaparilla": [0.073, 0.043, 0.039, "653b25", "f7dfb4"],
	"golden_dust": [0.052, 0.031, 0.023, "b56b27", "ffda76"],
}

var _motes: Array[MeshInstance3D] = []
var _foam: MeshInstance3D
var _gold := false
var _height: float
var _time := 0.0


func _init(drink: String) -> void:
	var style: Array = STYLES[drink]
	_height = style[0]
	var rim: float = style[1]
	var base: float = style[2]
	var body := Color(style[3])
	var accent := Color(style[4])
	_gold = drink == "golden_dust"
	_band(base, rim, _height, 0.0, body)
	_band(base + 0.002, base + 0.002, 0.006, -0.001, body.darkened(0.35))
	_band(rim + 0.002, rim + 0.002, 0.004, _height - 0.004, accent)
	_band(rim - 0.003, rim - 0.005, 0.003, _height, accent.darkened(0.25))
	match drink:
		"sarsaparilla":
			var handle := TorusMesh.new()
			handle.inner_radius = 0.015
			handle.outer_radius = 0.024
			handle.rings = 12
			handle.ring_segments = 6
			var grip := _piece(handle, body.lightened(0.18), Vector3(0.047, _height * 0.54, 0))
			grip.rotation.x = PI / 2
			_foam = _band(rim - 0.003, rim - 0.008, 0.009, _height + 0.002, accent)
		_:
			var mote := SphereMesh.new()
			mote.radius = 0.0027 if drink == "cactus_fizz" else 0.0017
			mote.height = 2.0 * mote.radius
			mote.radial_segments = 5
			mote.rings = 3
			for i in 5:
				_motes.append(_piece(mote, accent, Vector3.ZERO, 0.4))
			_process(0.0)


func _process(delta: float) -> void:
	_time += delta * Settings.motion
	if _foam:
		_foam.rotation.z = sin(_time * 4.0) * 0.035
	for i in _motes.size():
		var phase := fposmod(_time * 1.4 + i * 0.23, 1.0)
		var angle := i * TAU / _motes.size() + _time * 1.2
		var rise := 0.006 + 0.003 * sin(angle * 2.0) if _gold else 0.004 + phase * 0.026
		_motes[i].position = Vector3(cos(angle) * 0.018, _height + rise, sin(angle) * 0.018)
		_motes[i].scale = Vector3.ONE * (0.25 + 0.75 * sin(phase * PI))


func _band(bottom: float, top: float, height: float, y: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 0
	return _piece(mesh, color, Vector3(0, y + height * 0.5, 0))


func _piece(mesh: Mesh, color: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = Visuals.material(color, glow)
	piece.position = at
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece
