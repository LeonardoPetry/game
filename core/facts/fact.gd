# One thing that happened in the run (docs/arquitetura.md, section 4). A fact
# never changes after it is recorded: its fields refuse assignment, and args is
# handed out as a deep copy, so neither the caller's dictionary nor a screen
# holding the fact can rewrite the history the rules trust.
class_name Fact
extends RefCounted

var type: StringName:
	get:
		return _type
	set(_value):
		push_error("facts are immutable: type cannot change")

var day: int:
	get:
		return _day
	set(_value):
		push_error("facts are immutable: day cannot change")

var args: Dictionary:
	get:
		return _args.duplicate(true)
	set(_value):
		push_error("facts are immutable: args cannot change")

var _type: StringName
var _day: int
var _args: Dictionary


func _init(fact_type: StringName, fact_day: int, fact_args: Dictionary) -> void:
	_type = fact_type
	_day = fact_day
	_args = fact_args.duplicate(true)


## Whether every key and value in filter is in the args. Ids are StringName in
## code and may come back from a save or a .tres as String, so values compare
## as text and the two forms of one id match.
func matches(filter: Dictionary) -> bool:
	for key: Variant in filter:
		if not _args.has(key) or str(_args[key]) != str(filter[key]):
			return false
	return true


func to_dict() -> Dictionary:
	return {"type": String(_type), "day": _day, "args": _args.duplicate(true)}


static func from_dict(data: Dictionary) -> Fact:
	return Fact.new(StringName(data["type"]), int(data["day"]), data["args"])
