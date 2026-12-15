# The player opens the door to the visitor knocking.
class_name OpenDoor
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
