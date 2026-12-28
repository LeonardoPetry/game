# The playbill is pinned beside the door. Its paper is printed once, then
# only when a piece changes or the language does. No input or HUD layer.
# At the theater each piece goes from here to the stage (card #179; posts.gd uses it by the
# "use" meta of its Pick), and leaves its bare print crossed out by the red line.
extends MeshInstance3D

const PAPER := preload("res://assets/graphics/map/paper.png")
const FONT := preload("res://assets/fonts/PixelifySans-Regular.ttf")
const PIECES: Array[StringName] = [&"page", &"rope", &"mask"]
const PRINTS: Array[Texture2D] = [
	preload("res://game/carriage/playbill_page.svg"),
	preload("res://game/carriage/playbill_rope.svg"),
	preload("res://game/carriage/playbill_mask.svg"),
]
const NAMES: Array[String] = ["playbill.page", "playbill.rope", "playbill.mask"]
const SIZE := Vector2(640, 540)
const INK := Color("#261310")
const RED := Color("#752819")

var _press: SubViewport
var _paper: Node2D
var _pieces: Array[StringName] = []
var _placed: Array[StringName] = []


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = SIZE * 0.001
	mesh = sheet
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_press = SubViewport.new()
	_paper = Node2D.new()
	_press.size = Vector2i(SIZE)
	_press.disable_3d = true
	_press.gui_disable_input = true
	_press.render_target_update_mode = SubViewport.UPDATE_ONCE
	_paper.draw.connect(_print_sheet)
	_press.add_child(_paper)
	add_child(_press)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _press.get_texture()
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	paper.roughness = 1.0
	# Preserve the shapes in shadow. The lantern still reveals the ink.
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.09
	material_override = paper
	Game.state_changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_reprint()


func _refresh() -> void:
	var found: Array[StringName] = []
	var placed: Array[StringName] = []
	if Game.rules != null:
		for piece: StringName in PIECES:
			if Game.rules.has_show_piece(piece):
				found.append(piece)
			if Game.rules.is_piece_set(piece):
				placed.append(piece)
	if _pieces != found or _placed != placed:
		_pieces = found
		_placed = placed
		_reprint()


func _reprint() -> void:
	_paper.queue_redraw()
	_press.render_target_update_mode = SubViewport.UPDATE_ONCE


func _print_sheet() -> void:
	_paper.draw_texture_rect(PAPER, Rect2(Vector2.ZERO, SIZE), false)
	for margin: float in [15.0, 24.0]:
		_paper.draw_rect(Rect2(Vector2.ZERO, SIZE).grow(-margin), RED, false, 4.0)
	_paper.draw_circle(Vector2(322, 31), 12, INK)
	_paper.draw_circle(Vector2(320, 27), 10, Color("#645041"))
	_paper.draw_circle(Vector2(317, 23), 3, Color("#ead8a3"))
	_line("playbill.title", 320, 117, 78, RED)
	for side: float in [-1.0, 1.0]:
		_paper.draw_line(Vector2(51 if side < 0 else 589, 145), Vector2(320 + side * 19, 145), INK, 4)
	_paper.draw_colored_polygon(PackedVector2Array([Vector2(320, 132), Vector2(333, 145), Vector2(320, 158), Vector2(307, 145)]), RED)
	for i: int in PIECES.size():
		var x := 320 + (i - 1) * 190
		var slot := Rect2(x - 78, 176, 156, 156)
		_paper.draw_texture_rect(PRINTS[i], slot, false, INK)
		if _pieces.has(PIECES[i]):
			if not _placed.has(PIECES[i]):
				slot.position += Vector2(-4, -6)
				_paper.draw_texture_rect(PRINTS[i], slot, false)
			_paper.draw_line(Vector2(x - 60, 375), Vector2(x + 60, 370), RED, 7)
		_line(NAMES[i], x, 362, 36, INK)
	_paper.draw_line(Vector2(51, 394), Vector2(589, 394), INK, 4)
	var complete := _pieces.size() == PIECES.size()
	if not complete:
		_line("playbill.task", 320, 442, 44, INK)
	_line("playbill.finish", 320, 463 if complete else 492, 44, RED)


func _line(key: String, x: int, baseline: int, size: int, ink: Color) -> void:
	var words := tr(key)
	var width := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_paper.draw_string(FONT, Vector2(x - width * 0.5, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
