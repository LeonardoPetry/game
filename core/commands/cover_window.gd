# The player lets the cloth down over a window. Over the right one (card #98)
# nobody outside sees them, and they see nothing of the stop through it; over
# the left one (card #127) it changes nothing for the rules.
class_name CoverWindow
extends Command

var left: bool


func _init(over_the_left := false) -> void:
	left = over_the_left
