# Base of the commands that answer the visitor at the door: each one names the
# visitor it answers, the one the screen showed.
class_name VisitorCommand
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
