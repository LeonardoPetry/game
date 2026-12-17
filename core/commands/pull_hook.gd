# The player throws the hook through the hatch at a find and pulls (card #56).
# The screen measures how well they aimed, from 0 to 1; whether it catches and
# whether something holds the rope is for the core to decide
# (docs/arquitetura.md, section 2).
# Left out on purpose: the grafts that reach further, which the prototype does
# not have (docs/prototipo.md).
class_name PullHook
extends Command

var find_id: StringName
var quality: float


func _init(find: StringName, aim_quality: float) -> void:
	find_id = find
	quality = aim_quality
