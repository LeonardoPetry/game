# The condition tree of the consequence rules (docs/arquitetura.md, section 4),
# evaluated against the fact log.
extends GutTest

var _log: FactLog


func before_each() -> void:
	_log = FactLog.new()
	_log.record(FactTypes.DOOR_OPENED, 1, {"visitor": &"visitor.a"})
	_log.record(FactTypes.DOOR_OPENED, 2, {"visitor": &"visitor.b"})


func test_fact_count_compares_at_least_at_most_and_exactly() -> void:
	assert_true(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 2), _log))
	assert_false(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 3), _log))
	assert_true(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_MOST, 2), _log))
	assert_false(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_MOST, 1), _log))
	assert_true(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.EXACTLY, 2), _log))
	assert_false(Conditions.holds(_count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.EXACTLY, 1), _log))


func test_fact_count_applies_the_filter() -> void:
	var only_a := _count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.EXACTLY, 1, {"visitor": &"visitor.a"})
	assert_true(Conditions.holds(only_a, _log))
	var only_c := _count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 1, {"visitor": &"visitor.c"})
	assert_false(Conditions.holds(only_c, _log))


func test_all_of_needs_every_child() -> void:
	var all := AllOfDef.new()
	all.conditions = [_true(), _true()]
	assert_true(Conditions.holds(all, _log))
	all.conditions = [_true(), _false()]
	assert_false(Conditions.holds(all, _log))


func test_any_of_needs_one_child() -> void:
	var any := AnyOfDef.new()
	any.conditions = [_false(), _true()]
	assert_true(Conditions.holds(any, _log))
	any.conditions = [_false(), _false()]
	assert_false(Conditions.holds(any, _log))


func test_not_inverts_its_child() -> void:
	var negated := NotDef.new()
	negated.condition = _true()
	assert_false(Conditions.holds(negated, _log))
	negated.condition = _false()
	assert_true(Conditions.holds(negated, _log))


# REGRESSÃO — review of #34, finding 6: an empty AllOf held (vacuous truth), so a
# rule whose children were deleted fired at every checkpoint.
func test_an_empty_all_of_or_any_of_never_holds() -> void:
	assert_false(Conditions.holds(AllOfDef.new(), _log))
	assert_false(Conditions.holds(AnyOfDef.new(), _log))


# The catalog rejects a rule without a condition, so a null here is a bug in the
# caller; it must never make a rule fire.
func test_a_missing_condition_never_holds() -> void:
	assert_false(Conditions.holds(null, _log))
	assert_push_error("condition")


func _count(
	type: StringName, comparison: FactCountDef.Comparison, count: int, filter: Dictionary = {}
) -> FactCountDef:
	var def := FactCountDef.new()
	def.fact_type = type
	def.comparison = comparison
	def.count = count
	def.filter = filter
	return def


func _true() -> ConditionDef:
	return _count(FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 1)


func _false() -> ConditionDef:
	return _count(FactTypes.DOOR_HELD, FactCountDef.Comparison.AT_LEAST, 1)
