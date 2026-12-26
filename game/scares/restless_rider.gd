# Whoever rides on the bench and changes while nobody looks (card #202; felt in the trial
# stretch of card #153): the player turns back and they stare, or sit at the other end
# of the bench, or stand before it. It never happens in sight nor makes a sound, and it is
# undone the same way.
# It says nothing of who they are: a human and an impostor do the same
# (docs/brainstorm.md, what the bench may tell). When it may happen is
# game/scares/scares.gd's.
# Left out on purpose: that any of it hurts, or that anyone on screen speaks of it;
# and whoever keeps watch on the road, whose face the game already leads.
class_name RestlessRider
extends Node3D

## They are not as the player left them, just now.
signal changed
## The player has found them so.
signal found

enum Doing { NOTHING, WAITING, CHANGED }
enum Way { STARE, SEAT, STAND }

## How long they must have been out of sight, and for how long the player must have
## seen them before it may be undone.
const UNSEEN_FOR := 1.2
const SEEN_FOR := 0.4
## Standing: how far before the seat, how tall for the camera, how thick for the
## player's body, and how far that one must be.
const BEFORE_SEAT := Vector3(0.0, 0.0, 2.75)
const TALL := 1.7
const THICK := 0.18
const CLEAR := 1.1

var doing := Doing.NOTHING
var way := Way.STARE

var _riders: BenchRiders
var _walker: CabinWalker
var _who := &""
var _unseen := 0.0
var _seen := 0.0
var _figure: Node3D


func _init(riders: BenchRiders, walker: CabinWalker) -> void:
	_riders = riders
	_walker = walker


## Who may change: anyone seen on the bench with nothing to do there.
func able() -> Array[StringName]:
	var who := _riders.shown()
	who.erase(Game.rules.lookout())
	who.sort()
	return who


## One of them changes as soon as they are out of sight.
func send(rng: RandomNumberGenerator) -> void:
	var who := able()
	if doing != Doing.NOTHING or who.is_empty():
		return
	_who = who[rng.randi() % who.size()]
	way = (rng.randi() % Way.size()) as Way
	_unseen = 0.0
	doing = Doing.WAITING


## Moves it on. What has changed stays until the player saw it and looked away, whatever
## the moment; only a scene that needs them on the bench puts them back at once.
func advance(delta: float, allowed: bool) -> void:
	if doing == Doing.NOTHING:
		return
	var rider := _riders.rider_of(_who)
	if rider == null or _riders.holds(_who) or Game.rules.lookout() == _who:
		quiet()
		return
	var sees := in_view()
	_unseen = 0.0 if sees else _unseen + delta
	if doing == Doing.WAITING:
		if allowed and _unseen >= UNSEEN_FOR:
			_change(rider)
		return
	if way == Way.STARE:
		rider.watched = _walker.eyes.global_position
	# Behind the map, or anything else over the screen, the bench is not seen.
	if sees and not _walker.covered:
		if _seen < SEEN_FOR and _seen + delta >= SEEN_FOR:
			found.emit()
		_seen += delta
	if _seen >= SEEN_FOR and _unseen >= UNSEEN_FOR:
		quiet()


## Not to happen after all, if the player has seen none of it.
func call_off() -> void:
	if doing == Doing.WAITING or doing == Doing.CHANGED and _seen == 0.0 and not in_view():
		quiet()


## Back on the bench as if nothing had been.
func quiet() -> void:
	var was := doing
	doing = Doing.NOTHING
	if _figure != null:
		_figure.queue_free()
		_figure = null
		_riders.on_feet = &""
	var rider := _riders.rider_of(_who)
	if was != Doing.CHANGED or rider == null:
		return
	_be_there(rider, true)
	# Whoever holds them, or set them to watch, leads their eyes by now.
	if way == Way.STARE and not _riders.holds(_who) and Game.rules.lookout() != _who:
		rider.watched = Vector3.INF


## Whether any of them, or of where they would stand, is on screen.
func in_view() -> bool:
	var seat := _riders.seat_of(_who)
	var camera := get_viewport().get_camera_3d()
	if seat == null or camera == null:
		return false
	if _riders.in_view(seat):
		return true
	for up: float in [0.1, 0.9, TALL]:
		for side: float in [-0.3, 0.3]:
			if camera.is_position_in_frustum(seat.global_transform * (BEFORE_SEAT + Vector3(side, up, 0.0))):
				return true
	return false


# The way drawn or, where there is no room for it, the next one: to stare is always possible.
func _change(rider: SeatedRider) -> void:
	if way == Way.SEAT and not _riders.shift(_who):
		way = Way.STAND
	if way == Way.STAND and (_walker.seated or _spot().distance_to(_walker.global_position) < CLEAR):
		way = Way.STARE
	# Another place on the bench is not undone.
	doing = Doing.NOTHING if way == Way.SEAT else Doing.CHANGED
	_seen = 0.0
	if way == Way.STAND:
		_stand(rider)
	changed.emit()


func _spot() -> Vector3:
	return _riders.seat_of(_who).global_transform * BEFORE_SEAT


# As the crowd's bodies stand, the arms let down. What their hands hold when seated is
# put away too, or it would hang in the air where the lap was.
func _stand(rider: SeatedRider) -> void:
	_figure = Crowd.body_in(BenchRiders.body_of(_who), StandardMaterial3D.new(), Color.WHITE)
	add_child(_figure)
	_figure.global_position = _spot()
	var to := _walker.global_position - _figure.global_position
	_figure.global_rotation = Vector3(0.0, atan2(-to.x, -to.z), 0.0)
	for player: AnimationPlayer in _figure.find_children("*", "AnimationPlayer", true, false):
		player.free()
	# Lit as the seated are: the camp's lights would add to the lantern's.
	for mesh: MeshInstance3D in _figure.find_children("*", "MeshInstance3D", true, false):
		mesh.layers &= ~RefugeCamp.CAMP_LAYER
	Crowd.pose_arms(_figure, 0)
	var bones := _figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var held := bones.find_bone(SeatedRider.HELD)
	if held >= 0:
		bones.set_bone_pose_scale(held, Vector3.ONE * 0.001)
	_figure.add_child(_solid())
	_riders.on_feet = _who
	_be_there(rider, false)


func _solid() -> StaticBody3D:
	var capsule := CapsuleShape3D.new()
	capsule.radius = THICK
	capsule.height = TALL
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = TALL * 0.5
	var body := StaticBody3D.new()
	body.collision_layer = SeatedRider.WALLS
	body.collision_mask = 0
	body.add_child(shape)
	return body


# On the seat, or not: neither to the eye nor to who would ask them to keep watch.
static func _be_there(rider: SeatedRider, there: bool) -> void:
	rider.visible = there
	var pick := rider.get_node_or_null(^"Pick") as Area3D
	if pick != null:
		pick.collision_layer = CabinWalker.USABLE if there else 0
