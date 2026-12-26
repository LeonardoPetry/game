# The player throws the hook through the hatch at a find and pulls (card #56).
# The screen measures how well they aimed, from 0 to 1; whether it catches and
# whether something holds the rope is for the core to decide
# (docs/arquitetura.md, section 2).
# RunRules checks reach too, including the arm’s extra supplies (#164).
class_name PullHook
extends Command

var find_id: StringName
var quality: float


func _init(find: StringName, aim_quality: float) -> void:
	find_id = find
	quality = aim_quality
