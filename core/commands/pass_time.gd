# Game time passing (card #87; docs/arquitetura.md, section 2). The core never
# reads the system clock: the screen adds up the time of its frames and hands it
# over in whole steps, keeping the rest for the next frame. With whole steps, a
# question asked in the instant of a lightning falls on the same side of it at
# any frame rate, and the tests and the simulator replay a run from commands
# alone. Only the pause sends no time.
class_name PassTime
extends Command

## A step is a tenth of a second of game time.
const STEPS_PER_SECOND := 10

var steps: int


func _init(count: int) -> void:
	steps = count
