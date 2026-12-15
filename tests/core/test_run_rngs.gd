# One generator per system, derived from the run seed (docs/arquitetura.md,
# section 6), so a new draw in one system never shifts the others.
extends GutTest

const SEED := 9007199254740993


func test_every_system_has_a_generator() -> void:
	var rngs := RunRngs.from_seed(SEED)
	for system: StringName in RunRngs.SYSTEMS:
		assert_not_null(rngs.get_rng(system), "no generator for %s" % system)


func test_the_same_seed_draws_the_same_sequence() -> void:
	var first := RunRngs.from_seed(SEED)
	var second := RunRngs.from_seed(SEED)
	for system: StringName in RunRngs.SYSTEMS:
		assert_eq(_draw(first, system), _draw(second, system), "%s differs" % system)


func test_another_seed_draws_another_sequence() -> void:
	var first := RunRngs.from_seed(SEED)
	var second := RunRngs.from_seed(SEED + 1)
	assert_ne(_draw(first, RunRngs.VISITORS), _draw(second, RunRngs.VISITORS))


func test_systems_do_not_share_a_sequence() -> void:
	var rngs := RunRngs.from_seed(SEED)
	assert_ne(_draw(rngs, RunRngs.VISITORS), _draw(rngs, RunRngs.DOOR))


func test_drawing_in_one_system_leaves_the_others_alone() -> void:
	var untouched := RunRngs.from_seed(SEED)
	var used := RunRngs.from_seed(SEED)
	_draw(used, RunRngs.WORLD)
	assert_eq(_draw(used, RunRngs.VISITORS), _draw(untouched, RunRngs.VISITORS))


func test_a_restored_generator_continues_the_same_sequence() -> void:
	var rngs := RunRngs.from_seed(SEED)
	_draw(rngs, RunRngs.VISITORS)
	var restored := RunRngs.from_dict(rngs.to_dict())
	assert_eq(_draw(restored, RunRngs.VISITORS), _draw(rngs, RunRngs.VISITORS))


func test_an_unknown_system_has_no_generator() -> void:
	assert_null(RunRngs.from_seed(SEED).get_rng(&"weather"))
	assert_push_error("weather")


func _draw(rngs: RunRngs, system: StringName) -> Array[int]:
	var values: Array[int] = []
	for i: int in 5:
		values.append(rngs.get_rng(system).randi())
	return values
