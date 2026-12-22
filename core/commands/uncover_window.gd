# The player rolls the cloth back up over the right window (card #98) or the
# left one (card #127).
class_name UncoverWindow
extends Command

var left: bool


func _init(over_the_left := false) -> void:
	left = over_the_left
