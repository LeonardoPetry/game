# The body of whoever spies on the player (card #199, game/scares/window_spy.gd and
# lens_face.gd): a visitor's model moved bone by bone. Held stiff and turned whole, it
# looked like a paper figure stuck through the wall (Matheus, 24/12).
# It stands outside, square to the window, and bends to it from the back; the window
# has no glass, so the hands hold its wood, the sill and the posts, fingers in; the
# head follows the eyes of the player. Nothing in it is smooth: it changes pose a few
# times a second, as the Apresentador does, and the more agitated the further the head
# snaps, the shoulders jump and the hands slap.
# Spaces: the model faces -Z, its left on -X. `glass` is where it leans: a transform
# whose origin is the middle of the window (or of the periscope's lens) and whose -Z
# goes in to the player.
# Left out on purpose: the fingers, which have no bones.
class_name SpyFigure
extends Node3D

const Paint := preload("res://game/scares/spy.gdshader")
## Poses in a second.
const POSES := 13.0
## The layer of the light that falls on it alone, besides the cabin's.
const LIT_BY := 1 << 9
## Half of the window's opening.
const WOOD := Vector2(0.255, 0.28)
## Half a hand's thickness, and how far out of the wall the wrist stays.
const PALM := 0.028
const WRIST_OUT := 0.035
const ARM_SIDES: Array[String] = ["L", "R"]
## How far the head turns to follow, in radians.
const NECK := Vector2(1.1, 0.6)

## From 0, still and breathing, to 1, thrashing.
var agitation := 0.0:
	set(value):
		# Thrashing begins at once, not when the quiet one's wait is over.
		if value > agitation + 0.3:
			_until_snap = 0.0
			_until_pose = 0.0
		agitation = value
## Whether it holds a window's frame (half of the opening: wood) or lies on the glass.
var framed := false
## Hanging upside down through a hatch (game/scares/roof_walker.gd): the hands hold its rim.
var hanging := false
## Where the right hand gropes, in the world, or Vector3.INF: the arm goes in through the
## window and grows as long as it must (card #201).
var gropes := Vector3.INF:
	set(value):
		gropes = value
		_paint.set_shader_parameter(&"arm_in", value.is_finite())
## Where its eyes go, from the glass; where each hand lies on it (across, up); and
## what it looks at, in the world.
var eyes := Vector3(0.0, 0.04, 0.16)
var hands: Array[Vector2] = [Vector2(-0.19, -0.1), Vector2(0.2, -0.17)]
var watched := Vector3.ZERO
## How far it bends to the glass, in radians.
var bend := 0.42
## Half of the opening it holds, if not the cabin's.
var wood := WOOD

var _skeleton: Skeleton3D
var _paint := ShaderMaterial.new()
var _model: Node3D
var _tall := 0.0
var _size := 1.0
var _glass: Node3D
var _until_pose := 0.0
var _clock := 0.0
var _roll := 0.0
var _snap := Vector3.ZERO
var _until_snap := 0.0
var _shrug := 0.0
var _off: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _lifted: Array[float] = [0.0, 0.0]
# In a frame: on the sill or on its own post, and where along it.
var _on_sill: Array[bool] = [true, false]
var _along: Array[float] = [0.15, -0.02]
var _rng := RandomNumberGenerator.new()


## Leaning on this glass, this much larger than they are. Within a wall, only the
## opening shows what is in the cabin, whose space this is.
static func at(glass: Node3D, body: BodyDef, size: float, cabin: Node3D = null) -> SpyFigure:
	var figure := SpyFigure.new()
	figure._glass = glass
	figure._size = size
	figure._build(body)
	glass.add_child(figure)
	if cabin != null:
		figure._paint.set_shader_parameter(&"walled", true)
		figure._paint.set_shader_parameter(&"to_cabin", Projection(cabin.global_transform.affine_inverse()))
	figure.pose()
	return figure


func _build(body: BodyDef) -> void:
	_rng.randomize()
	_model = body.model.instantiate() as Node3D
	add_child(_model)
	_model.scale = Vector3.ONE * _size
	_paint.shader = Paint
	_paint.set_shader_parameter(&"paint", body.albedo)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _paint
		mesh.layers = 1 | LIT_BY
		# The red of what they stand before stays off them (card #97).
		var cover := WorldView.cover_accent(mesh)
		cover.skin = mesh.skin
		cover.skeleton = cover.get_path_to(_skeleton)
		_tall = maxf(_tall, mesh.get_aabb().end.y)
	for player: AnimationPlayer in _model.find_children("*", "AnimationPlayer", true, false):
		player.free()
	# The bride's flowers: the hands are on the glass.
	var held := _skeleton.find_bone(SeatedRider.HELD)
	if held >= 0:
		_skeleton.set_bone_pose_scale(held, Vector3.ONE * 0.001)


func advance(delta: float) -> void:
	_clock += delta
	_until_pose -= delta
	_until_snap -= delta
	if _until_pose > 0.0:
		return
	_until_pose = 1.0 / POSES
	_be_erratic()
	pose()


# What each pose adds: a held wrong angle of the head that changes all at once, a
# shiver on top, a shoulder, a hand that lifts and slaps down elsewhere.
func _be_erratic() -> void:
	if _until_snap <= 0.0:
		_until_snap = lerpf(_rng.randf_range(0.7, 1.8), _rng.randf_range(0.07, 0.24), agitation)
		var far := lerpf(0.22, 1.0, agitation)
		var side := -signf(_roll) if _roll != 0.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
		_roll = side * _rng.randf_range(0.35, 0.85) * far
		_snap = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.55, 0.55), 0.0) * far
		_shrug = _rng.randf_range(-0.5, 1.0) * far
		if agitation > 0.3:
			var hand := _rng.randi() % 2
			_off[hand] = Vector2(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.05, 0.22))
			_lifted[hand] = 1.0
			_on_sill[hand] = _rng.randf() < 0.5
			_along[hand] = _rng.randf_range(0.08, 0.2) if _on_sill[hand] else _rng.randf_range(-0.16, 0.14)
	for hand: int in 2:
		_lifted[hand] = maxf(_lifted[hand] - 0.5, 0.0)
		# Slides down by its own weight.
		_off[hand].y = maxf(_off[hand].y - 0.006, -0.06)


## A hand comes off the glass and down on it again.
func slap() -> void:
	_lifted[1] = 1.0


## Puts every bone where it is now.
func pose() -> void:
	var shiver := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * lerpf(0.008, 0.07, agitation)
	var breath := sin(_clock * 2.6) * 0.03
	_turn("spine", Basis(Vector3.RIGHT, -bend * 0.5) * Basis(Vector3.BACK, _roll * 0.12))
	_turn("chest", Basis(Vector3.RIGHT, -bend * 0.5 + breath) * Basis(Vector3.BACK, _roll * 0.15 + shiver.z * 0.4))
	_turn("neck", Basis(Vector3.RIGHT, -0.15) * Basis(Vector3.BACK, _roll * 0.35))
	# The feet are put so that the eyes come where they should, twitches left out of it.
	var head := _bone("head")
	var skull := _skeleton.get_bone_global_pose(head).origin
	var face := skull + Vector3(0.0, _tall * 0.91 - _skeleton.get_bone_global_rest(head).origin.y, -0.07)
	position = eyes - face * _size + Vector3(_roll * 0.07, -absf(_roll) * 0.02, _snap.x * 0.08)
	_look(head, skull, shiver)
	for side: int in 2:
		if side == 1 and gropes.is_finite():
			_grope(side)
		else:
			_reach(side)


func _look(head: int, skull: Vector3, shiver: Vector3) -> void:
	var way := _model.global_transform.affine_inverse() * watched - skull
	var yaw := clampf(atan2(-way.x, -way.z), -NECK.x, NECK.x)
	var pitch := clampf(atan2(way.y, Vector2(way.x, way.z).length()), -NECK.y, NECK.y)
	var turn := Basis(Vector3.UP, yaw + _snap.y + shiver.y) * Basis(Vector3.RIGHT, pitch + _snap.x + shiver.x) * Basis(Vector3.BACK, _roll + shiver.z)
	_skeleton.set_bone_global_pose(head, Transform3D(turn * _skeleton.get_bone_global_rest(head).basis.orthonormalized(), skull))


# In through the middle of the opening, and on from there, stretched: what is wrong with it
# is how long it is.
func _grope(side: int) -> void:
	var letter := ARM_SIDES[side]
	var upper := _bone("upperarm." + letter)
	var fore := _bone("forearm." + letter)
	var hand := _bone("hand." + letter)
	var to_model := _model.global_transform.affine_inverse()
	var sill := to_model * _glass.global_transform * Vector3(0.06, -wood.y + 0.09, -0.2)
	var tremble := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * 0.02
	var end := to_model * gropes + tremble
	var way := (end - sill).normalized()
	# Only the upper arm grows: stretched, the sleeve would swallow the hand.
	var elbow := end - way * _rest(fore).distance_to(_rest(hand))
	_stretch(upper, fore, sill if (elbow - sill).dot(way) > 0.1 else elbow - way * 0.1, elbow)
	_stretch(fore, hand, elbow, end)
	var fingers := (_rest(hand) - _rest(fore)).normalized()
	var turn := Basis(way, sin(_clock * 5.0) * 0.5) * Basis(Quaternion(fingers, way))
	_skeleton.set_bone_global_pose(hand, Transform3D(turn * _skeleton.get_bone_global_rest(hand).basis.orthonormalized(), end))


# This bone from here to there, as long as that is, and no thicker.
func _stretch(bone: int, next: int, from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	var by := maxf(from.distance_to(to) / _rest(bone).distance_to(_rest(next)), 0.05) - 1.0
	var longer := Basis(Vector3.RIGHT + way * way.x * by, Vector3.UP + way * way.y * by, Vector3.BACK + way * way.z * by)
	_skeleton.set_bone_global_pose(bone, Transform3D(longer * _aimed(bone, next, way), from))


# Two bones to where the palm holds, the elbow out, and the hand flat there.
func _reach(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	var letter := ARM_SIDES[side]
	var upper := _bone("upperarm." + letter)
	var fore := _bone("forearm." + letter)
	var hand := _bone("hand." + letter)
	var parent := _skeleton.get_bone_parent(upper)
	var shoulder := (_skeleton.get_bone_global_pose(parent) * _skeleton.get_bone_rest(upper)).origin + Vector3(0.0, 0.03 * _shrug * out, 0.0)
	var to_model := _model.global_transform.affine_inverse() * _glass.global_transform
	var hold := _hold(side, out)
	var wrist := to_model * hold.origin
	var long_a := _rest(upper).distance_to(_rest(fore))
	var long_b := _rest(fore).distance_to(_rest(hand))
	var way := wrist - shoulder
	var far := clampf(way.length(), absf(long_a - long_b) + 0.01, (long_a + long_b) * 0.995)
	way = way.normalized()
	var along := (long_a * long_a - long_b * long_b + far * far) / (2.0 * far)
	var pole := Vector3(out, 0.45, 0.7) if framed else Vector3(out * 0.9, -1.0, 0.35)
	pole = (pole - way * pole.dot(way)).normalized()
	var elbow := shoulder + way * along + pole * sqrt(maxf(long_a * long_a - along * along, 0.0))
	_skeleton.set_bone_global_pose(upper, Transform3D(_aimed(upper, fore, elbow - shoulder), shoulder))
	var end := shoulder + way * far
	_skeleton.set_bone_global_pose(fore, Transform3D(_aimed(fore, hand, end - elbow), elbow))
	# In the rest pose the fingers go on from the forearm and the palm looks at the thigh.
	var fingers := (_rest(hand) - _rest(fore)).normalized()
	var palm := Vector3(-out, 0.0, 0.0)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var here := Basis(fingers.cross(palm), fingers, palm)
	_skeleton.set_bone_global_pose(hand, Transform3D(hold.basis * here.inverse() * _skeleton.get_bone_global_rest(hand).basis.orthonormalized(), end))


# Where a wrist goes, from the glass, and how the hand lies: y along the fingers, z out
# of the palm.
func _hold(side: int, out: float) -> Transform3D:
	var fingers := Vector3(out * (0.12 + 0.5 * _off[side].x), 1.0, 0.0).normalized()
	var palm := Vector3.FORWARD
	var at := Vector3(hands[side].x + _off[side].x, hands[side].y + _off[side].y, 0.035)
	if framed and _on_sill[side]:
		palm = Vector3.DOWN
		fingers = Vector3(-out * 0.25, 0.0, -1.0).normalized()
		at = Vector3(out * _along[side], PALM - wood.y, WRIST_OUT)
	elif framed:
		palm = Vector3(out, 0.0, 0.0)
		fingers = Vector3(0.0, 0.45, -1.0).normalized()
		at = Vector3(out * (wood.x - PALM), _along[side], WRIST_OUT)
	elif hanging:
		palm = Vector3(out, 0.0, 0.0)
		fingers = Vector3(0.0, 1.0, -0.35).normalized()
		at = Vector3(out * 0.2, -0.03, 0.04)
	return Transform3D(Basis(fingers.cross(palm), fingers, palm), at - palm * 0.12 * _lifted[side])


## Where a hand is now, in the world. For the tests.
func hand_at(side: int) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_bone("hand." + ARM_SIDES[side])).origin


func _aimed(bone: int, next: int, way: Vector3) -> Basis:
	var now := (_rest(next) - _rest(bone)).normalized()
	return Basis(Quaternion(now, way.normalized())) * _skeleton.get_bone_global_rest(bone).basis.orthonormalized()


# This turn, in the model's own axes, over where the bone below carries it.
func _turn(name_: String, turn: Basis) -> void:
	var bone := _bone(name_)
	var here := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)) * _skeleton.get_bone_rest(bone)
	_skeleton.set_bone_global_pose(bone, Transform3D(turn * here.basis, here.origin))


func _rest(bone: int) -> Vector3:
	return _skeleton.get_bone_global_rest(bone).origin


func _bone(name_: String) -> int:
	return _skeleton.find_bone(name_)
