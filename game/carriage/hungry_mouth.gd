# The mouth that opens in the cabin's floor when the carriage asks for its meal (cards
# #163 and #218; tools/blender/mouth.py). The rules own the hunger; here it only opens,
# breathes and bites shut. Put off, the meal is still owed and the mouth shuts, until the
# screen asks again (Matheus, 26/12).
# It lies before the door, on the bare boards: the rug covers the middle of the cabin.
# Its screen holds the player's head (CabinWalker.covered), and they come back looking
# ahead: the head goes down to it by itself, or the first meal, which takes five seconds,
# would end unseen.
# Left out on purpose: a body to stumble on, since it opens where whoever came back may be
# standing; and any shadow of its own, as the grafts'.
class_name HungryMouth
extends Node3D

## The boards begin to part (card #182): their sound comes with what is seen, each time
## it asks, and not with the debt.
signal opened

const MODEL := preload("res://assets/graphics/mouth/mouth.glb")
const FLOOR_SHADER := preload("res://game/carriage/hungry_floor.gdshader")
const MOUTH_SHADER := preload("res://game/carriage/hungry_mouth.gdshader")
const BOARDS := preload("res://assets/graphics/cabin/floor.png")
const AT := Vector3(0.0, 0.0, -0.05)
## The first meal's mouth is as modelled; the later ones are larger.
const LATER := 1.4
## Half the hole in the floor under the model, at its first size: inside its edge.
const HOLE := Vector2(0.4, 0.248)
## Shares of the opening per second: it opens slowly, and bites.
const OPENS := 0.8
const BITES := 4.0
## How fast the head goes down to it, and how far over it the look stops, in radians:
## the words are in the middle of the screen, and the mouth shows under them.
const LOOK_RATE := 2.2
const LOOK_OVER := 0.38

## The floor it opens in.
var boards: MeshInstance3D
## Whose head goes down to it.
var walker: CabinWalker
## The screen of the meal is up (game/main.gd).
var asking := false:
	set(value):
		if asking != value:
			asking = value
			_refresh()

var _paint := ShaderMaterial.new()
var _hole := ShaderMaterial.new()
# What hides the marked red behind the fangs. Its mesh is the mouth wide open, so it
# waits for the fangs to stand.
var _covers: Array[MeshInstance3D] = []
var _hungry := false
var _opening := 0.0
# The head is still going down to this meal.
var _looking := false


func _ready() -> void:
	name = "Mouth"
	position = AT
	_paint.shader = MOUTH_SHADER
	_paint.set_shader_parameter(&"boards", BOARDS)
	_paint.set_shader_parameter(&"paint", preload("res://assets/graphics/mouth/mouth_albedo.png"))
	_hole.shader = FLOOR_SHADER
	_hole.set_shader_parameter(&"boards", BOARDS)
	var model := MODEL.instantiate()
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _paint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_covers.append(WorldView.cover_accent(mesh))
	hide()
	Game.state_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var was_hungry := _hungry
	_hungry = asking and Game.rules != null and Game.rules.hunger != null
	if not _hungry:
		_looking = false
		return
	if not was_hungry:
		_looking = true
	scale = Vector3.ONE * (1.0 if Game.rules.hunger.args["expedition"] == "1" else LATER)
	_hole.set_shader_parameter(&"middle", Vector2(global_position.x, global_position.z))
	_hole.set_shader_parameter(&"hole", HOLE * scale.x)
	boards.material_override = _hole
	show()
	if not was_hungry:
		opened.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	if _looking:
		_draw_the_look(delta)
	_opening = move_toward(_opening, 1.0 if _hungry else 0.0, delta * (OPENS if _hungry else BITES))
	_paint.set_shader_parameter(&"opening", smoothstep(0.0, 1.0, _opening))
	for cover: MeshInstance3D in _covers:
		cover.visible = _opening > 0.9
	if _opening == 0.0 and not _hungry:
		boards.material_override = null
		hide()


func _draw_the_look(delta: float) -> void:
	# Once the screen lets the head go, it is the player's again.
	if walker == null or not walker.covered or not walker.walking or walker.seated or walker.outside() or not walker.settled():
		_looking = _opening < 1.0
		return
	var way := global_position - walker.head().origin
	var flat := Vector2(way.x, way.z).length()
	var to := Vector2(atan2(way.y, flat) + LOOK_OVER, walker.angles.y)
	# Standing on it, there is no side to turn to.
	if flat > 0.2:
		to.y = atan2(-way.x, -way.z)
	var share := 1.0 - exp(-LOOK_RATE * delta)
	walker.angles = Vector2(lerpf(walker.angles.x, to.x, share), lerp_angle(walker.angles.y, to.y, share))
