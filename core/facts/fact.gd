# One thing that happened in the run (docs/arquitetura.md, section 4). Facts are
# never edited after they are recorded: the args are copied and frozen, so the
# caller's dictionary cannot rewrite history.
class_name Fact
extends RefCounted

var type: StringName
var day: int
var args: Dictionary


func _init(fact_type: StringName, fact_day: int, fact_args: Dictionary) -> void:
	type = fact_type
	day = fact_day
	args = fact_args.duplicate(true)
	args.make_read_only()


func to_dict() -> Dictionary:
	return {"type": String(type), "day": day, "args": args.duplicate(true)}


static func from_dict(data: Dictionary) -> Fact:
	return Fact.new(StringName(data["type"]), int(data["day"]), data["args"])
