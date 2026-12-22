# The player's nerves in the trial stretch (card #187).
extends GutTest


func _nerves() -> Nerves:
	var nerves := Nerves.new()
	nerves.trembles = true
	add_child_autofree(nerves)
	return nerves


func test_fear_grows_as_he_nears_and_in_the_dark_and_never_leaves_its_range() -> void:
	assert_gt(Nerves.wanted(0.8, false, false, 0.0, false), Nerves.wanted(0.2, false, false, 0.0, false))
	assert_gt(Nerves.wanted(0.5, false, true, 0.0, false), Nerves.wanted(0.5, false, false, 0.0, false))
	assert_lt(Nerves.wanted(0.5, true, false, 0.0, false), Nerves.wanted(0.5, false, false, 0.0, false))
	assert_eq(Nerves.wanted(1.0, false, true, 1.0, false), 1.0)


func test_first_the_breath_then_the_heart_then_the_tremble() -> void:
	assert_lt(Nerves.BREATH_FROM, Nerves.HEART_FROM)
	assert_lt(Nerves.HEART_FROM, Nerves.TREMBLE_FROM)
	assert_eq(_nerves().tremble(Nerves.TREMBLE_FROM), Vector3.ZERO)


func test_the_tremble_stays_small() -> void:
	var nerves := _nerves()
	var widest := 0.0
	for i: int in 600:
		nerves.follow(1.0, false, 1.0 / 60.0)
		widest = maxf(widest, nerves.tremble(1.0).length())
	assert_between(rad_to_deg(widest), 0.3, 1.6)


func test_it_calms_slower_than_it_frightens() -> void:
	var nerves := _nerves()
	nerves.follow(1.0, false, 1.0)
	var up := nerves.level
	nerves.follow(0.0, false, 1.0)
	assert_lt(up - nerves.level, up)


func test_the_breath_is_held_in_with_someone_at_the_door() -> void:
	var alone := _nerves()
	var watched := _nerves()
	for i: int in 300:
		alone.follow(0.5, false, 0.1)
		watched.follow(0.5, true, 0.1)
	var low := func(nerves: Nerves) -> float: return (nerves.get("_low") as AudioStreamPlayer).volume_db
	assert_almost_eq(low.call(watched) - low.call(alone), Nerves.AT_DOOR_DB, 0.1)


func test_turned_off_nothing_shakes_nor_sounds() -> void:
	var nerves := _nerves()
	var eyes := Camera3D.new()
	add_child_autofree(eyes)
	eyes.make_current()
	for i: int in 200:
		nerves.follow(1.0, false, 0.1)
	nerves.shake(eyes)
	assert_ne(eyes.global_basis, Basis.IDENTITY)
	eyes.global_basis = Basis.IDENTITY
	nerves.on = false
	for i: int in 200:
		nerves.follow(1.0, false, 0.1)
	nerves.shake(eyes)
	assert_eq(eyes.global_basis, Basis.IDENTITY)
	assert_false((nerves.get("_high") as AudioStreamPlayer).playing)
