# Who sits round the refuge's fire (card #133; docs/brainstorm.md, "O
# acampamento em 3D"): one model on a log for each recruit the core says is at
# the fogueira (RunRules.at_fire). It reconciles with the core on every state
# change, as the bench does (game/carriage/bench_riders.gd), so a run loaded at
# the refuge shows who it should. The log of whoever sits is no seat for the
# player any more: using it talks to them (game/carriage/posts.gd).
# Which log is whose is only this screen's: no rule asks, and it is not saved.
# Left out on purpose: whoever has no model yet (VisitorDef.body) is not shown
# and leaves the log free, and choosing here who goes on the next expedition,
# which the map asks as the carriage sets out (game/map/who_goes.gd).
class_name FireCircle
extends Node3D

## Where the hips go, from the log's place on the ground. Never lower than it:
## the model's boots stand at its own zero.
const HIPS := Vector3(0.0, 0.0, 0.02)
## What the sight finds of someone seated, over the log's place: from the ground
## to over the head, and ahead past the lap (SeatedRider.LAP), whose body would
## stop the sight first.
const PICK := AABB(Vector3(-0.375, 0.0, -0.6), Vector3(0.75, 1.3, 0.925))

## The logs in the order they are taken.
var seats: Array[Area3D] = []

var _riders: Dictionary[StringName, SeatedRider] = {}
var _seats: Dictionary[StringName, Area3D] = {}
# What the sight finds of a free log, to put back.
var _free_pick: Dictionary[Area3D, AABB] = {}


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for rider: SeatedRider in _riders.values():
		rider.player_eyes = camera.global_position


## Who is seen at the fire.
func shown() -> Array[StringName]:
	return _riders.keys()


func rider_of(visitor_id: StringName) -> SeatedRider:
	return _riders.get(visitor_id)


func seat_of(visitor_id: StringName) -> Area3D:
	return _seats.get(visitor_id)


func _refresh() -> void:
	var sitting: Array[StringName] = []
	if Game.rules != null:
		# Whoever already took the bench to leave is seen there, not in both places.
		var aboard := Game.rules.travellers(VisitorInstance.INSIDE)
		sitting = Game.rules.at_fire().filter(func(id: StringName) -> bool: return not aboard.has(id))
	for visitor_id: StringName in _riders.keys():
		if not sitting.has(visitor_id):
			_leave(visitor_id)
	for visitor_id: StringName in sitting:
		var body := BenchRiders.body_of(visitor_id)
		if _riders.has(visitor_id) or body == null:
			continue
		for seat: Area3D in seats:
			if not _seats.values().has(seat):
				_sit(visitor_id, body, seat)
				break


func _sit(visitor_id: StringName, body: BodyDef, seat: Area3D) -> void:
	var rider := SeatedRider.of(body)
	rider.name = String(visitor_id).replace(".", "_")
	for mesh: MeshInstance3D in rider.find_children("*", "MeshInstance3D", true, false):
		# The camp's lights reach only its layer; the red's covers keep their own.
		if mesh.layers & WorldView.ACCENT_LAYER == 0:
			mesh.layers = RefugeCamp.LAYERS
	_riders[visitor_id] = rider
	_seats[visitor_id] = seat
	add_child(rider)
	rider.transform = seat.transform.translated_local(HIPS)
	seat.set_meta(&"use", CabinPosts.TALK)
	seat.set_meta(&"visitor", visitor_id)
	_free_pick[seat] = _pick(seat)
	_set_pick(seat, PICK)


func _leave(visitor_id: StringName) -> void:
	var seat := _seats[visitor_id]
	seat.set_meta(&"use", CabinPosts.LOG_SEAT)
	seat.remove_meta(&"visitor")
	_set_pick(seat, _free_pick[seat])
	_riders[visitor_id].queue_free()
	_riders.erase(visitor_id)
	_seats.erase(visitor_id)


func _pick(seat: Area3D) -> AABB:
	var shape := seat.get_node("Pick") as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	return AABB(shape.position - size * 0.5, size)


func _set_pick(seat: Area3D, to: AABB) -> void:
	var shape := seat.get_node("Pick") as CollisionShape3D
	(shape.shape as BoxShape3D).size = to.size
	shape.position = to.get_center()
