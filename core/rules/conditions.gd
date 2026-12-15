# Evaluates the condition tree of a consequence rule against the fact log
# (docs/arquitetura.md, section 4). The logic lives here, in core/, because a
# .tres holds data only.
class_name Conditions
extends RefCounted


static func holds(condition: ConditionDef, facts: FactLog) -> bool:
	if condition is FactCountDef:
		return _count_holds(condition as FactCountDef, facts)
	if condition is AllOfDef:
		var children := (condition as AllOfDef).conditions
		# An empty AllOf would hold always (vacuous truth); the catalog rejects
		# it, and it must not make a rule fire here either.
		if children.is_empty():
			return false
		for child: ConditionDef in children:
			if not holds(child, facts):
				return false
		return true
	if condition is AnyOfDef:
		for child: ConditionDef in (condition as AnyOfDef).conditions:
			if holds(child, facts):
				return true
		return false
	if condition is NotDef:
		var child := (condition as NotDef).condition
		# A Not over nothing would hold always; the catalog rejects it, and it
		# must not make a rule fire here either.
		return child != null and not holds(child, facts)
	push_error("cannot evaluate condition %s" % condition)
	return false


static func _count_holds(def: FactCountDef, facts: FactLog) -> bool:
	var found := facts.count(def.fact_type, def.filter)
	match def.comparison:
		FactCountDef.Comparison.AT_LEAST:
			return found >= def.count
		FactCountDef.Comparison.AT_MOST:
			return found <= def.count
		FactCountDef.Comparison.EXACTLY:
			return found == def.count
	return false
