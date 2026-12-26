# The crossroads outside the side windows (card #168; docs/run.md, section 3): each window
# shows the road the rope by it takes, by its ruts going off and the sign that road has
# (RoadDef.sign_model, sign_sound). What a window shows is always true.
# It stands where the carriage will halt and slides past with the road, as the stops do
# (game/stop/stop_view.gd). As the carriage takes a side, the night outside swings about it
# once and comes back slowly: the road itself has no bends (game/stage/road_view.gd).
# Decoration (docs/arquitetura.md, section 6): which roads, and on which side, is the core's
# (RunRules.crossroads_at), so a run loaded here shows the same.
# Left out on purpose: a crossroads on a painted road, which has no ground to put ruts on;
# and the art of its own that card #169 brings.
class_name CrossroadsView
extends Node3D

const EXTERIOR := &"Exterior"
## Past this far along the road nothing of it is seen, in metres.
const GONE := 45.0
## The ground the road's things leave free on each side: [distance, radius].
const CLEARINGS := [[6.5, 4.6], [13.0, 3.6], [19.0, 3.4]]
## How far the night swings as the carriage turns, and how long it takes to go and to come
## back, in radians and seconds.
const SWING := 0.3
const SWING_OUT := 1.8
const SWING_BACK := 7.0
const SOUND_DB := -9.0
const SOUND_SIZE := 5.0

@export var stage: Node3D

# What stands outside: {node, along: its place on the ride, root, roads, clear}.
var _here := {}
var _leaving: Array[Dictionary] = []
var _road: StringName = &""
var _swing: Tween


func _ready() -> void:
	if stage != null:
		stage.connect(&"dressed", _clear_all)


func _process(_delta: float) -> void:
	var rules := Game.rules
	if stage == null or rules == null or not stage.call(&"in_3d"):
		_clear_all()
		return
	var taken := rules.state.road
	if taken != _road:
		if taken != &"" and not _here.is_empty():
			_turn(_here["roads"].find(taken))
		_road = taken
	var ahead := rules.road_destination() if rules.on_road() else rules.carriage_node()
	if _here.get("node", &"") != ahead:
		if not _here.is_empty():
			_leaving.append(_here)
		_here = _stand(ahead, rules.crossroads_at(ahead))
	_slide()


## The sign by this window, or null: for the tests.
func sign_by(left: bool) -> StopModel:
	return _here["root"].get_node_or_null(^"Left/Model" if left else ^"Right/Model") as StopModel if not _here.is_empty() else null


func _stand(node: StringName, roads: Array[StringName]) -> Dictionary:
	if roads.is_empty():
		return {}
	var root := Node3D.new()
	root.name = "Crossroads"
	add_child(root)
	var along: float = float(stage.get(&"traveled")) + float(stage.call(&"ride_left"))
	for index: int in 2:
		var side := Node3D.new()
		side.name = "Left" if index == 0 else "Right"
		# A stop's space: x along the window, -z away from the carriage.
		side.rotation.y = PI * 0.5 if index == 0 else -PI * 0.5
		root.add_child(side)
		var road := Game.content.road(roads[index])
		# The game only logs what the catalog refuses.
		if road == null or road.sign_model == null or not ContentDB.check_model(road.id, road.sign_model).is_empty():
			continue
		var model := StopModel.new(road.sign_model)
		side.add_child(model)
		model.settle(Transform3D(side.basis, Vector3.ZERO), along)
		if road.sign_sound != null and not road.sign_model.lights.is_empty():
			var heard := AudioStreamPlayer3D.new()
			heard.name = "Sound"
			heard.stream = road.sign_sound
			heard.bus = EXTERIOR
			heard.volume_db = SOUND_DB
			heard.max_db = SOUND_DB
			heard.unit_size = SOUND_SIZE
			heard.max_distance = GONE
			heard.position = road.sign_model.lights[0].at
			heard.autoplay = true
			side.add_child(heard)
	return {"node": node, "along": along, "root": root, "roads": roads}


func _slide() -> void:
	var clear: Array[Array] = []
	var forks := PackedFloat32Array()
	if not _here.is_empty():
		_put(_here, clear, forks)
	for old: Dictionary in _leaving.duplicate():
		if _place_of(old) < -GONE:
			(old["root"] as Node3D).queue_free()
			_leaving.erase(old)
		else:
			_put(old, clear, forks)
	stage.call(&"cross", forks, clear)


func _put(crossroads: Dictionary, clear: Array[Array], forks: PackedFloat32Array) -> void:
	var z := _place_of(crossroads)
	(crossroads["root"] as Node3D).position.z = z
	forks.append(z)
	for side: float in [-1.0, 1.0]:
		for circle: Array in CLEARINGS:
			clear.append([Vector2(side * float(circle[0]), z), float(circle[1]), Vector2(side * 1.5, z), 1.0])


func _place_of(crossroads: Dictionary) -> float:
	return float(crossroads["along"]) - float(stage.get(&"traveled"))


# The carriage goes along +z: turning to the side of +x (the right window's) swings the
# night the other way.
func _turn(side: int) -> void:
	if side < 0:
		return
	var to := SWING if side == 0 else -SWING
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(_swing_to, 0.0, to, SWING_OUT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_swing.tween_method(_swing_to, to, 0.0, SWING_BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _swing_to(angle: float) -> void:
	rotation.y = angle
	stage.rotation.y = angle


func _clear_all() -> void:
	if _swing != null:
		_swing.kill()
		_swing = null
		_swing_to(0.0)
	if _here.is_empty() and _leaving.is_empty():
		return
	for old: Dictionary in _leaving + ([_here] if not _here.is_empty() else []):
		(old["root"] as Node3D).queue_free()
	_here = {}
	_leaving.clear()
	stage.call(&"cross", PackedFloat32Array(), [] as Array[Array])
