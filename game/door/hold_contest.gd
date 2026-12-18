# The contest of holding the door against a visitor who forces it (card #94,
# decided by Leonardo on 18/12): the player presses rapidly while the visitor
# pushes. This node only counts presses and time; the door screen feeds it the
# presses it sees, and the core decides who won (RunRules.presses_to_hold).
# It is skill measured on the screen, like the hook's aim (docs/arquitetura.md,
# section 2).
# It pauses with the game, since pausable is its process mode, whatever the
# interface around it is set to. Opening the map does not stop it.
# Left out on purpose: a meter of presses against what is needed, which would
# show the price the door never shows (decided by Matheus on 15/12).
extends Node

## The contest ended, by time or because the player left the door.
signal finished(presses: int)

var presses := 0
var _left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_process(false)


func running() -> bool:
	return _left > 0.0


func start(seconds: float) -> void:
	presses = 0
	_left = seconds
	set_process(true)


func press() -> void:
	if running():
		presses += 1


## Ends the contest now, with the presses made so far.
func stop() -> void:
	if running():
		_end()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_end()


func _end() -> void:
	_left = 0.0
	set_process(false)
	finished.emit(presses)
