# The periscope's eyepiece around the view (card #55): a thick dark ring, wide
# enough to reach the corners, and the whole circle dark while the periscope is
# blind (the lantern out at a stop, card #57). The stop's periscope and the one
# that looks down at the visitor from the roof (card #88) each have one.
# The periscope is a post, so the eyepiece says how to get up from it, in the
# lower right corner as at every post (card #103, docs/hud.md, section 3), and
# how to look, just above (card #109): low in the middle the view would be under
# it.
class_name Eyepiece
extends Control

const DARK := Color(0.02, 0.018, 0.016)
## Pixels from the corner to the hint of how to get up.
const MARGIN := 13.0
## Pixels between the two hints.
const GAP := 3.0

## Nothing shows through the opening.
var blind := false:
	set(value):
		if value != blind:
			blind = value
			queue_redraw()

var _leave := KeyPrompt.make(&"leave_post", "ui.prompt.stand_up")
var _look := KeyPrompt.make(&"look", "ui.prompt.look")


func _init() -> void:
	_leave.name = "Leave"
	add_child(_leave)
	_look.name = "Look"
	add_child(_look)


func _ready() -> void:
	resized.connect(queue_redraw)
	resized.connect(_place_hints)
	_leave.minimum_size_changed.connect(_place_hints)
	_look.minimum_size_changed.connect(_place_hints)
	_place_hints()


func _draw() -> void:
	var middle := size * 0.5
	# The stop's view sets the lens by the same opening (StopView.lens_limits).
	var radius := size.y * StopView.EYEPIECE_RADIUS
	var width := middle.length() - radius + 2.0
	draw_arc(middle, radius + width * 0.5, 0.0, TAU, 64, DARK, width)
	if blind:
		draw_circle(middle, radius + 1.0, DARK)


func _place_hints() -> void:
	var foot := size - Vector2.ONE * MARGIN
	for hint: KeyPrompt in [_leave, _look]:
		hint.size = hint.get_combined_minimum_size()
		hint.position = (foot - hint.size).floor()
		foot.y = hint.position.y - GAP
