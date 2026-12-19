# The periscope's eyepiece around the view (card #55): a thick dark ring, wide
# enough to reach the corners, and the whole circle dark while the periscope is
# blind (the lantern out at a stop, card #57). The stop's periscope and the one
# that looks down at the visitor from the roof (card #88) each have one.
# The periscope is a post, so the eyepiece says how to get up from it, in the
# lower right corner as at every post (card #103, docs/hud.md, section 3).
class_name Eyepiece
extends Control

const DARK := Color(0.02, 0.018, 0.016)
## Pixels from the corner to the hint of how to get up.
const MARGIN := 13.0

## Nothing shows through the opening.
var blind := false:
	set(value):
		if value != blind:
			blind = value
			queue_redraw()

var _leave := KeyPrompt.make(&"leave_post", "ui.prompt.stand_up")


func _init() -> void:
	_leave.name = "Leave"
	add_child(_leave)


func _ready() -> void:
	resized.connect(queue_redraw)
	resized.connect(_place_leave)
	_leave.minimum_size_changed.connect(_place_leave)
	_place_leave()


## The hint of how to get up from the periscope.
func leave_hint() -> KeyPrompt:
	return _leave


func _draw() -> void:
	var middle := size * 0.5
	# The stop's view sets the lens by the same opening (StopView.lens_limits).
	var radius := size.y * StopView.EYEPIECE_RADIUS
	var width := middle.length() - radius + 2.0
	draw_arc(middle, radius + width * 0.5, 0.0, TAU, 64, DARK, width)
	if blind:
		draw_circle(middle, radius + 1.0, DARK)


func _place_leave() -> void:
	_leave.size = _leave.get_combined_minimum_size()
	_leave.position = (size - _leave.size - Vector2.ONE * MARGIN).floor()
