# The Apresentador on the road behind the carriage (card #153): the model of
# tools/blender/presenter.py, moved bone by bone. Nothing in him moves as a man's
# (Matheus, 22/12: a crooked man, a Slender): he changes pose in jerks, a few times
# a second; his back is an S; one leg comes up too high and the other drags; the
# arms hang and go up only for the clap; something in him twitches. He bows too
# far, his face still on whoever looks, and the longer he is watched the further
# his head turns, past what a neck allows. Near the door his arms come out.
# Bowing, he stands on the road, which takes him away from the carriage: held at one
# distance, he slid over the ground (Matheus, 22/12). Before he is too far he runs,
# crooked, his arms out, until he has made up the road, and stops dead in his bow
# again. Gone and there again, nearer, looked like a fault (Matheus, the same day).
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

const Stage := preload("res://game/stage/stage.gd")
const MODEL := preload("res://assets/graphics/visitors/presenter.glb")
const PAINT := preload("res://assets/graphics/visitors/presenter_albedo.png")
## Where he stands with no time left, and how far he is for each second of it.
const AT_DOOR := 2.1
## Off the middle of the road, so he does not walk behind the ruts' line.
const BESIDE := 0.15
const METRES_PER_SECOND := 0.36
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
const LEFT_FAR := 5.0
const LEFT_NEAR := 2.4
## Metres per second at which he makes up the road he lost, how fast his legs go for
## it, how many poses he takes in a second and how far his arms come out.
const CATCH_UP := 4.5
const STRIDE_RATE_RUNNING := 13.0
const POSES_RUNNING := 15.0
const RUN_REACH := 0.75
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

var _tone := StandardMaterial3D.new()
var _bow := 0.0
var _time := 0.0
var _still := 0.0
# The way of his stride, how far the road has taken him, whether he runs to make it
# up, and how much of the run is in his body.
var _stride := 0.0
var _left := 0.0
var _running := false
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
	# Unlit: the lantern does not reach the road, and he would be a hole in it.
	_tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tone.albedo_texture = PAINT
	_tone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_tone.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tone.emission_enabled = true
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _tone
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puts him this many seconds away, walking or bowing.
func show_at(seconds: float, bowing: bool, delta: float) -> void:
	_be_left(seconds, bowing, delta)
	var standing := bowing and not _running
	_bow = lerpf(_bow, 1.0 if standing else 0.0, 1.0 - exp(-BOW_RATE * delta * (2.0 if _running else 1.0)))
	_run = lerpf(_run, 1.0 if _running else 0.0, 1.0 - exp(-2.0 * BOW_RATE * delta))
	clap = maxf(clap - delta * 1.8, 0.0)
	_still = _still + delta if bowing else 0.0
	if not standing:
		_step_on(delta)
	_since_pose += delta
	if _since_pose < 1.0 / (POSES_RUNNING if _running else POSES * haste):
		return
	_since_pose = 0.0
	if not bowing:
		position = _place(seconds)
	var far := clampf(-position.z / 32.0, 0.0, 1.0)
	_tone.albedo_color = NEAR_TONE.lerp(Color.BLACK, far)
	_tone.emission = FOG * FOG_SHARE * far
	var reach := clampf(1.0 - seconds / REACH_FROM, 0.0, 1.0)
	_jerk(reach)
	_stand(reach)


func _place(seconds: float) -> Vector3:
	return Vector3(BESIDE, Stage.GROUND_HEIGHT, -AT_DOOR - seconds * METRES_PER_SECOND - _left)


# The road runs smoothly, so he goes with it at every frame, not by poses.
func _be_left(seconds: float, bowing: bool, delta: float) -> void:
	if bowing and not _running:
		_left += ground_speed * delta
		_running = _left > lerpf(LEFT_FAR, LEFT_NEAR, clampf(1.0 - seconds / 30.0, 0.0, 1.0))
	elif _left > 0.0:
		_running = true
		_left = maxf(_left - CATCH_UP * delta, 0.0)
	if _running and _left <= 0.0:
		_running = false
		cracked.emit()
	if bowing or _running:
		position = _place(seconds)


func _step_on(delta: float) -> void:
	_time += delta * haste
	var rate := haste * lerpf(STRIDE_RATE, STRIDE_RATE_RIDING, clampf(ground_speed / Stage.TOP_SPEED, 0.0, 1.0))
	var before := sin(_stride)
	_stride += delta * (STRIDE_RATE_RUNNING if _running else rate)
	if before < 0.0 and sin(_stride) >= 0.0:
		stamped.emit()
	elif before >= 0.0 and sin(_stride) < 0.0:
		dragged.emit()


# A twitch lasts one pose, and comes sooner the nearer he is.
func _jerk(reach: float) -> void:
	_twitch = Vector3.ZERO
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
		_arm(name_, side, maxf(reach, RUN_REACH * _run))
	_pose()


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
	_model.position.y = -low
