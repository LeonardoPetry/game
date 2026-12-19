# The sight in the middle of the view while the player walks the cabin (card #88;
# docs/brainstorm.md, "Andar pela cabine e os postos"): a dot, which opens into
# a small cross over something that can be used now. It is drawn on the
# interface, in the 480×270 grid (docs/arquitetura.md, section 9), so it keeps
# its pixels whatever the world shows.
# Since card #103 (docs/hud.md, section 3) the lit cross says what using it
# does, just under it: the key of interact and the verb, "[E] Atender a porta".
# The posts (game/carriage/posts.gd) know what is aimed at, and give the verb.
# While nothing in the cabin has a use, the map's hint takes the sight's place
# (game/ui/map_hint.gd), and the sight steps aside.
class_name Crosshair
extends Control

const BONE := Color(0.86, 0.8, 0.68, 0.85)
## Pixels from the middle of the sight down to the top of the hint.
const HINT_BELOW := 8.0

## Something usable is in the sight.
var lit := false:
	set(value):
		if value != lit:
			lit = value
			queue_redraw()
			_show_hint()
## The translation key of what using it does; "" says nothing.
var verb_key := "":
	set(value):
		if value != verb_key:
			verb_key = value
			_hint.verb_key = value
			_show_hint()
## Another hint stands where the sight is: nothing of it is drawn.
var replaced := false:
	set(value):
		if value != replaced:
			replaced = value
			queue_redraw()
			_show_hint()

var _hint := KeyPrompt.make(&"interact", "")


func _init() -> void:
	_hint.name = "Use"
	_hint.visible = false
	add_child(_hint)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place_hint)
	resized.connect(queue_redraw)
	_hint.minimum_size_changed.connect(_place_hint)
	_place_hint()


## The hint of what using the sight does: the key and the verb.
func hint() -> KeyPrompt:
	return _hint


func _draw() -> void:
	if replaced:
		return
	var middle := (size * 0.5).floor()
	draw_rect(Rect2(middle, Vector2.ONE), BONE)
	if lit:
		for arm: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_rect(Rect2(middle + arm * 3.0, Vector2.ONE), BONE)
			draw_rect(Rect2(middle + arm * 4.0, Vector2.ONE), BONE)


func _show_hint() -> void:
	_hint.visible = lit and verb_key != "" and not replaced


func _place_hint() -> void:
	var middle := (size * 0.5).floor()
	_hint.size = _hint.get_combined_minimum_size()
	_hint.position = Vector2(middle.x - floorf(_hint.size.x * 0.5), middle.y + HINT_BELOW)
