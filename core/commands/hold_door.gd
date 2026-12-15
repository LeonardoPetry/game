# The player holds the door shut against the visitor knocking.
class_name HoldDoor
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
