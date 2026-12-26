# Who rides inside, seated on the bench (card #126; docs/brainstorm.md, "Quem
# viaja dentro"): one model for each one the core says travels inside, each
# taking a seat away from the player's sight. It reconciles with the core on
# every state change (RunRules.travellers), like the step's riders, so a run
# loaded or started anew shows what its state says.
# Whoever has just come in takes the seat at once and appears on it in the
# moment of dark they cross the cabin in (card #215, way_in_dark.gd). Whoever
# missed it, with the player standing in their place, appears once the visit is
# over and nobody is looking there, so they do not pop into view. Whom the
# fogueira sends inside (card #97) waits only for that look.
# One being taken (card #150, game/carriage/taken_scene.gd) is held on the bench
# after the core no longer lists them, until the dark in which they go.
# Whoever has the words for it can be found by the sight and asked to keep watch on
# the road behind (card #162, game/carriage/posts.gd), and the one at it keeps their
# face to the door: that is how the player sees who watches.
# The seat is only this screen's: no rule asks who sits where, and it is not in
# the save.
# Left out on purpose: whoever has no model yet (VisitorDef.body) is not shown
# and takes no seat; the walk from the door to the bench; and one more than the
# bench holds beside the player, whom only a forced door brings.
class_name BenchRiders
extends Node3D

const Portrait := preload("res://game/door/portrait.gd")
## The order the seats are taken in: the ends first, the player keeps the middle.
const SEATS: Array[NodePath] = [^"Right", ^"Left", ^"Middle"]
## Where the hips go, from the seat's place on the floor of the cabin.
const HIPS := Vector3(0.0, 0.0, 3.45)
## What of a rider the camera must not have in view for them to appear: the head,
## and both sides at the shoulders, the elbows and the feet.
const SEEN_AT: Array[Vector3] = [
	Vector3(0.0, 1.05, -0.1), Vector3(-0.25, 0.85, 0.0), Vector3(0.25, 0.85, 0.0), Vector3(-0.27, 0.6, -0.15),
	Vector3(0.27, 0.6, -0.15), Vector3(-0.2, 0.05, -0.5), Vector3(0.2, 0.05, -0.5),
]
## How near their knees the player's body keeps them from appearing.
const CLEAR_OF_BODY := 0.4
const KNEES := Vector3(0.0, 0.0, -0.4)
## What the sight finds of a rider, from their hips' place on the floor: ahead past
## the lap (SeatedRider.LAP), whose body would stop the sight first, and no wider than the seat.
const PICK := AABB(Vector3(-0.25, 0.0, -0.62), Vector3(0.5, 1.3, 0.85))
## Where whoever keeps watch looks, in the cabin: the road, at the door.
const ROAD_AT := Vector3(0.0, 1.1, -1.0)

@export var seats: Node3D
@export var walker: CabinWalker

## Who has a seat but is on their feet before it now, or none (card #202).
var on_feet := &""

# Who has a seat, and the one of each; the riders already on theirs; and the
# seconds left of the way in of those who are not.
var _seats: Dictionary[StringName, Area3D] = {}
var _riders: Dictionary[StringName, SeatedRider] = {}
var _coming: Dictionary[StringName, float] = {}
# Who boarded with this screen watching and has no seat yet, and whether by the
# door: a run loaded has nobody on the way in.
var _boarded: Dictionary[StringName, bool] = {}
# Who stays in sight whatever the core says, or none.
var _held := &""
# Whose face is kept to the road, or none.
var _watching := &""


func _ready() -> void:
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	for visitor_id: StringName in _coming.keys():
		_coming[visitor_id] -= delta
		if _coming[visitor_id] <= 0.0 and not in_view(_seats[visitor_id]) and not _in_the_way(_seats[visitor_id]):
			_seat(visitor_id)
	for rider: SeatedRider in _riders.values():
		rider.player_eyes = walker.eyes.global_position


## The dark is whole: whoever is on the way in is on the bench when it lifts.
func sit_down() -> void:
	for visitor_id: StringName in _coming.keys():
		if not _in_the_way(_seats[visitor_id]):
			_seat(visitor_id)


## Who is seen on the bench.
func shown() -> Array[StringName]:
	return _riders.keys()


## The rider of one seen on the bench, or null.
func rider_of(visitor_id: StringName) -> SeatedRider:
	return _riders.get(visitor_id)


## Where on the bench someone is seen, as x in the cabin: what the player carries
## keeps off them (game/carriage/carriage.gd).
func places() -> Array[float]:
	var at: Array[float] = []
	for visitor_id: StringName in _riders:
		at.append(_seats[visitor_id].position.x)
	return at


## Whether whoever has the seat at this x stands before it.
func stands_at(place: float) -> bool:
	return _seats.has(on_feet) and _seats[on_feet].position.x == place


## The seat this visitor has, also before they are seen on it, or null.
func seat_of(visitor_id: StringName) -> Area3D:
	return _seats.get(visitor_id)


## Keeps this rider on the bench until let_go, also once they no longer travel.
func hold(visitor_id: StringName) -> void:
	_held = visitor_id


## Whether a scene keeps this rider.
func holds(visitor_id: StringName) -> bool:
	return _held != &"" and _held == visitor_id


## Moves whoever is seen on the bench to the other seat that is free, if the player
## neither sees it nor is in the way (card #202).
func shift(visitor_id: StringName) -> bool:
	var to := _free_seat()
	if to == null or not _riders.has(visitor_id) or in_view(to) or _in_the_way(to):
		return false
	_seats[visitor_id].collision_layer = CabinWalker.USABLE
	_seats[visitor_id] = to
	to.collision_layer = 0
	_riders[visitor_id].global_transform = to.global_transform.translated_local(HIPS)
	return true


## Whoever was held follows the core again: gone, if they no longer travel.
func let_go() -> void:
	_held = &""
	_refresh()


# The facts of a step come before its state_changed.
func _on_fact(fact: Fact) -> void:
	if RunRules.WENT_IN.has(fact.type) or fact.type == FactTypes.TRAVELLER_CHOSEN:
		_boarded[StringName(fact.args["visitor"])] = fact.type != FactTypes.TRAVELLER_CHOSEN


func _refresh() -> void:
	var riding: Array[StringName] = []
	if Game.rules != null:
		riding = Game.rules.travellers(VisitorInstance.INSIDE)
	for visitor_id: StringName in _seats.keys():
		if not riding.has(visitor_id) and visitor_id != _held:
			_leave(visitor_id)
	for visitor_id: StringName in _boarded.keys():
		if not riding.has(visitor_id):
			_boarded.erase(visitor_id)
	for visitor_id: StringName in riding:
		if _seats.has(visitor_id) or body_of(visitor_id) == null:
			continue
		var seat := _free_seat()
		if seat == null:
			break
		_seats[visitor_id] = seat
		seat.collision_layer = 0
		if _boarded.has(visitor_id):
			_coming[visitor_id] = Portrait.departure_seconds(Game.rules, visitor_id) if _boarded[visitor_id] else 0.0
			_boarded.erase(visitor_id)
		else:
			_seat(visitor_id)
	_face_the_road()


# Whoever is held has their eyes led by the scene that holds them.
func _face_the_road() -> void:
	var at_it := Game.rules.lookout() if Game.rules != null else &""
	if _watching != at_it and _watching != _held and _riders.has(_watching):
		_riders[_watching].watched = Vector3.INF
	_watching = at_it
	if _riders.has(at_it) and at_it != _held:
		_riders[at_it].watched = seats.to_global(ROAD_AT)


# One is always left for the player: the one they sit on, or the last.
func _free_seat() -> Area3D:
	if _seats.size() >= SEATS.size() - 1:
		return null
	for path: NodePath in SEATS:
		var seat := seats.get_node(path) as Area3D
		if not _seats.values().has(seat) and not (walker.seated and walker.seat == seat):
			return seat
	return null


func _seat(visitor_id: StringName) -> void:
	_coming.erase(visitor_id)
	var rider := SeatedRider.of(body_of(visitor_id))
	rider.name = String(visitor_id).replace(".", "_")
	_riders[visitor_id] = rider
	add_child(rider)
	rider.global_transform = _seats[visitor_id].global_transform.translated_local(HIPS)
	# In a run loaded with someone aboard the player is not ready yet: the first
	# frame tells the rider where their eyes are.
	if walker.is_node_ready():
		rider.player_eyes = walker.eyes.global_position
	var def := Game.content.visitor(visitor_id)
	if def.can_keep_watch():
		rider.add_child(_pick_of(visitor_id))
	_face_the_road()


func _pick_of(visitor_id: StringName) -> Area3D:
	var pick := Area3D.new()
	pick.name = "Pick"
	pick.collision_layer = CabinWalker.USABLE
	pick.collision_mask = 0
	pick.monitoring = false
	pick.monitorable = false
	pick.set_meta(&"use", CabinPosts.LOOKOUT)
	pick.set_meta(&"visitor", visitor_id)
	var box := BoxShape3D.new()
	box.size = PICK.size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = PICK.get_center()
	pick.add_child(shape)
	return pick


func _leave(visitor_id: StringName) -> void:
	_seats[visitor_id].collision_layer = CabinWalker.USABLE
	_seats.erase(visitor_id)
	_coming.erase(visitor_id)
	if _riders.has(visitor_id):
		_riders[visitor_id].queue_free()
		_riders.erase(visitor_id)


## The body of a visitor who has one. The game logs catalog errors and carries
## on: a body the catalog rejected is as none.
static func body_of(visitor_id: StringName) -> BodyDef:
	var def := Game.content.visitor(visitor_id) if Game.content != null else null
	if def == null or def.body == null or not ContentDB.check_body(visitor_id, def.body).is_empty():
		return null
	return def.body


## Whether the camera would see any of a rider on this seat.
func in_view(seat: Area3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	for point: Vector3 in SEEN_AT:
		if camera.is_position_in_frustum(seat.global_transform * (HIPS + point)):
			return true
	return false


func _in_the_way(seat: Area3D) -> bool:
	var knees := seat.global_transform * (HIPS + KNEES)
	var body := walker.global_position
	return Vector2(knees.x - body.x, knees.z - body.z).length() < CLEAR_OF_BODY
