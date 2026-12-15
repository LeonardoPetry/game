# The player lets the visitor knock without answering.
class_name IgnoreVisitor
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
