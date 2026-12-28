# The Apresentador on the road behind the carriage (card #159; docs/run.md, section
# 4), seen through the door the player opens to watch it. How far he is, whether he
# walks or bows and whether he is there at all are the core's (RunRules): this only
# shows it, and reads it every frame, so a run loaded halfway opens with him where he
# was, walking or bowed. The model comes from tools/blender/tripo_body.py and is moved
# bone by bone. Nothing in him moves as a man's (Matheus, 22/12): he changes pose in
# jerks, a few times a second; his back is an S; one leg comes up too high and the
# other drags; the arms hang while he walks and go up for the clap; something in him
# twitches. He bows too far, his face still on whoever looks, and the longer he bows
# the further his head turns. Bowing, he stands on the road, which takes him some way
# from the carriage: held at one distance he slid over the ground. It is only a little
# way, slower and slower, or his place on the screen would lie about how near he is;
# he makes it up after.
# The turns are written in his own axes, facing -Z with his left on -X, each one of
# a bone and all it carries; _pose() takes them to the skeleton's.
# Decoration (docs/arquitetura.md, section 6): the twitches draw from a generator of
# their own and touch no rule.
# Left out on purpose: his hand at the door and whom he takes, which are of
# game/carriage/taken_scene.gd and game/ui/point_out.gd (card #160); the
# crawling of the trial stretch (card #153), which waits for the playtest; his steps'
# sound; and the lightning on him.
class_name RingmasterFigure
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const MODEL := preload("res://assets/graphics/visitors/ringmaster.glb")
const Paint := preload("res://game/carriage/ringmaster.gdshader")
const PAINT := preload("res://assets/graphics/visitors/ringmaster_albedo.png")
## Where he stands with no time left, how far off the middle of the road, and the
## metres for each second he is away.
const AT_DOOR := 2.6
const BESIDE := 0.15
const METRES_PER_SECOND := 0.3
## The most he moves along the road as the core puts him farther, as when the
## carriage sets off, in seconds of his way for each second.
const FALLS_BACK := 10.0
## He is taller than a man.
const SIZE := 1.25
## How bright his paint is at the door, how much of the fog he takes at FAR metres,
## and its colour.
const NEAR_TONE := Color(0.85, 0.8, 0.76)
const FOG := Color(0.205, 0.159, 0.113)
const FOG_SHARE := 0.45
const FAR := 34.0
## Seconds he takes to come out of the dark, or to go back into it.
const FADE_SECONDS := 1.2
const BOW_RATE := 5.0
## How far the road takes him while he bows, at the most, far away and at the door,
## and how fast he makes it up, in metres per second.
const LEFT_FAR := 4.0
const LEFT_NEAR := 0.6
const LEFT_FAR_AT := 30.0
const CATCH_UP := 1.5
## His stride with the carriage standing, and behind it at full speed.
const STRIDE_RATE := 2.6
const STRIDE_RATE_RIDING := 6.0
## How many poses he takes in a second: few, so he goes from one to the next.
const POSES := 9.0
## How far his head turns on its side while he bows, and in how long.
const HEAD_TURN := 105.0
const HEAD_TURN_SECONDS := 11.0
## Seconds a clap takes: his hands are together as it is heard, and part after.
const CLAP_SECONDS := 0.55

@export var stage: Stage
@export var sounds: GameSounds

# The clap under way, from 1 (hands together) to 0 (apart).
var _clap := 0.0
var _seconds := 0.0
var _presence := 0.0
var _bow := 0.0
var _bowed_for := 0.0
var _left := 0.0
var _stride := 0.0
# Since the last pose; from more than one, so that the first is taken at once.
var _since_pose := 1.0
var _next_twitch := 1.5
# What the twitch turns while it lasts: the neck, a shoulder and the back.
var _twitch := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _rules: RunRules
var _paint := ShaderMaterial.new()
var _shadow_paint := StandardMaterial3D.new()
var _model: Node3D
var _skeleton: Skeleton3D
# Each bone's turn, in his axes, before it is given to the skeleton.
var _turns: Dictionary[StringName, Basis] = {}


func _ready() -> void:
	_rng.randomize()
	_model = MODEL.instantiate() as Node3D
	# Toward the carriage, which is at +z of him.
	_model.rotation.y = PI
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_paint.shader = Paint
	_paint.set_shader_parameter(&"image", PAINT)
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _paint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lay_shadow()
	hide()
	if sounds != null:
		sounds.clapped.connect(func(_near: float) -> void: _clap = 1.0)


func _process(delta: float) -> void:
	var rules := Game.rules
	var seconds := rules.ringmaster_seconds() if rules != null else -1.0
	if rules != _rules:
		# A run begun or loaded is met as it is.
		_rules = rules
		_presence = 1.0 if seconds >= 0.0 else 0.0
		_seconds = seconds
		_left = 0.0
		_bow = 1.0 if seconds >= 0.0 and rules.ringmaster_bows() else 0.0
		_since_pose = 1.0
	if rules != null and rules.state.region == &"":
		# The camp is where the road was: there is no dark to go back into.
		_presence = 0.0
	var pace := stage.pace() * Stage.TOP_SPEED if stage != null else 0.0
	show_at(seconds, seconds >= 0.0 and rules.ringmaster_bows(), pace, delta)


## Puts him this many seconds behind, walking or bowing, with the road running this
## fast from under the carriage; with a negative time he goes back into the dark from
## where he is. Public for the tests, which drive time by hand.
func show_at(seconds: float, bowing: bool, ground_speed: float, delta: float) -> void:
	var there := seconds >= 0.0
	if there:
		_seconds = seconds if _presence <= 0.0 else minf(seconds, _seconds + FALLS_BACK * delta)
	if not _come_or_go(there, bowing, delta):
		return
	_clap = maxf(_clap - delta / CLAP_SECONDS, 0.0)
	if bowing:
		var most := lerpf(LEFT_NEAR, LEFT_FAR, clampf(_seconds / LEFT_FAR_AT, 0.0, 1.0))
		_left += ground_speed * delta * clampf(1.0 - _left / most, 0.0, 1.0)
	else:
		_left = move_toward(_left, 0.0, CATCH_UP * delta)
		_stride += delta * lerpf(STRIDE_RATE, STRIDE_RATE_RIDING, clampf(ground_speed / Stage.TOP_SPEED, 0.0, 1.0))
	position = Vector3(BESIDE, Stage.GROUND_HEIGHT, -AT_DOOR - _seconds * METRES_PER_SECOND - _left)
	var far := clampf(-position.z / FAR, 0.0, 1.0)
	# He is on the road, which swings behind as the carriage turns (crossroads_view.gd);
	# but not at the door, which he holds.
	if stage != null:
		position = position.rotated(Vector3.UP, stage.rotation.y * smoothstep(3.0, 10.0, -position.z))
	_paint.set_shader_parameter(&"tone", NEAR_TONE.lerp(Color.BLACK, far))
	_paint.set_shader_parameter(&"fog", FOG * FOG_SHARE * far)
	_paint.set_shader_parameter(&"presence", _presence)
	_move(delta)


## Stands or bows where he was put, on the ground of the theater and not on the road,
## for whoever plays the show's end (card #180). His own process must be off.
func perform(there: bool, bowing: bool, delta: float) -> void:
	if not _come_or_go(there, bowing, delta):
		return
	_paint.set_shader_parameter(&"tone", NEAR_TONE)
	_paint.set_shader_parameter(&"fog", Color.BLACK)
	_paint.set_shader_parameter(&"presence", _presence)
	_move(delta)


# Answers whether any of him is there.
func _come_or_go(there: bool, bowing: bool, delta: float) -> bool:
	_presence = move_toward(_presence, 1.0 if there else 0.0, delta / FADE_SECONDS)
	visible = _presence > 0.0
	if not visible:
		_left = 0.0
		_bow = 0.0
		return false
	_bow = lerpf(_bow, 1.0 if bowing else 0.0, 1.0 - exp(-BOW_RATE * delta))
	_bowed_for = _bowed_for + delta if bowing else 0.0
	return true


func _move(delta: float) -> void:
	_shadow_paint.albedo_color.a = _presence
	_since_pose += delta
	# The hands are together as the clap is heard, not at the pose after it.
	if _since_pose < 1.0 / POSES and _clap < 1.0 - delta / CLAP_SECONDS * 1.5:
		return
	_since_pose = 0.0
	_jerk()
	_stand()


# A twitch lasts one pose.
func _jerk() -> void:
	_twitch = Vector3.ZERO
	_next_twitch -= 1.0 / POSES
	if _next_twitch > 0.0:
		return
	_next_twitch = _rng.randf_range(0.5, 2.6)
	_twitch = Vector3(_rng.randf_range(-38.0, 38.0), _rng.randf_range(-22.0, 22.0), _rng.randf_range(-9.0, 9.0))


func _stand() -> void:
	var walking := 1.0 - _bow
	var step := sin(_stride)
	var straight := 1.0 - 0.6 * _bow
	_turns.clear()
	# The S of his back: each part leans against the one below it. The body falls
	# over the leg that drags.
	var fall := 7.0 * step * walking
	_turns[&"hips"] = _tilt(-34.0 * _bow) * _lean(9.0 * straight + fall)
	_turns[&"spine"] = _tilt(-34.0 * _bow - 7.0) * _lean(-19.0 * straight - 0.6 * fall + _twitch.z)
	_turns[&"chest"] = _tilt(-24.0 * _bow - 5.0) * _lean(17.0 * straight) * _twist(-10.0 + 9.0 * step * walking)
	var turned := lerpf(24.0 + 8.0 * step * walking, HEAD_TURN, clampf(_bowed_for / HEAD_TURN_SECONDS, 0.0, 1.0))
	# His face stays on whoever looks, whatever the back does.
	_turns[&"neck"] = _tilt(36.0 * _bow + 6.0) * _lean(-0.35 * turned)
	_turns[&"head"] = _tilt(52.0 * _bow + 6.0) * _lean(-0.65 * turned + _twitch.x)
	for side: float in [-1.0, 1.0]:
		var end := "L" if side < 0.0 else "R"
		_leg(end, side, step * side, walking)
		_arm(end, side)
	_pose()


# The left comes up too high, bent, and stamps down; the right drags, stiff and
# turned out.
func _leg(end: String, side: float, ahead: float, walking: float) -> void:
	var thigh := 15.0 * ahead
	var shin := -5.0
	if side < 0.0:
		var up := maxf(ahead, 0.0)
		thigh = 52.0 * up - 16.0 * maxf(-ahead, 0.0)
		shin = -78.0 * up * up
	# The hips' own bend is taken back: the legs stay up under the bow, the knees a
	# little broken and out.
	_turns[StringName("thigh." + end)] = _lean(-9.0 * (1.0 - 0.6 * _bow)) * _tilt(34.0 * _bow + thigh * walking + 9.0) * _twist(-side * (14.0 if side < 0.0 else 34.0))
	_turns[StringName("shin." + end)] = _tilt(shin * walking - 16.0)
	_turns[StringName("foot." + end)] = _tilt(7.0)


# Each arm as the ways of the upper arm, of the forearm and of the hand, and where
# the palm looks, in the chest's axes.
func _arm(end: String, side: float) -> void:
	# Hanging, the elbows stand out and the hands dangle, never two alike.
	var sway := 0.14 * sin(_stride * 0.5 + side)
	var hung: Array[Vector3] = [Vector3(0.42 * side, -0.9, 0.1 + sway), Vector3(-0.16 * side, -0.92, -0.34 - sway), Vector3(-0.3 * side, -0.9, 0.25), Vector3(-0.3 * side, 0.0, 1.0)]
	var open: Array[Vector3] = [Vector3(0.75 * side, -0.35, -0.5), Vector3(0.1 * side, 0.5, -0.8), Vector3(0.25 * side, 0.8, -0.5), Vector3(-side, 0.0, -0.2)]
	var shut: Array[Vector3] = [Vector3(0.42 * side, -0.5, -0.7), Vector3(-0.9 * side, 0.4, -0.64), Vector3(-0.05 * side, 0.85, -0.5), Vector3(-side, 0.0, 0.0)]
	# In the bow, his right goes across the waist and his left up behind him.
	var bowed: Array[Vector3] = [Vector3(-0.75, 0.35, 0.6), Vector3(-0.55, 0.8, 0.1), Vector3(-0.5, 0.4, -0.8), Vector3(0.0, -0.5, -1.0)]
	if side > 0.0:
		bowed = [Vector3(0.45, -0.8, -0.3), Vector3(-0.85, -0.05, -0.5), Vector3(-1.0, 0.0, -0.1), Vector3(0.0, 0.0, 1.0)]
	var raised := smoothstep(0.0, 0.45, _clap)
	var together := smoothstep(0.55, 0.9, _clap)
	var ways: Array[Vector3] = []
	for index: int in 4:
		var way := hung[index].lerp(open[index], raised).lerp(shut[index], together)
		ways.append(way.lerp(bowed[index], _bow).normalized())
	if side > 0.0:
		ways[0] = ways[0].rotated(Vector3.BACK, deg_to_rad(_twitch.y * (1.0 - raised)))
	var upper := StringName("upperarm." + end)
	var fore := StringName("forearm." + end)
	var hand := StringName("hand." + end)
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
static func _turn_to(rest: Vector3, rest_across: Vector3, wanted: Vector3, wanted_across: Vector3) -> Basis:
	return _frame(wanted, wanted_across) * _frame(rest, rest_across).transposed()


static func _frame(way: Vector3, across: Vector3) -> Basis:
	var line := way.normalized()
	var beside := (across - line * across.dot(line)).normalized()
	return Basis(line, beside, line.cross(beside))


func _pose() -> void:
	for bone: StringName in _turns:
		var index := _skeleton.find_bone(bone)
		var parent := _skeleton.get_bone_parent(index)
		var above := _skeleton.get_bone_global_rest(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
		var turned := above.inverse() * _turns[bone] * above * _skeleton.get_bone_rest(index).basis.orthonormalized()
		_skeleton.set_bone_pose_rotation(index, turned.get_rotation_quaternion())
	# With his knees bent he would hang in the air: down until a foot is on the ground.
	var low := INF
	for foot: StringName in [&"foot.L", &"foot.R"]:
		low = minf(low, _skeleton.get_bone_global_pose(_skeleton.find_bone(foot)).origin.y - _joint(foot).y)
	_model.scale = Vector3.ONE * SIZE
	_model.position.y = -low * SIZE


# Dark on the ground under him, or he hung over it.
func _lay_shadow() -> void:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.75), Color(0.0, 0.0, 0.0, 0.0)])
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	_shadow_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_paint.albedo_texture = spot
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.9, 0.6)
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = plane
	shadow.material_override = _shadow_paint
	shadow.position.y = 0.02
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)


static func _tilt(degrees: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(degrees))


static func _lean(degrees: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(degrees))


static func _twist(degrees: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(degrees))


func _joint(bone: StringName) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin
