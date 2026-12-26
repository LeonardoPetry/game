# The player asks one who rides inside to keep watch on the road behind (card
# #162; docs/run.md, section 4), in place of whoever did. The rules check that the
# road is clear and that this one has the words for it.
class_name AskLookout
extends Command

var visitor_id: StringName


func _init(id: StringName) -> void:
	visitor_id = id
