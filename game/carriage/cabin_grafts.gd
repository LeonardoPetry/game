# Temporary carved fittings for #164. The rules own the gaze and catches.
class_name CabinGrafts
extends Node3D

var _eye: Node3D
var _pupil: Node3D
var _arm: Node3D
var _lids: Array[MeshInstance3D] = []
var _elapsed := 0.0
var _bite := 0.0


func _ready() -> void:
	name = "Grafts"
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	_refresh()


func _refresh() -> void:
	var token := Game.rules.graft if Game.rules != null else &""
	if token == ChooseGraft.LAMP and _eye == null:
		_build_eye()
	if token == ChooseGraft.GLOVE and _arm == null:
		_build_arm()
	if _eye != null:
		_eye.visible = token == ChooseGraft.LAMP
	if _arm != null:
		_arm.visible = token == ChooseGraft.GLOVE
	set_process(token == ChooseGraft.LAMP or token == ChooseGraft.GLOVE)


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.ARM_KEPT:
		_bite = 1.0


func _process(delta: float) -> void:
	if Game.rules == null:
		return
	_elapsed += delta
	if _eye != null and _eye.visible:
		var inward := Game.rules.eye_inward
		var open := Game.rules.ringmaster_bows() or inward
		var blink := 1.0 - pow(maxf(cos(_elapsed * 1.5), 0.0), 90.0)
		var gap := (0.064 if open else 0.013) * blink
		for i: int in 2:
			_lids[i].position.y = lerpf(_lids[i].position.y, (gap + 0.027) * (1 if i else -1), minf(1.0, delta * 16.0))
		var camera := get_viewport().get_camera_3d()
		var gaze := Vector3(-0.060, 0, 0.055)
		if inward and camera != null:
			gaze = _eye.to_local(camera.global_position).normalized() * 0.064
			gaze.z = 0.064
		_pupil.position = _pupil.position.lerp(gaze, minf(1.0, delta * 6.0))
	if _arm != null and _arm.visible:
		_bite = maxf(0.0, _bite - delta)
		_arm.rotation.z = 0.12 * sin(_elapsed * 1.8) + 0.48 * sin(_bite * PI)


func _build_eye() -> void:
	_eye = Node3D.new()
	add_child(_eye)
	_eye.position = Vector3(-0.72, 1.38, -0.92)
	_part(_eye, Vector3.ZERO, Vector3(0.17, 0.115, 0.05), "422418")
	_part(_eye, Vector3(0, 0, 0.032), Vector3(0.116, 0.062, 0.038), "df9b46", true)
	_pupil = Node3D.new()
	_eye.add_child(_pupil)
	_pupil.position.z = 0.064
	_part(_pupil, Vector3.ZERO, Vector3(0.045, 0.051, 0.012), "8c4516", true)
	_part(_pupil, Vector3(0, 0, 0.009), Vector3(0.018, 0.044, 0.008), "100804")
	_part(_pupil, Vector3(-0.009, 0.017, 0.018), Vector3.ONE * 0.009, "ffd884", true)
	for side: int in [-1, 1]:
		_lids.append(_part(_eye, Vector3(0, side * 0.04, 0.083), Vector3(0.137, 0.043, 0.022), "653423"))
		for rib: int in 3:
			var splinter := _part(_eye, Vector3(side * (0.07 + rib * 0.023), side * 0.086, -0.011), Vector3(0.016, 0.125 - rib * 0.019, 0.026), "643a24")
			splinter.rotation.z = -0.3 - rib * 0.21


func _build_arm() -> void:
	_arm = Node3D.new()
	add_child(_arm)
	_arm.position = Vector3(0.88, 1.83, 0.19)
	_part(_arm, Vector3(0, -0.085, 0), Vector3(0.055, 0.139, 0.057), "653923")
	_part(_arm, Vector3(-0.071, -0.194, 0), Vector3(0.122, 0.042, 0.039), "784328").rotation.z = 0.22
	_part(_arm, Vector3(-0.19, -0.218, 0), Vector3(0.065, 0.033, 0.054), "3e251a")
	for finger: int in 4:
		_part(_arm, Vector3(-0.257, -0.201, (finger - 1.5) * 0.023), Vector3(0.044, 0.012, 0.01), "593321").rotation.z = -0.62
	_part(_arm, Vector3(-0.205, -0.196, 0.053), Vector3(0.038, 0.014, 0.015), "593321").rotation.z = -0.75


static func _part(root: Node3D, at: Vector3, radii: Vector3, tint: String, lit := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 8
	part.mesh = shape
	part.scale = radii * 2.0
	part.position = at
	var surface := StandardMaterial3D.new()
	surface.albedo_color = Color(tint)
	surface.emission_enabled = lit
	surface.emission = surface.albedo_color * 0.48
	part.material_override = surface
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	return part
