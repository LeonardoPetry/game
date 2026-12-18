# The minimal simulator (card #52; docs/brainstorm.md, "Equilíbrio para não
# punir demais"): many drawn runs, played through the same RunRules as the
# game, checking that every impostor shows at least N tells while it is still
# at the door and that no human shows more than M quirks.
extends GutTest

const VISITOR := &"visitor.a"
const ASK := ContentFixture.ASK
const LANTERN := ContentFixture.LANTERN
const NO_BREATH := ContentFixture.NO_BREATH
const EYE_SHINE := ContentFixture.EYE_SHINE
const CLI := preload("res://simulation/run_door_simulation.gd")


# Asking (1) and the lantern (2) show both tells for 3 patience: with 3 the
# lantern is the action that ends it, and the impostor forces the door as the
# second tell shows. Seen too late to decide, so it does not count.
func test_an_impostor_whose_nth_tell_comes_with_the_last_of_its_patience_is_reported() -> void:
	var report := DoorSimulator.run_batch(_door(1.0, 3), 1, 20)
	assert_false(report.passed())
	assert_eq(report.violations.size(), 20)
	assert_string_contains("\n".join(report.violations), "seed 1:")
	assert_string_contains("\n".join(report.violations), String(VISITOR))
	assert_eq(report.fewest_impostor_tells, 1)


func test_an_impostor_that_shows_n_tells_with_patience_left_passes() -> void:
	var report := DoorSimulator.run_batch(_door(1.0, 4), 1, 20)
	assert_true(report.passed(), "\n".join(report.violations))
	assert_eq(report.runs, 20)
	assert_eq(report.impostors, 20)
	assert_eq(report.humans, 0)
	assert_eq(report.fewest_impostor_tells, 2)


# Card #90: the tells of the weather never count for N. Asking (2 patience)
# shows no_breath only as the impostor forces the door, too late; the gap (1)
# shows the rain that does not wet, every day of rain, with patience left. That
# is luck, not something every run gives, so the impostor is reported.
func test_an_impostor_that_reaches_n_only_by_the_weather_is_reported() -> void:
	var ask := ContentFixture.investigation(ASK, 2)
	var gap := ContentFixture.investigation(&"investigation.door_gap")
	var no_breath := ContentFixture.tell(NO_BREATH, [ask])
	var rain := ContentFixture.tell(&"tell.rain_does_not_wet", [gap])
	rain.needs_rain = true
	var visitor := ContentFixture.visitor(VISITOR, 1.0)
	visitor.patience = 2
	var balance := ContentFixture.balance([no_breath, rain], 1)
	balance.dry_chance = 0.0
	balance.rain_chance = 1.0
	var content := ContentFixture.db([ask, gap, no_breath, rain, balance, visitor])
	assert_eq(content.errors, PackedStringArray())
	var report := DoorSimulator.run_batch(content, 1, 10)
	assert_eq(report.violations.size(), 10, "the rain counted for N")
	assert_eq(report.fewest_impostor_tells, 0)


# Card #91: the simulator waits the door's 6 s before each action, and the time
# wears this visitor a point every 5 s. Asking and the lantern take 3 of its 4
# points, and the 12 s at the door 2.4 more: the lantern comes as it forces the
# door, too late.
func test_door_time_that_takes_what_n_needs_is_reported() -> void:
	var content := _door(1.0, 4)
	content.visitor(VISITOR).seconds_per_patience = 5.0
	var report := DoorSimulator.run_batch(content, 1, 10)
	assert_eq(report.violations.size(), 10, "the time at the door was not played")
	assert_eq(report.fewest_impostor_tells, 1)


# The worst case of #91: the player away from the door until the floor (1 step
# short of the reserve), then the 6 s before each action and 6 s to answer. At a
# point a minute, the two actions and their 18 s leave exactly that step.
func test_an_impostor_waited_down_to_the_floor_still_shows_n() -> void:
	var content := _door(1.0, 4)
	content.visitor(VISITOR).seconds_per_patience = 60.0
	var report := DoorSimulator.run_batch(content, 1, 10)
	assert_true(report.passed(), "\n".join(report.violations))
	assert_eq(report.fewest_impostor_tells, 2)


# The catalog check refuses more quirks than M; the simulator measures what
# play shows, which later cards (sanity, #64) change without touching quirks.
# A quirk seen by the action that ends the patience still counts: it was seen.
func test_a_human_who_shows_more_quirks_than_m_is_reported() -> void:
	var report := DoorSimulator.run_batch(_door(0.0, 3, 1, [NO_BREATH, EYE_SHINE]), 1, 5)
	assert_false(report.passed())
	assert_eq(report.humans, 5)
	assert_eq(report.most_human_tells, 2)
	assert_string_contains("\n".join(report.violations), String(VISITOR))


# REGRESSÃO — achado 1 da revisão do #52: medido num encontro só, este humano
# passava com uma mania a mais que M.
# With 1 patience, any action sends the human away, so one encounter shows one
# quirk. Whoever is left out knocks again the next day, and the other action
# then shows the second.
func test_a_human_shows_its_quirks_across_encounters() -> void:
	var report := DoorSimulator.run_batch(_door(0.0, 1, 1, [NO_BREATH, EYE_SHINE]), 1, 1)
	assert_eq(report.most_human_tells, 2)
	assert_false(report.passed())


# REGRESSÃO — achado 2 da revisão do #52: o lote grande saía com 0 sem ter
# conferido N ou M.
func test_a_batch_that_drew_no_impostor_or_no_human_did_not_check_both_rules() -> void:
	assert_false(DoorSimulator.run_batch(_door(1.0, 4), 1, 5).drew_both())
	assert_false(DoorSimulator.run_batch(_door(0.0, 4), 1, 5).drew_both())
	assert_true(DoorSimulator.run_batch(_door(0.5, 4), 1, 40).drew_both())


func test_a_human_within_m_passes() -> void:
	var report := DoorSimulator.run_batch(_door(0.0, 3, 2, [NO_BREATH, EYE_SHINE]), 1, 5)
	assert_true(report.passed(), "\n".join(report.violations))
	assert_eq(report.most_human_tells, 2)


# Run by run, on the real catalog, whose impostors draw from 2 to 8 tells, so
# the tells generator is in play too: a violation line promises its seed
# replays it, and a batch total can match while single runs differ.
func test_the_same_seed_gives_the_same_run() -> void:
	var content := ContentDB.load_dir()
	var natures := {}
	for run_seed: int in range(7, 27):
		var first := DoorSimulator.run_batch(content, run_seed, 1)
		var second := DoorSimulator.run_batch(content, run_seed, 1)
		assert_eq(first.summary(), second.summary(), "seed %d" % run_seed)
		natures[first.impostors] = true
	# Impostors per run: 0 to the number of visitors in the catalog.
	assert_gt(natures.size(), 1, "20 runs came out all the same nature")


# The short batch of docs/arquitetura.md, section 14, on the real catalog: the
# gate fails when a change in content/ or core/ breaks N or M at the door.
func test_the_real_catalog_passes_the_short_batch() -> void:
	var content := ContentDB.load_dir()
	assert_eq(content.errors, PackedStringArray(), "content/ has errors")
	var report := DoorSimulator.run_batch(content, 1, DoorSimulator.SHORT_BATCH)
	assert_true(report.passed(), "\n".join(report.violations))
	assert_gt(report.impostors, 0, "the batch drew no impostor")
	assert_gt(report.humans, 0, "the batch drew no human")


func test_the_command_line_reads_runs_and_seed() -> void:
	assert_eq(CLI.parse_args(PackedStringArray(["--runs=500", "--seed=9"])), {"runs": 500, "seed": 9})


func test_the_command_line_defaults_to_the_long_batch() -> void:
	assert_eq(CLI.parse_args(PackedStringArray()), {"runs": DoorSimulator.LONG_BATCH, "seed": 1})


func test_the_command_line_refuses_what_it_does_not_know() -> void:
	assert_eq(CLI.parse_args(PackedStringArray(["--runs=lots"])), {})
	assert_eq(CLI.parse_args(PackedStringArray(["--runs=0"])), {})
	assert_eq(CLI.parse_args(PackedStringArray(["--days=3"])), {})
	assert_eq(CLI.parse_args(PackedStringArray(["--runs"])), {})
	assert_eq(CLI.parse_args(PackedStringArray(["runs=5"])), {})


# REGRESSÃO — achado 3 da revisão do #52: the last seed of the batch would
# wrap past the largest int, and the batch would play no run and pass.
func test_the_command_line_refuses_a_batch_past_the_largest_seed() -> void:
	assert_eq(CLI.parse_args(PackedStringArray(["--seed=9223372036854775798", "--runs=10"])), {})
	var last := CLI.parse_args(PackedStringArray(["--seed=9223372036854775797", "--runs=10"]))
	assert_eq(last, {"runs": 10, "seed": 9223372036854775797})


# One visitor; asking reveals no_breath and the lantern eye_shine, and every
# impostor shows both (N = 2 of a creature with 2 tells).
func _door(impostor_chance: float, patience: int, max_false: int = 1, quirks: Array[StringName] = []) -> ContentDB:
	var ask := ContentFixture.investigation(ASK)
	var lantern := ContentFixture.investigation(LANTERN, 2)
	var no_breath := ContentFixture.tell(NO_BREATH, [ask])
	var eye_shine := ContentFixture.tell(EYE_SHINE, [lantern])
	var visitor := ContentFixture.visitor(VISITOR, impostor_chance)
	visitor.patience = patience
	var by_id := {NO_BREATH: no_breath, EYE_SHINE: eye_shine}
	for quirk: StringName in quirks:
		visitor.quirks.append(by_id[quirk])
	var balance := ContentFixture.balance([no_breath, eye_shine], 2, max_false)
	return ContentFixture.db([ask, lantern, no_breath, eye_shine, balance, visitor])
