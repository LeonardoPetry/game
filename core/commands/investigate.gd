# The player investigates a visitor outside with one action (ask, the door
# gap, the lantern...), paying its price in the visitor's patience. The core
# reveals the tells that action reaches and records them as facts. With a
# visitor who talks, asking and waiting go through the conversation instead
# (Choose, card #89).
# Left out on purpose: checking the visitor against RunRules.visitor_at_door,
# like the three answers of #34. Who knocks first is a placeholder until the
# Feira (#49) decides how the queue at the door works.
class_name Investigate
extends VisitorCommand

var action_id: StringName


func _init(id: StringName, action: StringName) -> void:
	super(id)
	action_id = action
