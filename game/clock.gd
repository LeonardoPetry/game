# The game clock of the screen (card #87; docs/arquitetura.md, section 2): it
# adds up the time of the frames and hands the core whole PassTime steps,
# keeping the rest for the next frame, so the time sent never depends on the
# frame rate. It sits under Main and pauses with the tree, which is how the
# pause stops the time (what else does is below); the map, a key and not a post, leaves it running
# (docs/brainstorm.md, "Andar pela cabine e os postos").
# A long frame (a hitch, a window dragged) counts whole, but for one thing: it never
# spends the patience of the Apresentador (card #160), which the player answers by
# what they see. The frame he arrives in ends there, and one while he waits counts
# for LONGEST_WAIT at most.
# Left out on purpose: a cap on any other long frame. Game
# time is what the frames lasted, and only the pause (game/ui/pause.gd) stops it, or the end of the run
# (game/refuge/morning.gd), or the scene of the one taken (game/ui/point_out.gd).
class_name GameClock
extends Node

## In seconds.
const LONGEST_WAIT := 0.25

# In steps, not seconds: 0.25 s is 2.5 steps exactly, while 0.25 - 0.2 in
# seconds is 0.04999..., which would lose a step at the next tenth.
var _unsent := 0.0

## The scene of the one taken is on (card #160): the player can do nothing, so
## nothing may happen to them, and a run goes on the same with it skipped.
var held := false


func _process(delta: float) -> void:
	advance(delta)


func advance(seconds: float) -> void:
	if Game.rules == null or held or not Game.rules.state.incoming.is_empty():
		return
	var waited := Game.rules.ringmaster_waits()
	_unsent += (minf(seconds, LONGEST_WAIT) if waited else seconds) * PassTime.STEPS_PER_SECOND
	var steps := floori(_unsent)
	_unsent -= steps
	# One by one, which to the core is the same as all at once.
	for step: int in steps:
		Game.submit(PassTime.new(1))
		if not waited and Game.rules.ringmaster_waits():
			_unsent = 0.0
			return
