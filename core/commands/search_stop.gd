# The player searches the stop the carriage is at with one action: the
# periscope, the raised lantern or the next lightning. The core records what
# that shows. A search may burn the lantern's oil (InvestigationDef.oil_cost,
# #57).
# Left out on purpose: the pressure of the region on it, which the Feira (#49)
# brings.
class_name SearchStop
extends Command

var action_id: StringName


func _init(action: StringName) -> void:
	action_id = action
