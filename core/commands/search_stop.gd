# The player searches the stop the carriage is at with one action: the
# periscope, the raised lantern or the next lightning. The core records what
# that shows.
# Left out on purpose: its price, which the oil (#57) and the pressure of the
# region bring.
class_name SearchStop
extends Command

var action_id: StringName


func _init(action: StringName) -> void:
	action_id = action
