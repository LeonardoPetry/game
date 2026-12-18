# The sight in the middle of the view while the player walks the cabin (card #88;
# docs/brainstorm.md, "Andar pela cabine e os postos"): a dot, which opens into
# a small cross over something that can be used now. It is drawn on the
# interface, in the 480×270 grid (docs/arquitetura.md, section 9), so it keeps
# its pixels whatever the world shows.
# Left out on purpose: a name of what is aimed at; the cross says enough for the
# prototype, and a label would need translation keys for every object.
class_name Crosshair
extends Control

const BONE := Color(0.86, 0.8, 0.68, 0.85)

## Something usable is in the sight.
var lit := false:
	set(value):
		if value != lit:
			lit = value
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var middle := (size * 0.5).floor()
	draw_rect(Rect2(middle, Vector2.ONE), BONE)
	if lit:
		for arm: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_rect(Rect2(middle + arm * 3.0, Vector2.ONE), BONE)
			draw_rect(Rect2(middle + arm * 4.0, Vector2.ONE), BONE)
