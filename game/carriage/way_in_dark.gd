# The moment of dark in which whoever goes in crosses the cabin (card #215,
# asked by Matheus on 26/12): the picture closes, and when it is back they are
# on the bench and the door is shut (open at the refuge, on the camp; and whoever
# finds the player in their place sits later, game/carriage/bench_riders.gd). It replaces the figure that walked to the
# middle of the door and dissolved there (card #115): a flat portrait coming at
# the eyes. The carriage starts it as the door opens, let in or forced.
# It is drawn inside the world's viewport, so the final shader closes it in the
# palette's own dither, and the interface over it, the line that says they went
# in, stays to be read.
# Decoration (docs/arquitetura.md, section 2): it touches no rule. Apart from the
# carriage's blackout (card #150), which only puts the cabin's lights out.
class_name WayInDark
extends CanvasLayer

## Nothing is in sight: what must not be seen changing changes now.
signal closed

## Seconds the dark takes to close, stays whole, and takes to lift.
const CLOSES := 0.25
const STAYS := 0.3
const LIFTS := 0.45

var _time := INF
var _rect := ColorRect.new()


func _ready() -> void:
	_rect.color = Color.BLACK
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_draw_dark()


func _process(delta: float) -> void:
	if _time == INF:
		return
	var before := _time
	_time += delta
	if before < CLOSES and _time >= CLOSES:
		# A slow frame must not jump over the whole dark, or the change shows.
		_time = CLOSES
		closed.emit()
	elif _time >= CLOSES + STAYS + LIFTS:
		_time = INF
	_draw_dark()


## Begins to close after this many seconds.
func fall(after := 0.0) -> void:
	_time = -after


## How dark the picture is, from 0 to 1.
func share() -> float:
	if _time == INF:
		return 0.0
	if _time < CLOSES:
		return maxf(_time / CLOSES, 0.0)
	return clampf(1.0 - (_time - CLOSES - STAYS) / LIFTS, 0.0, 1.0)


func _draw_dark() -> void:
	_rect.color.a = share()
	visible = share() > 0.0
