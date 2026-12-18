# The periscope's eyepiece around the view (card #55): a thick dark ring, wide
# enough to reach the corners, and the whole circle dark while the periscope is
# blind (the lantern out at a stop, card #57). The stop's periscope and the one
# that looks down at the visitor from the roof (card #88) each have one.
class_name Eyepiece
extends Control

const DARK := Color(0.02, 0.018, 0.016)

## Nothing shows through the opening.
var blind := false:
	set(value):
		if value != blind:
			blind = value
			queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var middle := size * 0.5
	# The stop's view sets the lens by the same opening (StopView.lens_limits).
	var radius := size.y * StopView.EYEPIECE_RADIUS
	var width := middle.length() - radius + 2.0
	draw_arc(middle, radius + width * 0.5, 0.0, TAU, 64, DARK, width)
	if blind:
		draw_circle(middle, radius + 1.0, DARK)
