# What this run drew and lived for one visitor (docs/arquitetura.md, section 3).
# The VisitorDef in content/ holds what never changes; this holds the nature
# drawn for the run and where the visitor is now, by id only.
class_name VisitorInstance
extends RefCounted

const HUMAN := &"human"
const IMPOSTOR := &"impostor"

const OUTSIDE := &"outside"
const INSIDE := &"inside"

var visitor_id: StringName
var nature: StringName
var place: StringName


func _init(id: StringName, drawn_nature: StringName, current_place: StringName) -> void:
	visitor_id = id
	nature = drawn_nature
	place = current_place


func to_dict() -> Dictionary:
	return {"visitor_id": String(visitor_id), "nature": String(nature), "place": String(place)}


static func from_dict(data: Dictionary) -> VisitorInstance:
	return VisitorInstance.new(
		StringName(data["visitor_id"]), StringName(data["nature"]), StringName(data["place"])
	)
