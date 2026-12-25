# The Apresentador reached the carriage, and the player points out who he takes
# (card #160; docs/run.md, section 4): someone riding inside or on the step. The
# rules check that he waits and that this one is within his reach.
# Left out on purpose: pointing at nobody, which is letting his time run out.
class_name PointOut
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
