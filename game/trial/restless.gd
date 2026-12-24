# The passenger of the trial stretch who changes while nobody looks (card #202): the
# player turns back and they stare without a blink, or sit at the other end of the
# bench, or stand before it. It never happens in sight, nor makes a sound, and it is undone
# the same way. It says nothing of who they are: a human and an impostor would do the
# same (docs/brainstorm.md, what the bench may tell).
# Throwaway, as the whole of game/trial. F7 asks for the next one now.
# Left out on purpose: that any of it hurts, or that anyone on screen speaks of it.
class_name Restless
extends Node3D

signal noted(what: String)

enum Way { STARE, SEAT, STAND }

## Seconds from one to the next, and how long they must have been out of sight.
const EVERY := Vector2(16.0, 28.0)
const UNSEEN_FOR := 1.2
## Seen this long, staring or standing, it may be undone once the player looks away.
const SEEN_FOR := 0.4
## Standing: how far before the seat, what of them the camera could see, and how far the
## player must be.
const BEFORE_SEAT := Vector3(0.0, 0.0, 2.75)
const TALL := 1.7
const CLEAR := 1.1

var allowed := false
var way := Way.STARE
## Whether one of them shows now.
var on := false

var _riders: BenchRiders
var _walker: CabinWalker
var _who := &""
var _until := 0.0
var _unseen := 0.0
var _seen := 0.0
var _figure: Node3D
var _rng := RandomNumberGenerator.new()


func _init(riders: BenchRiders, walker: CabinWalker) -> void:
	_riders = riders
	_walker = walker
	_rng.randomize()
	_until = _rng.randf_range(EVERY.x, EVERY.y)


func hurry() -> void:
	_until = 0.0


func advance(delta: float) -> void:
	var rider := _riders.rider_of(_who)
	if rider == null:
		undo()
		_who = &"" if _riders.shown().is_empty() else _riders.shown()[0]
		return
	var sees := in_view()
	_unseen = 0.0 if sees else _unseen + delta
	if on:
		if way == Way.STARE:
			rider.watched = _walker.eyes.global_position
		if sees:
			_seen += delta
		if _seen >= SEEN_FOR and _unseen >= UNSEEN_FOR:
			undo()
		return
	_until -= delta
	if allowed and _until <= 0.0 and _unseen >= UNSEEN_FOR:
		_change(rider)


## Back on the bench as if nothing had been. Also when the scene needs them there.
func undo() -> void:
	# Nothing to undo: the scene in which he takes them moves the same rider.
	if not on:
		return
	_until = _rng.randf_range(EVERY.x, EVERY.y)
	way = ((way + 1) % Way.size()) as Way
	on = false
	_seen = 0.0
	if _figure != null:
		_figure.queue_free()
		_figure = null
	var rider := _riders.rider_of(_who)
	if rider != null:
		rider.visible = true
		rider.watched = Vector3.INF


## Whether any of the passenger, or of the place where they would stand, is on screen.
func in_view() -> bool:
	var seat := _riders.seat_of(_who)
	var camera := get_viewport().get_camera_3d()
	if seat == null or camera == null:
		return false
	if _riders.call(&"_in_view", seat):
		return true
	for up: float in [0.1, 0.9, TALL]:
		for side: float in [-0.3, 0.3]:
			if camera.is_position_in_frustum(seat.global_transform * (BEFORE_SEAT + Vector3(side, up, 0.0))):
				return true
	return false


func _change(rider: SeatedRider) -> void:
	match way:
		Way.STARE:
			noted.emit("o passageiro encara")
		Way.SEAT:
			if not _riders.shift(_who):
				return
			noted.emit("o passageiro trocou de lugar")
			on = true
			undo()
			return
		Way.STAND:
			if _walker.seated or _spot().distance_to(_walker.global_position) < CLEAR:
				return
			_stand(rider)
			noted.emit("o passageiro está de pé")
	on = true
	_seen = 0.0


func _spot() -> Vector3:
	return _riders.seat_of(_who).global_transform * BEFORE_SEAT


# The model as it is made, on its feet, the arms let down.
func _stand(rider: SeatedRider) -> void:
	var body := BenchRiders.body_of(_who)
	_figure = body.model.instantiate() as Node3D
	add_child(_figure)
	_figure.global_position = _spot()
	var to := _walker.global_position - _figure.global_position
	_figure.global_rotation = Vector3(0.0, atan2(-to.x, -to.z), 0.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = body.albedo
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	for mesh: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
	for player: AnimationPlayer in _figure.find_children("*", "AnimationPlayer", true, false):
		player.free()
	rider.visible = false
