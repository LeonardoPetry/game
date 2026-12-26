# The catalog after the weather of card #90 (docs/brainstorm.md, "O relâmpago
# vira clima"): the lightning is no longer an action, the door has "wait" in its
# place for the lamplighter's sore point and the bride's opening, the two tells
# of the weather never count for N, and the finds of the lightning come with its
# flash. The checks keep a catalog that breaks this from reaching a run.
extends GutTest

const WAIT := &"investigation.wait"
const LIGHTNING := &"investigation.lightning"
const NO_SHADOW := &"tell.no_shadow_in_lightning"
const RAIN_DOES_NOT_WET := &"tell.rain_does_not_wet"
const LAMPLIGHTER := &"visitor.lamplighter"
const BRIDE := &"visitor.bride"
const BRIDE_SILENCE := &"choice.bride.silence"
const BRIDE_OPENING := &"question.bride.waiting_for"


func test_the_real_catalog_has_no_lightning_action_and_waits_at_the_door() -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.errors, PackedStringArray())
	assert_null(db.investigation(LIGHTNING))
	var wait := db.investigation(WAIT)
	assert_not_null(wait)
	if wait == null:
		return
	assert_eq(wait.post, &"", "waiting is done at the door")
	assert_false(wait.searches_stop)
	assert_gt(wait.patience_cost, 0, "waiting costs patience (docs/brainstorm.md)")


func test_the_real_tells_of_the_weather_are_marked() -> void:
	var db := ContentDB.load_dir()
	assert_true(db.tell(NO_SHADOW).shown_by_lightning)
	assert_eq(db.tell(NO_SHADOW).revealed_by.size(), 0, "no action calls the lightning")
	assert_true(db.tell(RAIN_DOES_NOT_WET).needs_rain)
	for tell: TellDef in db.balance().impostor_tells:
		if tell.id != NO_SHADOW and tell.id != RAIN_DOES_NOT_WET:
			assert_false(tell.by_weather(), "%s needs no weather" % tell.id)


func test_two_clues_are_available_even_if_the_player_misses_the_story_branch() -> void:
	var balance := ContentDB.load_dir().balance()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var story_drawn := false
	for i in 256:
		var drawn := RunRules.draw_tells(balance, rng)
		var voices := 0
		for tell: TellDef in balance.impostor_tells:
			if tell.voice_variant and drawn.has(tell.id):
				voices += 1
		if voices > 1:
			fail_test("two voice clues overlap in draw %d" % i)
			return
		story_drawn = story_drawn or drawn.has(&"tell.story_changes")
		for optional: StringName in [NO_SHADOW, RAIN_DOES_NOT_WET, &"tell.story_changes"]:
			drawn.erase(optional)
		if drawn.size() < balance.impostor_min_tells:
			fail_test("draw %d relies on weather or on one dialogue branch" % i)
			return
	assert_true(story_drawn, "the extra dialogue clue should still appear")


func test_the_real_lamplighter_is_sore_about_waiting() -> void:
	assert_eq(ContentDB.load_dir().visitor(LAMPLIGHTER).sore_point.id, WAIT)


# "Esperar calado antes de qualquer pergunta" (docs/visitantes.md): the "…" of
# the talk is the wait (card #89), and the gap breaks the posture.
func test_the_real_bride_opens_up_to_whoever_waits_before_asking() -> void:
	var db := ContentDB.load_dir()
	var waited := ContentFixture.start_at_the_door(db, 1)
	_knocking_alone(waited, BRIDE)
	assert_does_not_have(waited.choices_offered(BRIDE), BRIDE_OPENING)
	assert_true(waited.submit(Choose.new(BRIDE, BRIDE_SILENCE)))
	assert_has(waited.choices_offered(BRIDE), BRIDE_OPENING)
	var looked := ContentFixture.start_at_the_door(db, 1)
	_knocking_alone(looked, BRIDE)
	looked.submit(Investigate.new(BRIDE, &"investigation.door_gap"))
	looked.submit(Choose.new(BRIDE, BRIDE_SILENCE))
	assert_does_not_have(looked.choices_offered(BRIDE), BRIDE_OPENING)


func test_every_real_find_of_the_lightning_comes_with_its_flash() -> void:
	var db := ContentDB.load_dir()
	var flashes := 0
	for node: MapNodeDef in db.region(&"region.feira").every_node():
		if node.stop == null:
			continue
		for entry: StopFindDef in node.stop.finds:
			flashes += 1 if entry.shown_by_lightning else 0
	assert_gt(flashes, 0)


func test_a_tell_the_lightning_shows_needs_no_action() -> void:
	var defs := ContentFixture.door()
	var no_shadow := ContentFixture.tell(NO_SHADOW, [])
	no_shadow.shown_by_lightning = true
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).impostor_tells.append(no_shadow)
	defs.append(no_shadow)
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray())


# The fixture's two tells need no weather, so N of 2 holds until one of them
# turns to the weather.
func test_a_balance_asking_more_tells_than_those_outside_the_weather_is_an_error() -> void:
	var defs := ContentFixture.door()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.impostor_min_tells = 2
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray())
	(ContentFixture.find(defs, ContentFixture.EYE_SHINE) as TellDef).needs_rain = true
	_assert_error(defs, "balance.door: impostors must show 2 tells, the creature has 1 outside the weather")


func test_weather_chances_past_one_together_are_an_error() -> void:
	var defs := ContentFixture.door()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.dry_chance = 0.7
	balance.rain_chance = 0.5
	_assert_error(defs, "the dry and rain chances pass one together")


func test_a_lightning_gap_below_zero_is_an_error() -> void:
	var defs := ContentFixture.door()
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).lightning_every_storm = -1.0
	_assert_error(defs, "a lightning gap below zero")


func test_a_find_only_the_lightning_shows_is_valid() -> void:
	var defs := ContentFixture.region_with_stop()
	var entry := _stop(defs).finds[1]
	entry.revealed_by.clear()
	entry.shown_by_lightning = true
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray())


func _knocking_alone(rules: RunRules, visitor_id: StringName) -> void:
	for id: StringName in rules.state.visitors:
		if id != visitor_id:
			rules.state.visitors[id].place = VisitorInstance.AWAY
	rules.state.visitors[visitor_id].place = VisitorInstance.OUTSIDE


func _stop(defs: Array[Resource]) -> StopDef:
	return ContentFixture.find(defs, ContentFixture.STOP) as StopDef


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var db := ContentFixture.db(defs)
	for error: String in db.errors:
		if error.contains(expected):
			pass_test(error)
			return
	fail_test("no error mentions %s; errors: %s" % [expected, db.errors])
