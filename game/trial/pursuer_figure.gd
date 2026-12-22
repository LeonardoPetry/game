# The Apresentador on the road behind the carriage (card #153): the model of
# tools/blender/presenter.py, moved bone by bone. Nothing in him moves as a man's
# (Matheus, 22/12: a crooked man, a Slender): he changes pose in jerks, a few times
# a second; his back is an S; one leg comes up too high and the other drags; the
# arms hang and go up only for the clap; something in him twitches. He bows too
# far, his face still on whoever looks, and the longer he is watched the further
# his head turns, past what a neck allows. Near the door his arms come out.
# Bowing, he stands on the road, which takes him away from the carriage: held at one
# distance, he slid over the ground (Matheus, 22/12). Before he is too far he
# turns over and comes on his hands and feet, belly up, his head hanging upside
# down with the eyes on whoever looks (Matheus, the same day: the girl of the horror
# films), until he has made up the road, and there he keeps, crawling behind the
# carriage, for as long as he is watched. On his feet again only unseen. Gone and there again, nearer, looked like a fault, and a run on two legs was silly.
# He is as far as the pursuit says, and the road's own fog takes his colour with
# the distance, never whole: he has to be found far away.
# The turns are written in his own axes, facing -Z with his left on -X, each one of
# a bone and all it carries; _pose() takes them to the skeleton's.
class_name PursuerFigure
extends Node3D

## The leg that comes up has come down, the other begins to drag, and something in
## him gave.
signal stamped
signal dragged
signal cracked
## He is down on his hands and feet, all at once.
signal dropped

const Stage := preload("res://game/stage/stage.gd")
const MODEL := preload("res://assets/graphics/visitors/presenter.glb")
const Paint := preload("res://game/trial/pursuer.gdshader")
const PAINT := preload("res://assets/graphics/visitors/presenter_albedo.png")
## Where he stands with no time left, and how far he is for each second of it.
const AT_DOOR := 2.1
## Off the middle of the road, so he does not walk behind the ruts' line.
const BESIDE := 0.15
const METRES_PER_SECOND := 0.3
## He is taller than a man.
const SIZE := 1.25
## How bright his paint is at the door.
const NEAR_TONE := Color(0.85, 0.8, 0.76)
## Of the fog's colour, how much he takes at the far end.
const FOG_SHARE := 0.45
const FOG := Color(0.205, 0.159, 0.113)
const BOW_RATE := 5.0
## His stride with the carriage standing, and behind it at full speed.
const STRIDE_RATE := 2.6
const STRIDE_RATE_RIDING := 6.0
## How far the road takes him, far away and at the door, before he runs.
const LEFT_FAR := 3.0
const LEFT_NEAR := 1.2
## Metres per second at which he makes up the road he lost, how fast his legs go for
## it and how many poses he takes in a second.
## Slow: fast, he was funny (Matheus, 22/12).
const CATCH_UP := 1.5
const STRIDE_RATE_RUNNING := 8.0
const POSES_RUNNING := 14.0
## The drop: he shakes for so many seconds, is down in TURN_SECONDS (slowly turning
## over, he showed how it was done; Matheus, 22/12), sinks this share of his height
## under his own weight and stays stock still, staring, before he comes.
const SHAKE_SECONDS := 0.45
const TURN_SECONDS := 0.13
const SINK := 0.55
const STILL_SECONDS := 0.6
## On his hands and feet: how high his hips are, how far out and along the road from
## the hips or the shoulders each hand and foot comes down, how far it goes in a step
## and how high it is lifted.
const CRAWL_HEIGHT := 0.56
const CRAWL_FEET := Vector2(0.62, 0.3)
const CRAWL_HANDS := Vector2(0.6, -0.06)
const CRAWL_STEP := 0.32
const CRAWL_LIFT := 0.22
## How much larger he is down there: at his true size he was a few pixels on the road.
const CRAWL_SIZE := 1.9
## His head comes this much before his feet: at the door it would be in the cabin.
const CRAWL_BACK := 1.5
const CRAWL_HEAD := 1.3
## How far his head rolls, his face always on whoever looks.
## The middle of the face over the head's joint, and how far round it the light stays.
const FACE_UP := 0.11
const FACE_WIDE := 0.17
const CRAWL_ROLL := 26.0
# His back on the ground's side and his head toward the carriage: half a turn round
# the line between up and ahead.
const TURNED_OVER := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, -1.0, 0.0))
## How many poses he takes in a second: few, so he goes from one to the next.
const POSES := 9.0
## How far his head turns on its side while he is watched, and in how long.
const HEAD_TURN := 105.0
const HEAD_TURN_SECONDS := 11.0
## From this many seconds away his arms begin to come out.
const REACH_FROM := 7.0

## The clap under way, from 0 (hands apart) to 1 (together).
var clap := 0.0
## How fast he moves, against his usual walk.
var haste := 1.0
## How fast the road runs from under the carriage, in metres per second.
var ground_speed := 0.0
## Whether the player looks at him now.
var watched := false
## Where the eyes that look at him are, beside him.
var eyes := Vector3(0.0, 1.45, -0.55)

var _tone := ShaderMaterial.new()
var _shadow := MeshInstance3D.new()
var _bow := 0.0
var _time := 0.0
var _still := 0.0
# The way of his stride, how far the road has taken him, whether he runs to make it
# up, and how much of the run is in his body.
var _stride := 0.0
var _left := 0.0
var _running := false
# Since he was down; negative while he shakes before it.
var _down_for := 0.0
var _shaking := false
# The middle of his face, beside him.
var _face := Vector3.ZERO
var _run := 0.0
# Since the last pose; from more than one, so that the first is taken at once.
var _since_pose := 1.0
var _next_twitch := 1.5
# What the twitch turns while it lasts: the neck, a shoulder and the back.
var _twitch := Vector3.ZERO
var _model: Node3D
var _skeleton: Skeleton3D
# Each bone's turn, in his axes, before it is given to the skeleton.
var _turns: Dictionary[StringName, Basis] = {}


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
	# Toward the carriage, which is at +z of him.
	_model.rotation.y = PI
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_tone.shader = Paint
	_tone.set_shader_parameter(&"image", PAINT)
	_lay_shadow()
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _tone
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puts him this many seconds away, walking or bowing.
func show_at(seconds: float, bowing: bool, delta: float) -> void:
	_be_left(seconds, bowing, delta)
	var standing := bowing and not _running
	_bow = lerpf(_bow, 1.0 if standing else 0.0, 1.0 - exp(-BOW_RATE * delta * (2.0 if _running else 1.0)))
	_run = move_toward(_run, 1.0 if _running else 0.0, delta / TURN_SECONDS)
	clap = maxf(clap - delta * 1.8, 0.0)
	_still = _still + delta if bowing else 0.0
	if not standing and not (_running and _down_for < STILL_SECONDS):
		_step_on(delta)
	_since_pose += delta
	var turning := _run > 0.0 and _run < 1.0
	var landing := _running and _down_for < STILL_SECONDS
	if not (turning or landing or _shaking) and _since_pose < 1.0 / (POSES_RUNNING if _running else POSES * haste):
		return
	_since_pose = 0.0
	if not bowing:
		position = _place(seconds)
	var far := clampf(-position.z / 32.0, 0.0, 1.0)
	var tone := NEAR_TONE.lerp(Color.BLACK, far)
	var fog := FOG * FOG_SHARE * far * (1.0 - 0.7 * _run)
	_tone.set_shader_parameter(&"tone", tone)
	_tone.set_shader_parameter(&"fog", fog)
	_tone.set_shader_parameter(&"stark", _run)
	var reach := clampf(1.0 - seconds / REACH_FROM, 0.0, 1.0)
	_jerk(reach)
	_stand(reach)


## How far down the eyes must look not to lose him, in radians: on the
## ground near the door he went under the sill.
func below() -> float:
	var down := atan2(_face.y - eyes.y, maxf(eyes.z - _face.z, 0.4))
	return clampf(down + deg_to_rad(4.0), deg_to_rad(-40.0), 0.0) * smoothstep(0.0, 1.0, _run)


func _place(seconds: float) -> Vector3:
	return Vector3(BESIDE, Stage.GROUND_HEIGHT, -AT_DOOR - seconds * METRES_PER_SECOND - _left - CRAWL_BACK * smoothstep(12.0, 4.0, seconds) * _run)


# The road runs smoothly, so he goes with it at every frame, not by poses.
func _be_left(seconds: float, bowing: bool, delta: float) -> void:
	if bowing and not _running:
		_left += ground_speed * delta
		var far := lerpf(LEFT_FAR, LEFT_NEAR, clampf(1.0 - seconds / 30.0, 0.0, 1.0))
		_running = _left > far + SHAKE_SECONDS * ground_speed
		_shaking = watched and _left > far
	elif _running and _down_for < STILL_SECONDS:
		# Until he comes, the road takes him still.
		_left += ground_speed * delta
	else:
		_left = move_toward(_left, 0.0, CATCH_UP * delta)
	# His bows spent, he comes on his hands and feet from the first.
	_running = watched and (_running or not bowing)
	_shaking = _shaking and not _running and watched
	if _running and _run == 0.0:
		_down_for = 0.0
		dropped.emit()
	_down_for += delta
	if bowing or _running:
		position = _place(seconds)


func _step_on(delta: float) -> void:
	_time += delta * haste
	var rate := haste * lerpf(STRIDE_RATE, STRIDE_RATE_RIDING, clampf(ground_speed / Stage.TOP_SPEED, 0.0, 1.0))
	var before := sin(_stride)
	if _running:
		# As fast as the road under him asks.
		rate = STRIDE_RATE_RUNNING * maxf(ground_speed + (CATCH_UP if _left > 0.0 else 0.0), 1.2) / (Stage.TOP_SPEED + CATCH_UP)
	_stride += delta * rate
	if before < 0.0 and sin(_stride) >= 0.0:
		stamped.emit()
	elif before >= 0.0 and sin(_stride) < 0.0:
		dragged.emit()


# A twitch lasts one pose, and comes sooner the nearer he is.
func _jerk(reach: float) -> void:
	_twitch = Vector3.ZERO
	if _shaking:
		_twitch = Vector3(randf_range(-55.0, 55.0), randf_range(-40.0, 40.0), randf_range(-14.0, 14.0))
		return
	if _running and _down_for < STILL_SECONDS:
		return
	_next_twitch -= 1.0 / POSES
	if _next_twitch > 0.0:
		return
	_next_twitch = randf_range(0.5, 2.6) * (1.0 - 0.6 * reach)
	cracked.emit()
	_twitch = Vector3(randf_range(-38.0, 38.0), randf_range(-22.0, 22.0), randf_range(-9.0, 9.0))


func _stand(reach: float) -> void:
	var walking := (1.0 - _bow) * (1.0 - 0.7 * reach)
	var step := sin(_stride)
	var straight := 1.0 - 0.6 * _bow
	_turns.clear()
	# The S of his back: each part leans against the one below it. The body falls
	# over the leg that drags.
	var fall := 7.0 * step * walking
	_turns[&"hips"] = _tilt(-34.0 * _bow) * _lean(9.0 * straight + fall)
	_turns[&"spine"] = _tilt(-34.0 * _bow - 9.0 * reach - 7.0) * _lean(-19.0 * straight - 0.6 * fall + _twitch.z)
	_turns[&"chest"] = _tilt(-24.0 * _bow - 14.0 * reach - 5.0) * _lean(17.0 * straight) * _twist(-10.0 + 9.0 * step * walking)
	var watched := clampf(_still / HEAD_TURN_SECONDS, 0.0, 1.0)
	var turned := lerpf(24.0 + 8.0 * step * walking + 14.0 * reach, HEAD_TURN, watched)
	# His face stays on whoever looks, whatever the back does.
	_turns[&"neck"] = _tilt(36.0 * _bow + 9.0 * reach + 6.0) * _lean(-0.35 * turned)
	_turns[&"head"] = _tilt(52.0 * _bow + 12.0 * reach + 6.0) * _lean(-0.65 * turned + _twitch.x)
	for side: float in [-1.0, 1.0]:
		var name_ := "L" if side < 0.0 else "R"
		_leg(name_, side, step * side, walking)
		_arm(name_, side, reach)
	if _run > 0.01:
		var upright := _turns.duplicate()
		_crawl()
		for bone: StringName in _turns:
			_turns[bone] = Basis((upright[bone] as Basis).get_rotation_quaternion().slerp(_turns[bone].get_rotation_quaternion(), smoothstep(0.0, 1.0, _run)))
	_pose()


# Turned over: a hand and the foot across from it go together, each on its place on
# the ground, and the knees and elbows stand up over him.
func _crawl() -> void:
	var sway := sin(_stride)
	_turns[&"hips"] = TURNED_OVER * _tilt(-6.0) * _lean(6.0 * sway)
	_turns[&"spine"] = _tilt(12.0) * _twist(7.0 * sway)
	_turns[&"chest"] = _tilt(8.0) * _lean(-8.0 * sway + _twitch.z)
	_turns[&"neck"] = _tilt(24.0) * _lean(0.3 * _twitch.x)
	# The body moves round the head, which stays on whoever looks.
	var neck_turn: Basis = _turns[&"hips"] * _turns[&"spine"] * _turns[&"chest"] * _turns[&"neck"]
	_turns[&"head"] = neck_turn.inverse() * TURNED_OVER * _tilt(90.0 - rad_to_deg(atan2(eyes.y - _face.y, maxf(eyes.z - _face.z, 0.4)))) * _lean(CRAWL_ROLL * sin(_stride * 0.23) + _twitch.x)
	var hips := _joint(&"hips")
	var ground := hips.y - CRAWL_HEIGHT * (1.0 - _sunk())
	var chest_at := hips + _turns[&"hips"] * (_joint(&"spine") - hips)
	var spine_turn: Basis = _turns[&"hips"] * _turns[&"spine"]
	chest_at += spine_turn * (_joint(&"chest") - _joint(&"spine"))
	var chest_turn: Basis = spine_turn * _turns[&"chest"]
	for side: float in [-1.0, 1.0]:
		var name_ := "L" if side < 0.0 else "R"
		var foot := StringName("foot." + name_)
		var hand := StringName("hand." + name_)
		# Turned over, his left is on the other side.
		var step := _step(side)
		var foot_at := Vector3(-side * CRAWL_FEET.x, ground + _joint(foot).y + step.y, hips.z + CRAWL_FEET.y + step.z)
		var thigh_at := hips + _turns[&"hips"] * (_joint(StringName("thigh." + name_)) - hips)
		_limb(StringName("thigh." + name_), StringName("shin." + name_), foot, thigh_at, foot_at, Vector3(-side * 0.55, 1.0, 0.1), Vector3.FORWARD, _turns[&"hips"])
		_turns[foot] = (_turns[&"hips"] * _turns[StringName("thigh." + name_)] * _turns[StringName("shin." + name_)]).inverse() * _twist(180.0 - 25.0 * side)
		var arm_at := chest_at + chest_turn * (_joint(StringName("upperarm." + name_)) - _joint(&"chest"))
		step = _step(-side)
		var hand_at := Vector3(-side * CRAWL_HANDS.x, ground + 0.07 + step.y, arm_at.z + CRAWL_HANDS.y + step.z)
		_limb(StringName("upperarm." + name_), StringName("forearm." + name_), hand, arm_at, hand_at, Vector3(-side, 0.7, 0.5), Vector3.BACK, chest_turn)
		var fore := _joint(hand) - _joint(StringName("forearm." + name_))
		var palm := Vector3(fore.y, -fore.x, 0.0)
		if palm.x * side > 0.0:
			palm = -palm
		var arm_turn: Basis = chest_turn * _turns[StringName("upperarm." + name_)] * _turns[StringName("forearm." + name_)]
		_turns[hand] = arm_turn.inverse() * _turn_to(fore, palm, Vector3(-side * 0.35, -0.1, -1.0), Vector3.DOWN)


# How much of his height his weight takes as he lands: down at once, up slowly.
func _sunk() -> float:
	return SINK * exp(-7.0 * maxf(_down_for - TURN_SECONDS, 0.0))


# Where in its step a hand or a foot is: back along the ground, and ahead in the air.
func _step(side: float) -> Vector3:
	var at := _stride + (0.0 if side < 0.0 else PI)
	return Vector3(0.0, CRAWL_LIFT * maxf(sin(at), 0.0), CRAWL_STEP * cos(at))


# Bends two bones so that a third is at a place, the joint between them toward
# `bend`; `bone_front` is the side of the bones that joint opens to, at rest.
func _limb(upper: StringName, lower: StringName, end: StringName, from: Vector3, to: Vector3, bend: Vector3, bone_front: Vector3, above: Basis) -> void:
	var upper_rest := _joint(lower) - _joint(upper)
	var lower_rest := _joint(end) - _joint(lower)
	var a := upper_rest.length()
	var b := lower_rest.length()
	var way := to - from
	var far := clampf(way.length(), absf(a - b) + 0.01, a + b - 0.005)
	var line := way.normalized()
	var out := bend.slide(line).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var knee := line * along + out * sqrt(maxf(a * a - along * along, 0.0))
	var upper_turn := _turn_to(upper_rest, bone_front, knee, out)
	var lower_turn := _turn_to(lower_rest, bone_front, line * far - knee, out)
	_turns[upper] = above.inverse() * upper_turn
	_turns[lower] = upper_turn.inverse() * lower_turn


# The left comes up too high, bent, and stamps down; the right drags, stiff and
# turned out.
func _leg(name_: String, side: float, ahead: float, walking: float) -> void:
	var thigh := 0.0
	var shin := 0.0
	if side < 0.0:
		var up := maxf(ahead, 0.0)
		thigh = 52.0 * up - 16.0 * maxf(-ahead, 0.0)
		shin = -78.0 * up * up
	else:
		thigh = 15.0 * ahead
		shin = -5.0
	# The hips' own bend is taken back: the legs stay up under the bow, the knees
	# a little broken and out.
	_turns[StringName("thigh." + name_)] = _lean(-9.0 * (1.0 - 0.6 * _bow)) * _tilt(34.0 * _bow + thigh * walking + 9.0) * _twist(-side * (14.0 if side < 0.0 else 34.0))
	_turns[StringName("shin." + name_)] = _tilt(shin * walking - 16.0)
	_turns[StringName("foot." + name_)] = _tilt(7.0)


func _arm(name_: String, side: float, reach: float) -> void:
	# Each arm as the ways of the upper arm, of the forearm and of the hand, and
	# where the palm looks, in the chest's axes. Hanging, the elbows stand out and
	# the hands dangle from the wrists, never two alike.
	var sway := 0.14 * sin(_stride * 0.5 + side)
	var hung := [Vector3(0.42 * side, -0.9, 0.1 + sway), Vector3(-0.16 * side, -0.92, -0.34 - sway), Vector3(-0.3 * side, -0.9, 0.25), Vector3(-0.3 * side, 0.0, 1.0)]
	var open := [Vector3(0.75 * side, -0.35, -0.5), Vector3(0.1 * side, 0.5, -0.8), Vector3(0.25 * side, 0.8, -0.5), Vector3(-side, 0.0, -0.2)]
	var shut := [Vector3(0.42 * side, -0.5, -0.7), Vector3(-0.66 * side, 0.4, -0.64), Vector3(-0.05 * side, 0.85, -0.5), Vector3(-side, 0.0, 0.0)]
	# In the bow, his right goes across the waist and his left up behind him.
	var bowed := [Vector3(-0.75, 0.35, 0.6), Vector3(-0.55, 0.8, 0.1), Vector3(-0.5, 0.4, -0.8), Vector3(0.0, -0.5, -1.0)]
	if side > 0.0:
		bowed = [Vector3(0.45, -0.8, -0.3), Vector3(-0.85, -0.05, -0.5), Vector3(-1.0, 0.0, -0.1), Vector3(0.0, 0.0, 1.0)]
	var high := 0.35 if side < 0.0 else -0.15
	var out := [Vector3(0.5 * side, high, -0.8), Vector3(-0.2 * side, 0.1 + high, -1.0), Vector3(0.1 * side, 0.1, -1.0), Vector3(-0.2 * side, -0.9, -0.3)]
	var raised := smoothstep(0.0, 0.45, clap)
	var together := smoothstep(0.55, 0.95, clap)
	var ways: Array[Vector3] = []
	for index: int in 4:
		var way: Vector3 = (hung[index] as Vector3).lerp(open[index], raised).lerp(shut[index], together)
		ways.append(way.lerp(bowed[index], _bow).lerp(out[index], reach).normalized())
	if side > 0.0:
		ways[0] = ways[0].rotated(Vector3.BACK, deg_to_rad(_twitch.y))
	var upper := StringName("upperarm." + name_)
	var fore := StringName("forearm." + name_)
	var hand := StringName("hand." + name_)
	var upper_rest := _joint(fore) - _joint(upper)
	var fore_rest := _joint(hand) - _joint(fore)
	var palm_rest := Vector3(fore_rest.y, -fore_rest.x, 0.0)
	if palm_rest.x * side > 0.0:
		palm_rest = -palm_rest
	var upper_turn := _turn_to(upper_rest, Vector3.FORWARD, ways[0], Vector3(0.0, 0.6, -0.8))
	var fore_turn := _turn_to(fore_rest, palm_rest, ways[1], ways[3])
	var hand_turn := _turn_to(fore_rest, palm_rest, ways[2], ways[3])
	_turns[upper] = upper_turn
	_turns[fore] = upper_turn.inverse() * fore_turn
	_turns[hand] = fore_turn.inverse() * hand_turn


# The turn that takes a way, and one across it, to two others.
func _turn_to(rest: Vector3, rest_across: Vector3, wanted: Vector3, wanted_across: Vector3) -> Basis:
	return _frame(wanted, wanted_across) * _frame(rest, rest_across).transposed()


func _frame(way: Vector3, across: Vector3) -> Basis:
	var line := way.normalized()
	var beside := (across - line * across.dot(line)).normalized()
	return Basis(line, beside, line.cross(beside))


# Dark on the ground under him, or he hung over it.
func _lay_shadow() -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.75), Color(0.0, 0.0, 0.0, 0.0)])
	var round_ := GradientTexture2D.new()
	round_.gradient = fade
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = round_
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_shadow.mesh = plane
	_shadow.material_override = material
	_shadow.position.y = 0.02
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


func _tilt(degrees: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(degrees))


func _lean(degrees: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(degrees))


func _twist(degrees: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(degrees))


func _joint(bone: StringName) -> Vector3:
	return _skeleton.get_bone_global_rest(_bone(bone)).origin


func _bone(bone: StringName) -> int:
	return _skeleton.find_bone(bone)


func _pose() -> void:
	for bone: StringName in _turns:
		var index := _bone(bone)
		var parent := _skeleton.get_bone_parent(index)
		var above := _skeleton.get_bone_global_rest(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
		var turned := above.inverse() * _turns[bone] * above * _skeleton.get_bone_rest(index).basis.orthonormalized()
		_skeleton.set_bone_pose_rotation(index, turned.get_rotation_quaternion())
	# With his knees bent he would hang in the air: down until a foot is on the ground.
	var low := INF
	for foot: StringName in [&"foot.L", &"foot.R"]:
		low = minf(low, _skeleton.get_bone_global_pose(_bone(foot)).origin.y - _joint(foot).y)
	var turned := smoothstep(0.0, 1.0, _run)
	var size := lerpf(SIZE, CRAWL_SIZE, turned)
	_skeleton.set_bone_pose_scale(_bone(&"head"), Vector3.ONE * lerpf(1.0, CRAWL_HEAD, turned))
	_model.scale = Vector3.ONE * size
	_model.position.y = lerpf(-low, CRAWL_HEIGHT * (1.0 - _sunk()) - _joint(&"hips").y + 0.05 * absf(sin(_stride)), turned) * size
	var head := _skeleton.get_bone_global_pose(_bone(&"head"))
	var up := head.basis * _skeleton.get_bone_global_rest(_bone(&"head")).basis.inverse() * Vector3.UP
	var face := _skeleton.global_transform * (head.origin + up * FACE_UP)
	_face = transform * to_local(face)
	_tone.set_shader_parameter(&"face_at", face)
	_tone.set_shader_parameter(&"face_size", FACE_WIDE * size * CRAWL_HEAD)
	_shadow.scale = Vector3(lerpf(0.9, 2.9, turned), 1.0, lerpf(0.6, 2.7, turned))
