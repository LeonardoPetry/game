# The run's record of facts (docs/arquitetura.md, section 4). It only grows:
# there is no way to remove a fact, and a Fact cannot be changed, which is what
# lets consequence rules trust it as the history of the run.
class_name FactLog
extends RefCounted

var _facts: Array[Fact] = []


## Returns the recorded fact, or null when the type is not in FactTypes: a type
## outside the vocabulary is a bug, and no rule could ever count it.
func record(type: StringName, day: int, args: Dictionary = {}) -> Fact:
	if not FactTypes.is_known(type):
		push_error("fact type %s is not in FactTypes" % type)
		return null
	var fact := Fact.new(type, day, args)
	_facts.append(fact)
	return fact


## Facts of this type whose args contain every key and value in filter.
func count(type: StringName, filter: Dictionary = {}) -> int:
	var total := 0
	for fact: Fact in _facts:
		if fact.type == type and fact.matches(filter):
			total += 1
	return total


## The newest fact, or null in an empty log.
func last() -> Fact:
	return null if _facts.is_empty() else _facts[-1]


func size() -> int:
	return _facts.size()


func entries() -> Array[Fact]:
	return _facts.duplicate()


func to_array() -> Array:
	var data: Array = []
	for fact: Fact in _facts:
		data.append(fact.to_dict())
	return data


static func from_array(data: Array) -> FactLog:
	var log := FactLog.new()
	for entry: Dictionary in data:
		log._facts.append(Fact.from_dict(entry))
	return log

