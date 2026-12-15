# The player investigates the visitor knocking with one action (ask, the gap,
# the lantern...), paying its price in the visitor's patience.
class_name Investigate
extends VisitorCommand

var action_id: StringName


func _init(id: StringName, action: StringName) -> void:
	super(id)
	action_id = action
