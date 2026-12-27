# What is drawn on the map's sheet (card #137; docs/brainstorm.md, "Mapa"): the
# parchment, the places as the protagonist knows them, the roads in a shaky
# hand and the slips where the rumors were noted.
# It is drawn into a viewport that the sheet in the hands wears
# (game/map/map_sheet.gd). It asks the core nothing: the map's screen
# (game/map/map.gd) hands it what to draw.
# No text here: a translated word on the sheet would be too small to read
# through the world's pixels, so the screen writes over it.
class_name MapPaper
extends Control

## The sheet's units: positions of places, roads and slips are in these.
const SHEET := Vector2(640, 400)
const DRAWING := Rect2(60, 8, 520, 384)
## The shadow each thumb casts on the sheet it holds.
const THUMB := Vector2(104, 58)
const INK := Color("#1a0d09")
const SLIP := Color("#c9a27c")

## 0 blank, 1 sketched from hearsay, 2 in ink; in the order of the drawing's
## channels, the gate last (tools/art_pipeline/map_sheet.py).
var known: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]:
	set(value):
		known = value
		_refresh()
## Each road as its two ends, its bend, whether the carriage has ridden it and whether it
## was left behind for good (card #167).
var roads: Array[Dictionary] = []
## Each slip as its rectangle and the place it tells of.
var slips: Array[Dictionary] = []
## Where the names are written: the roads stop short of them.
var names: Array[Rect2] = []

var _drawing := TextureRect.new()
var _marks := Control.new()


func _init() -> void:
	size = SHEET
	var paper := TextureRect.new()
	paper.texture = preload("res://assets/graphics/map/paper.png")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = SHEET
	add_child(paper)
	_drawing.texture = preload("res://assets/graphics/map/ink.png")
	_drawing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drawing.position = DRAWING.position
	_drawing.size = DRAWING.size
	_drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var material_ := ShaderMaterial.new()
	material_.shader = preload("res://game/map/map_ink.gdshader")
	material_.set_shader_parameter(&"sketch", preload("res://assets/graphics/map/sketch.png"))
	material_.set_shader_parameter(&"places", preload("res://assets/graphics/map/places.png"))
	_drawing.material = material_
	add_child(_drawing)
	for side: float in [-1.0, 1.0]:
		var shade := TextureRect.new()
		shade.texture = _soft_blot()
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.size = THUMB
		shade.pivot_offset = THUMB * 0.5
		shade.position = SHEET * 0.5 + Vector2(side * 290.0, 24.0) - THUMB * 0.5
		shade.rotation = side * deg_to_rad(28.0)
		add_child(shade)
	_marks.size = SHEET
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


static func _soft_blot() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color(INK, 0.6))
	fade.set_color(1, Color(INK, 0.0))
	var blot := GradientTexture2D.new()
	blot.gradient = fade
	blot.fill = GradientTexture2D.FILL_RADIAL
	blot.fill_from = Vector2(0.5, 0.5)
	blot.fill_to = Vector2(1.0, 0.5)
	return blot


func _refresh() -> void:
	var material_ := _drawing.material as ShaderMaterial
	material_.set_shader_parameter(&"known", Vector4(known[0], known[1], known[2], known[3]))
	material_.set_shader_parameter(&"gate_known", known[4])
	_marks.queue_redraw()


func _draw_marks() -> void:
	for road: Dictionary in roads:
		_road(road["from"], road["bend"], road["to"], road["ridden"])
		if road["left"]:
			_strike_out(along(road["from"], road["bend"], road["to"], 0.5))
		if road["icon"] != null:
			# A fine stroke ties each glyph to its branch, short of the cross.
			var middle := along(road["from"], road["bend"], road["to"], 0.5)
			var center: Vector2 = road["icon_rect"].get_center()
			var line := PackedVector2Array()
			for i: int in 9:
				line.append(center.move_toward(middle, 16.0).lerp(middle.move_toward(center, 19.0), i / 8.0))
			for stretch: PackedVector2Array in _clear_of_names(line):
				_hand(stretch, INK, 1.8, 0.6, 12)
			_marks.draw_texture_rect(road["icon"], road["icon_rect"], false)
	for slip: Dictionary in slips:
		_slip(slip["rect"], slip["about"])


## Where a road is after a share of its way, from 0 to 1.
static func along(from: Vector2, bend: Vector2, to: Vector2, share: float) -> Vector2:
	return from.lerp(bend, share).lerp(bend.lerp(to, share), share)


func _road(from: Vector2, bend: Vector2, to: Vector2, ridden: bool) -> void:
	var points := PackedVector2Array()
	for i: int in 41:
		points.append(along(from, bend, to, i / 40.0))
	if ridden:
		for stretch: PackedVector2Array in _clear_of_names(points):
			_hand(stretch, INK, 4.0, 1.4, 3)
		return
	for i: int in range(3, 38, 4):
		if not (_under_name(points[i]) or _under_name(points[i + 2])):
			_marks.draw_line(points[i], points[i + 2], INK, 3.4, true)


# Two quick strokes over the middle of a road nobody will take any more.
func _strike_out(at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var stroke := PackedVector2Array()
		for i: int in 7:
			stroke.append(at + Vector2(lerpf(-13.0, 13.0, i / 6.0), side * lerpf(-11.0, 11.0, i / 6.0)))
		_hand(stroke, INK, 4.6, 1.2, 40 + int(side))


# The parts of a road that no name is written over.
func _clear_of_names(points: PackedVector2Array) -> Array[PackedVector2Array]:
	var stretches: Array[PackedVector2Array] = []
	var stretch := PackedVector2Array()
	for point: Vector2 in points:
		if not _under_name(point):
			stretch.append(point)
			continue
		if stretch.size() > 1:
			stretches.append(stretch)
		stretch = PackedVector2Array()
	if stretch.size() > 1:
		stretches.append(stretch)
	return stretches


func _under_name(point: Vector2) -> bool:
	return names.any(func(name_: Rect2) -> bool: return name_.has_point(point))


# A torn slip laid over the sheet, with a stroke to the place it tells of.
func _slip(rect: Rect2, about: Vector2) -> void:
	var from := rect.get_center()
	var way := PackedVector2Array()
	var rim := about.move_toward(from, 46.0)
	for i: int in 13:
		way.append(from.lerp(rim, i / 12.0) + Vector2(0.0, 10.0 * sin(PI * i / 12.0)))
	_hand(way, INK, 1.8, 1.6, 21)
	var torn := PackedVector2Array()
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for side: int in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		for i: int in 9:
			torn.append(a.lerp(b, i / 9.0) + Vector2(_wobble(i + side * 9, 31), _wobble(i + side * 9, 47)) * 2.6)
	var shadow := PackedVector2Array()
	for point: Vector2 in torn:
		shadow.append(point + Vector2(3.0, 4.0))
	_marks.draw_colored_polygon(shadow, Color(INK, 0.45))
	_marks.draw_colored_polygon(torn, SLIP)
	torn.append(torn[0])
	_marks.draw_polyline(torn, Color(INK, 0.55), 1.2, true)


func _hand(points: PackedVector2Array, color: Color, width: float, shake: float, seed_: int) -> void:
	var shaky := PackedVector2Array()
	for i: int in points.size():
		shaky.append(points[i] + Vector2(_wobble(i, seed_), _wobble(i, seed_ + 13)) * shake)
	_marks.draw_polyline(shaky, color, width, true)


# From -1 to 1, the same for the same stroke: the drawing must not crawl.
func _wobble(i: int, seed_: int) -> float:
	return fposmod(sin(i * 12.9898 + seed_ * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
