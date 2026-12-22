# The game clock of the screen (card #87; docs/arquitetura.md, section 2): it
# adds up the time of the frames and hands the core whole PassTime steps,
# keeping the rest for the next frame, so the time sent never depends on the
# frame rate. It sits under Main and pauses with the tree, which is how only
# the pause stops the time; the map, a key and not a post, leaves it running
# (docs/brainstorm.md, "Andar pela cabine e os postos").
# Left out on purpose: a cap on a long frame (a hitch, a window dragged). Game
# time is what the frames lasted, and only the pause (game/ui/pause.gd) stops it, or the end of the run
# (game/refuge/morning.gd).
class_name GameClock
extends Node

# In steps, not seconds: 0.25 s is 2.5 steps exactly, while 0.25 - 0.2 in
# seconds is 0.04999..., which would lose a step at the next tenth.
var _unsent := 0.0


func _process(delta: float) -> void:
	advance(delta)


func advance(seconds: float) -> void:
	if Game.rules == null:
		return
	_unsent += seconds * PassTime.STEPS_PER_SECOND
	var steps := floori(_unsent)
	if steps > 0:
		_unsent -= steps
		Game.submit(PassTime.new(steps))
