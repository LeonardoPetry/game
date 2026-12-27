# The scene of the one taken (card #150, a Proposta): the first time the
# Apresentador takes someone from the bench, the player cannot miss it. The
# player's eyes are drawn to the door, it opens by itself and the flame gutters;
# an arm far too long comes in from the dark, past the player, to whoever sits on
# the bench, who turns their head to it; the light goes, and when it is back the
# seat is empty and the door is shut. Whoever rides on the step is taken outside
# (card #160): the arm feels its way in at the door and goes back round the frame.
# Before that he asks (card #160): the door stands ajar and the open hand comes in,
# farther toward the player as his patience runs out, which is all that tells it.
# From the second one on nobody holds the player's eyes: a moment of dark (dim).
# The eyes only turn: they stay where the player is, on foot or seated, so the
# scene begins anywhere in the cabin and the arm goes by on the freer side.
# Whose arm it is stays out of sight: it comes round the door's frame.
# Decoration (docs/arquitetura.md, sections 2 and 6): it touches no rule and
# draws from no generator. Whoever starts it does so when the core says someone
# was taken, on the fact, before the state's change reaches the bench
# (BenchRiders.hold): game/ui/point_out.gd, which also puts the map, the plaques
# and the posts away. game/carriage/taken_preview.tscn plays it alone.
# Provisional: the hand is the player's own open glove, the sleeve is a plain
# tube, and the numbers below are to be tuned by the two watching it.
# Left out on purpose: whoever has no model yet, for whom play answers false; the
# applause that stops before it, which is the core's; and fingers that close, which
# a hand of one rigid piece cannot do.
class_name TakenScene
extends Node3D

## The player's eyes and feet stop answering them, and answer them again.
signal began
signal ended

const HAND := preload("res://assets/graphics/player/open_hand.glb")
const GLOVE := preload("res://assets/graphics/player/open_glove.tres")
## When each beat begins, in seconds.
const DOOR_OPENS := 0.9
const ARM_COMES := 1.6
## The flame rallies with the arm halfway: dying, it does not reach the bench, and
## the hand on them, the beat that matters, was all dark.
const FLAME_RALLIES := 2.4
const ARM_ARRIVES := 3.4
const DARK := 4.1
const LIGHT_BACK := 5.0
const END := 5.8
## In the dark, whoever is pulled from the seat: heard, and over before the light is back.
const PULLED := 4.25
## How long before the dark the hand has hold of them.
const HOLD := DARK - ARM_ARRIVES
## When the light goes in the scene of the one on the step: the beats after it are
## as far from it as above.
const DARK_AT_THE_DOOR := 3.2
## How long the dark of one taken without a scene lasts.
const DIM_SECONDS := 0.9
## Where the eyes are drawn to at the door, in the carriage's space.
const DOOR_AT := Vector3(0.0, 1.15, -1.0)
## The way of the hand: from behind the door's frame to inside the opening.
const FROM := Vector3(0.75, 1.3, -1.6)
const THROUGH := Vector3(0.05, 1.25, -0.85)
## The same through the door ajar, and where the asking hand stops: this far short
## of the player's eyes, and under them.
const THROUGH_AJAR := Vector3(0.36, 1.12, -0.8)
const SHORT_OF_EYES := 0.45
const UNDER_EYES := 0.1
## The eyes look this far under the asking hand, or the list covers it.
const OVER_THE_LIST := 0.2
## How much of that way the hand has already come as he begins to ask, and how much
## of it a second it goes, asking and back out.
const ASKS_FROM := 0.45
const ASK_RATE := 0.5
const BACK_RATE := 1.8
## Where it ends, from the seat's place on the floor: at their arm, on the side
## away from the middle of the bench (OUTER), so the face stays in sight over it.
const SHOULDER := Vector3(0.0, 0.84, 3.16)
const OUTER := 0.14
## How high it goes by the player, how far to their side, and how far from the
## middle of the cabin it may go for that.
const PASS_HEIGHT := 1.0
const PASS_SIDE := 0.6
const PASS_WIDEST := 0.75
## Less than this between the player and either end, it does not go around them.
const PASS_ROOM := 0.5
## How quickly the eyes turn: slower than the player's own hand would.
const TURN_RATE := 5.0
## The hand against the player's, and the sleeve's radius at the wrist and at the door.
const HAND_SIZE := 1.25
const WRIST := 0.034
const SLEEVE := 0.06
## From the middle of the hand back to the end of the sleeve.
const CUFF := 0.1
## The model's fingers lean this far forward of its up.
const HAND_LEAN := deg_to_rad(41.0)
## An arm with one joint too many: how far apart its elbows are along it, and how high.
const ELBOW_EVERY := 1.5
const ELBOW_RISE := 0.13
## The cloth's folds: how much they swell the sleeve, and how close they are.
const FOLD := 0.09
const FOLDS := 55.0
const RINGS := 90
const SIDES := 10

@export var walker: CabinWalker
@export var riders: BenchRiders
@export var sounds: GameSounds

var _visitor := &""
var _on_bench := false
var _time := 0.0
# When the light goes in this scene.
var _dark := DARK
# He asks, how far in the hand should be, and how far in it is, as shares of the way.
var _asking := false
var _asked := 0.0
var _hand_in := 0.0
var _dim_left := 0.0
var _way := Curve3D.new()
var _was_covered := false
var _arm := Node3D.new()
var _sleeve := MeshInstance3D.new()
var _hand: Node3D

@onready var _carriage: Node3D = get_parent()


func _ready() -> void:
	_hand = HAND.instantiate() as Node3D
	for mesh: MeshInstance3D in _hand.find_children("*", "MeshInstance3D", true, false):
		# The player's own glove is drawn nearer the eyes than it is; this one stands in the cabin.
		var glove := GLOVE.duplicate() as StandardMaterial3D
		glove.use_z_clip_scale = false
		mesh.material_override = glove
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.17, 0.15, 0.16)
	cloth.roughness = 1.0
	_sleeve.material_override = cloth
	_sleeve.mesh = ArrayMesh.new()
	_arm.add_child(_sleeve)
	_arm.add_child(_hand)
	add_child(_arm)
	_arm.hide()


func _process(delta: float) -> void:
	advance(delta)


## Whether the scene is on.
func playing() -> bool:
	return _visitor != &""


## Takes this visitor from the bench before the player's eyes. Answers false, and
## does nothing, when nobody would be seen taken: they are not on the bench, the
## player is out at the camp or on the way to a seat, or a scene is already on.
func play(visitor_id: StringName) -> bool:
	if riders.rider_of(visitor_id) == null or not _begin(visitor_id, DARK):
		return false
	_on_bench = true
	riders.hold(visitor_id)
	return true


## Takes this visitor from the step before the player's eyes, which see only the
## door. Answers false when the player would not see it, as play.
func play_at_the_door(visitor_id: StringName) -> bool:
	return _begin(visitor_id, DARK_AT_THE_DOOR)


## He waits at the door, with this share of his patience spent. Called every frame
## while he does; stop_asking takes the hand back.
func ask(spent: float) -> void:
	if playing() or not walker.settled():
		return
	if not _asking:
		_asking = true
		_hand_in = 0.0
		_lay_the_way_to_the_player()
	_asked = lerpf(ASKS_FROM, 1.0, spent)
	_carriage.set(&"staged_gap", true)


func stop_asking() -> void:
	_asking = false
	# Not in yet: nothing to take back, but the door is ajar.
	if _hand_in <= 0.0:
		_carriage.set(&"staged_gap", false)


## Whoever was taken with no scene goes in a moment of dark.
func dim() -> void:
	_dim_left = DIM_SECONDS
	_carriage.set(&"blackout", true)
	sounds.play(GameSounds.LANTERN_OUT)


func _begin(visitor_id: StringName, dark: float) -> bool:
	if playing() or walker.outside() or not walker.settled():
		return false
	_visitor = visitor_id
	_on_bench = false
	_dark = dark
	_time = 0.0
	stop_asking()
	walker.unlock()
	walker.walking = false
	_was_covered = walker.covered
	walker.covered = true
	began.emit()
	return true


## Plays on by this many seconds. Public for the tests, which drive time by hand.
func advance(delta: float) -> void:
	if _dim_left > 0.0:
		_dim_left -= delta
		if _dim_left <= 0.0:
			_carriage.set(&"blackout", false)
			ended.emit()
	if not playing():
		_hold_out_the_hand(delta)
		return
	var before := _time
	_time += delta
	var dark := _time >= _dark and _time < _dark + LIGHT_BACK - DARK
	_carriage.set(&"staged_door", _time >= DOOR_OPENS and _time < _dark)
	_carriage.set(&"staged_flame", _time >= DOOR_OPENS and _time < FLAME_RALLIES)
	_carriage.set(&"blackout", dark)
	if _time < ARM_COMES:
		_hold_out_the_hand(delta)
	elif before < ARM_COMES:
		_arm.hide()
		_carriage.set(&"staged_gap", false)
		_lay_the_scene_s_way()
	if _passed(_dark - HOLD, before):
		sounds.play(GameSounds.TAKEN, _hand.position)
	if _passed(_dark, before):
		sounds.play(GameSounds.LANTERN_OUT)
		_arm.hide()
		riders.let_go()
	if _passed(_dark + PULLED - DARK, before):
		sounds.play(GameSounds.PULLED, _seat_at())
	if _time >= ARM_COMES and _time < _dark:
		if _on_bench:
			_reach(smoothstep(0.0, 1.0, (_time - ARM_COMES) / (ARM_ARRIVES - ARM_COMES)))
			riders.rider_of(_visitor).watched = _carriage.to_global(_hand.position)
		else:
			_reach(sin(PI * (_time - ARM_COMES) / (_dark - ARM_COMES)))
	_turn_eyes(delta, DOOR_AT if _time < ARM_COMES else _hand.position if _time < _dark else _seat_at())
	if _time >= _dark + END - DARK:
		_finish()


## Where the hand is, in the carriage's space.
func hand_at() -> Vector3:
	return _hand.position


func arm_shown() -> bool:
	return _arm.visible


func _passed(beat: float, before: float) -> bool:
	return before < beat and _time >= beat


func _finish() -> void:
	_visitor = &""
	walker.walking = true
	walker.covered = _was_covered
	ended.emit()


func _seat_at() -> Vector3:
	return _way.get_point_position(_way.point_count - 1)


# The hand toward where he is asked for it, or back out until it is gone.
func _hold_out_the_hand(delta: float) -> void:
	if not _asking and _hand_in <= 0.0:
		return
	_hand_in = move_toward(_hand_in, _asked if _asking else 0.0, (ASK_RATE if _asking else BACK_RATE) * delta)
	if _hand_in <= 0.0:
		_arm.hide()
		_carriage.set(&"staged_gap", false)
		return
	_reach(_hand_in)
	if _asking:
		_turn_eyes(delta, _hand.position + Vector3.DOWN * OVER_THE_LIST)


# To the head and not the eyes: he may come with them still on their way back from a
# post by the door, and the hand would have nowhere left to come.
func _lay_the_way_to_the_player() -> void:
	var eyes := _carriage.to_local(walker.head().origin)
	var to := eyes + (THROUGH_AJAR - eyes).normalized() * SHORT_OF_EYES + Vector3.DOWN * UNDER_EYES
	to.z = maxf(to.z, THROUGH_AJAR.z + 0.1)
	_way.clear_points()
	_way.add_point(FROM, Vector3.ZERO, Vector3(-0.1, 0.0, 0.2))
	_way.add_point(THROUGH_AJAR, Vector3(0.0, 0.0, -0.2), Vector3(0.0, 0.0, 0.1))
	_way.add_point(to)


# To whoever sits there, or in at the door and no farther.
func _lay_the_scene_s_way() -> void:
	if _on_bench:
		var seat := riders.seat_of(_visitor).position
		_lay_the_way(seat + SHOULDER + Vector3(OUTER * signf(seat.x), 0.0, 0.0))
		return
	_way.clear_points()
	_way.add_point(FROM, Vector3.ZERO, Vector3(-0.35, 0.0, 0.1))
	_way.add_point(THROUGH, Vector3(0.1, 0.0, -0.3))


# Round the door's frame, by the freer side of the player, to the shoulder.
func _lay_the_way(to: Vector3) -> void:
	_way.clear_points()
	_way.add_point(FROM, Vector3.ZERO, Vector3(-0.35, 0.0, 0.1))
	_way.add_point(THROUGH, Vector3(0.1, 0.0, -0.3), Vector3(0.0, 0.0, 0.3))
	var eyes := _carriage.to_local(walker.eyes.global_position)
	if eyes.z > THROUGH.z + PASS_ROOM and eyes.z < to.z - PASS_ROOM:
		var side := -PASS_SIDE if eyes.x > 0.0 else PASS_SIDE
		var by := Vector3(clampf(eyes.x + side, -PASS_WIDEST, PASS_WIDEST), PASS_HEIGHT, eyes.z)
		_way.add_point(by, Vector3(0.0, 0.0, -0.4), Vector3(0.0, 0.0, 0.4))
	_way.add_point(to, Vector3(0.0, 0.08, -0.5))


# The hand this share of its way in, and the sleeve back along it to the door.
func _reach(share: float) -> void:
	_arm.show()
	var reached := lerpf(CUFF * 2.0, _way.get_baked_length(), share)
	var at := _along(reached)
	var ahead := (at - _along(reached - CUFF)).normalized()
	# The model's fingers point up and its back to +z: here they point the way it goes, back up.
	var across := ahead.cross(Vector3.UP).normalized()
	var pointing := Basis(across, ahead, across.cross(ahead)) * Basis(Vector3.RIGHT, HAND_LEAN)
	_hand.transform = Transform3D(pointing.scaled(Vector3.ONE * HAND_SIZE), at)
	_draw_sleeve(reached - CUFF)


# The arm this many metres along its way, bent up at each elbow and level at both ends.
func _along(metres: float) -> Vector3:
	var bend := absf(fposmod(metres / ELBOW_EVERY, 1.0) - 0.5) * 2.0
	var ends := smoothstep(0.4, 1.0, metres) * smoothstep(0.0, 0.7, _way.get_baked_length() - metres)
	return _way.sample_baked(clampf(metres, 0.0, _way.get_baked_length()), true) + Vector3.UP * ELBOW_RISE * (1.0 - bend) * ends


func _draw_sleeve(length: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS + 1:
		var metres := length * ring / RINGS
		var at := _along(metres)
		var ahead := (_along(metres + 0.02) - _along(metres - 0.02)).normalized()
		var across := ahead.cross(Vector3.UP).normalized()
		var over := across.cross(ahead)
		var radius := lerpf(SLEEVE, WRIST, float(ring) / RINGS)
		for side: int in SIDES:
			var turn := TAU * side / SIDES
			var out := across * cos(turn) + over * sin(turn)
			var fold := sin(metres * FOLDS + 2.0 * sin(turn))
			tool.set_normal((out - ahead * FOLD * 3.0 * cos(metres * FOLDS + 2.0 * sin(turn))).normalized())
			tool.add_vertex(at + out * radius * (1.0 + FOLD * fold))
	for ring: int in RINGS:
		for side: int in SIDES:
			var a := ring * SIDES + side
			var b := ring * SIDES + (side + 1) % SIDES
			for corner: int in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
				tool.add_index(corner)
	_sleeve.mesh = tool.commit()


# To the door, then along with the hand, and to the seat it leaves empty.
func _turn_eyes(delta: float, at: Vector3) -> void:
	var way := _carriage.to_global(at) - walker.eyes.global_position
	var pitch := atan2(way.y, Vector2(way.x, way.z).length())
	var share := 1.0 - exp(-TURN_RATE * delta)
	walker.angles = Vector2(
		lerpf(walker.angles.x, clampf(pitch, -CabinWalker.PITCH_LIMIT, CabinWalker.PITCH_LIMIT), share),
		wrapf(lerp_angle(walker.angles.y, atan2(-way.x, -way.z), share), -PI, PI)
	)
