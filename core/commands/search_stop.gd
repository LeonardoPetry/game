# The player searches the stop the carriage is at with one action: the
# periscope, the raised lantern or the next lightning. The core records what
# that shows. A search may burn the lantern's oil (InvestigationDef.oil_cost,
# #57).
# During the Feira's siege (#49) the crowd hides the stop, and nothing there is
# searched (RunRules.can_search_stop).
class_name SearchStop
extends Command

var action_id: StringName


func _init(action: StringName) -> void:
	action_id = action
