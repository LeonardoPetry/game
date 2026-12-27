# The search as the player sees it (card #216, on trial): the right hand digs in the
# place, the place jolts, what is in it flies out, and the find comes up in the hand.
# It hangs from the eyes. Before this the search was a bar and a rustle of cloth
# (Matheus, 26/12: "ta bem ruim").
class_name RummageHand
extends Node3D

const HAND := preload("res://assets/graphics/player/open_hand.glb")
const GLOVE := preload("res://assets/graphics/player/open_glove.tres")
## Seconds of each dig: in, a sweep, and out.
const DIG := 0.85
## Where the hand is before digging, at the bottom of a dig, and showing a find.
const AWAY := Vector3(0.3, -0.62, -0.34)
const OVER := Vector3(0.15, -0.17, -0.5)
const DEEP := Vector3(0.04, -0.16, -0.78)
const SHOWS := Vector3(0.13, -0.2, -0.44)
const SHOW_SECONDS := 1.9
## The longest side of a find in the hand.
const FIND_SIZE := 0.17
const RATE := 11.0

## Told at the bottom of each dig, how hard from 0 to 1.
signal dug(strength: float)

var _hand := HAND.instantiate() as Node3D
var _held := Node3D.new()
var _time := 0.0
var _digs := -1
var _sweep := 0.0
var _showing := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for mesh: MeshInstance3D in _hand.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = GLOVE
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hand)
	add_child(_held)
	_hand.position = AWAY
	_hand.hide()


## The find in the hand, or null for the empty palm.
func show_find(find: FindDef) -> void:
	_showing = SHOW_SECONDS
	for old: Node in _held.get_children():
		old.queue_free()
	if find == null:
		return
	var model := StopModel.find_model(find)
	_held.add_child(model)
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(model):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := find_box()
	var by := FIND_SIZE / maxf(box.get_longest_axis_size(), 0.001)
	model.scale *= by
	model.position = (model.position - box.get_center()) * by


## What the hand shows, as the hand holds it.
func find_box() -> AABB:
	var box := AABB()
	for model: Node in _held.get_children():
		if model.is_queued_for_deletion():
			continue
		for mesh: MeshInstance3D in RefugeCamp.meshes_of(model):
			var part := _held.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


func shows() -> bool:
	return _showing > 0.0


func advance(delta: float, digging: bool) -> void:
	_showing = maxf(_showing - delta, 0.0)
	var to := AWAY
	var turn := Vector3(-1.9, 0.25, 0.0)
	if _showing > 0.35:
		to = SHOWS
		turn = Vector3(-0.75, 0.5, 0.35)
	elif digging and _showing <= 0.0:
		_time += delta
		var dig := int(_time / DIG)
		var share := fmod(_time, DIG) / DIG
		var down := sin(share * PI)
		if dig != _digs and share > 0.35:
			_digs = dig
			_sweep = _rng.randf_range(-0.16, 0.12)
			dug.emit(_rng.randf_range(0.5, 1.0))
		to = OVER.lerp(DEEP, down) + Vector3(_sweep * down + 0.025 * sin(_time * 21.0) * down, 0.0, 0.0)
		turn = Vector3(-1.0 - 0.45 * down, 0.3 + _sweep * 2.0, 0.3 * sin(_time * 9.0) * down)
	var share_now := 1.0 - exp(-RATE * delta)
	_hand.position = _hand.position.lerp(to, share_now)
	_hand.quaternion = _hand.quaternion.slerp(Quaternion.from_euler(turn), share_now)
	_hand.visible = _hand.position.distance_to(AWAY) > 0.03
	_held.visible = _hand.visible and _showing > 0.0
	# Over the palm, turning past the eyes: from the side a page is only a line.
	_held.position = _hand.position + Vector3(-0.06, 0.135, 0.05)
	_held.rotation = Vector3(0.25, (_showing - SHOW_SECONDS * 0.5) * 0.9, 0.0)
