# The impostor who does not know they are one (card #196; docs/run.md, section 8): the same
# tells at the door, none of the harm, and before the last night they ask the player to
# decide whether they stay.
extends GutTest

const SEED := 20261226
const A := &"visitor.a"
const B := &"visitor.b"
const D := &"visitor.d"


func test_from_the_second_expedition_one_impostor_at_most() -> void:
	var rules := _start({A: 1.0, B: 1.0})
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules._come_back(A)
	assert_eq(_unaware(rules), 0, "in the first expedition the player still learns the door")
	assert_true(rules.submit(HoldDoor.new(A)))
	_next_expedition(rules)
	rules._come_back(B)
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_UNAWARE, {"visitor": B}), 1)
	assert_eq(rules.state.visitors[B].nature, VisitorInstance.IMPOSTOR)
	assert_gte(rules.state.visitors[B].tells.size(), 1, "the door stays fair")
	assert_true(rules.submit(HoldDoor.new(B)))
	rules._come_back(A)
	assert_eq(_unaware(rules), 1)


func test_by_chance_and_never_a_human_nor_a_copy() -> void:
	var never := _start({A: 1.0})
	never._content.balance().unaware_chance = 0.0
	_second_expedition(never)
	never._come_back(A)
	assert_eq(_unaware(never), 0)
	var human := _start({A: 0.0})
	_second_expedition(human)
	human._come_back(A)
	assert_eq(_unaware(human), 0)
	var copied := _start({A: 0.0})
	copied._content.balance().copied_chance = 1.0
	assert_true(copied.submit(EnterRegion.new(ContentFixture.REGION)))
	copied._come_back(A)
	assert_true(copied.submit(HoldDoor.new(A)))
	_next_expedition(copied)
	copied._come_back(A)
	assert_eq(copied.state.facts.count(FactTypes.VISITOR_COPIED), 1)
	assert_eq(_unaware(copied), 0)


func test_out_of_patience_they_leave_and_do_not_force_the_door() -> void:
	for unaware: bool in [true, false]:
		var rules := _start({A: 1.0})
		_second_expedition(rules)
		rules._content.balance().unaware_chance = 1.0 if unaware else 0.0
		rules._come_back(A)
		rules._send_away(rules.state.visitors[A])
		assert_eq(rules.state.facts.count(FactTypes.VISITOR_LEFT), 1 if unaware else 0)
		assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED), 0 if unaware else 1)


func test_at_the_fire_they_tell_the_truth() -> void:
	for unaware: bool in [true, false]:
		var rules := _start({A: 1.0, B: 0.0})
		_second_expedition(rules)
		if unaware:
			rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": A})
		rules.state.visitors[A].place = VisitorInstance.INSIDE
		rules._record(FactTypes.DOOR_OPENED, {"visitor": A})
		assert_true(rules.submit(ReturnToRefuge.new()))
		assert_eq(rules.fire_rumor(A), "b.quirk" if unaware else "b.lie")


func test_on_the_road_they_do_no_harm() -> void:
	for unaware: bool in [true, false]:
		var rules := _start({A: 1.0})
		rules._content.balance().mischief_chance = 1.0
		_second_expedition(rules)
		if unaware:
			rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": A})
		rules.state.visitors[A].place = VisitorInstance.OUTSIDE
		assert_true(rules.submit(OpenDoor.new(A)))
		Ride.take(rules, ContentFixture.GATE_NEAR)
		var harm := rules.state.facts.count(FactTypes.OIL_TAKEN) + rules.state.facts.count(FactTypes.LANTERN_SNUFFED)
		assert_eq(harm > 0, not unaware)


func test_off_the_step_they_fall_as_a_human_does() -> void:
	for unaware: bool in [true, false]:
		var rules := _start({A: 1.0})
		rules._content.balance().step_loss_chance = 1.0
		_second_expedition(rules)
		if unaware:
			rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": A})
		rules.state.visitors[A].place = VisitorInstance.OUTSIDE
		assert_true(rules.submit(LetClimb.new(A)))
		Ride.take(rules, ContentFixture.GATE_NEAR)
		assert_eq(rules.state.facts.count(FactTypes.VISITOR_FELL if unaware else FactTypes.VISITOR_FLED), 1)


func test_at_the_fire_they_notice_and_then_ask() -> void:
	var rules := _at_the_fire({A: 1.0, B: 1.0}, 3)
	rules._content.balance().expeditions = 4
	assert_eq(rules.fire_lines(A).slice(0, 2), RunRules.NOTICES_KEYS)
	assert_false(rules.fire_lines(A).has(RunRules.ASKS_KEY))
	assert_eq(rules.fire_lines(B), ["b.fire"] as Array[String], "one who knows gives nothing away")
	assert_eq(rules.who_asks(), &"")
	# Before the last departure, and before the last night of a run saved without the show.
	for expeditions: int in [3, 2]:
		rules._content.balance().expeditions = expeditions
		assert_eq(rules.fire_lines(A)[0], RunRules.ASKS_KEY)
		assert_eq(rules.who_asks(), A)


# REGRESSÃO — a run that ends at the theater has no last night, and nobody asked (#179).
func test_told_to_go_before_the_last_departure_they_are_not_in_it() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0}, 3)
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_true(rules.submit(DecideNight.new(A, DecideNight.GOES)))
	assert_eq(rules.travel_place(A), ChooseTraveller.STAYS, "their seat is free")
	assert_false(rules.can_choose_traveller(A, VisitorInstance.INSIDE))
	var saved := RunRules.new(rules._content, RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(saved.night_choice(), DecideNight.GOES)
	assert_true(rules.submit(DecideNight.new(A, DecideNight.STAYS)))
	assert_true(rules.can_choose_traveller(A, VisitorInstance.INSIDE))
	assert_true(rules.submit(DecideNight.new(A, DecideNight.GOES)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED), 0)
	rules._end_run(FactTypes.CURTAIN)
	assert_has(rules.morning(), [A, FactTypes.NIGHT_DECIDED])


func test_told_to_stay_they_ride_in_the_last_departure() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0}, 3)
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [A] as Array[StringName])


func test_told_to_go_nobody_is_taken_and_nothing_is_said_of_them() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0})
	assert_true(rules.submit(DecideNight.new(A, DecideNight.GOES)))
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED), 0)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN), 0)
	assert_eq(rules.morning(), [[B, &""], [A, FactTypes.NIGHT_DECIDED]] as Array[Array])


func test_told_to_stay_they_take_someone_as_any_other() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0})
	assert_eq(rules.night_choice(), DecideNight.STAYS, "with nothing said")
	assert_true(rules.submit(DecideNight.new(A, DecideNight.GOES)))
	assert_true(rules.submit(DecideNight.new(A, DecideNight.STAYS)))
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN, {"visitor": B, "by": A}), 1)
	assert_eq(rules.morning(), [[A, FactTypes.IMPOSTOR_REVEALED], [B, FactTypes.VISITOR_TAKEN]] as Array[Array])


# Another impostor in the refuge takes someone all the same.
func test_sending_them_off_does_not_stop_the_others() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0, D: 1.0})
	assert_true(rules.submit(DecideNight.new(A, DecideNight.GOES)))
	assert_true(rules.submit(SpendLastNight.new()))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_TAKEN, {"visitor": B, "by": D}), 1)


func test_only_who_asks_is_decided_for() -> void:
	var rules := _at_the_fire({A: 1.0, B: 0.0}, 4)
	assert_false(rules.submit(DecideNight.new(A, DecideNight.GOES)), "more than one expedition is left")
	rules._content.balance().expeditions = 2
	assert_false(rules.submit(DecideNight.new(B, DecideNight.GOES)))
	assert_false(rules.submit(DecideNight.new(&"", DecideNight.GOES)))
	assert_false(rules.submit(DecideNight.new(A, &"sleeps")))
	assert_false(rules.submit(DecideNight.new(A, DecideNight.STAYS)), "it is so already")
	assert_eq(rules.state.facts.count(FactTypes.NIGHT_DECIDED), 0)


func test_the_words_have_both_translations() -> void:
	for locale: String in ["pt_BR", "en"]:
		var translation := TranslationServer.get_translation_object(locale)
		for key: String in RunRules.NOTICES_KEYS + ([RunRules.ASKS_KEY, "ui.who_goes.leaves", "ui.morning.sent_off"] as Array[String]):
			assert_ne(String(translation.get_message(key)), "", "%s, %s" % [locale, key])


func _start(chances: Dictionary) -> RunRules:
	var defs := ContentFixture.region()
	for id: StringName in chances:
		var visitor := ContentFixture.with_rumors(ContentFixture.visitor(id, chances[id]))
		visitor.quirk_rumor_key = "%s.quirk" % String(id).get_extension()
		visitor.lie_rumor_key = "%s.lie" % String(id).get_extension()
		visitor.fire_lines = ["%s.fire" % String(id).get_extension()] as Array[String]
		defs.append(visitor)
	var content := ContentFixture.db(defs)
	content.balance().unaware_chance = 1.0
	return RunRules.start(content, SEED)


func _second_expedition(rules: RunRules) -> void:
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	_next_expedition(rules)


func _next_expedition(rules: RunRules) -> void:
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))


# Back from the second expedition with everybody let in, and A the one who does not know.
func _at_the_fire(chances: Dictionary, expeditions := 2) -> RunRules:
	var rules := _start(chances)
	rules._content.balance().expeditions = expeditions
	_second_expedition(rules)
	rules._record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": A})
	for id: StringName in chances:
		rules.state.visitors[id].place = VisitorInstance.INSIDE
	assert_true(rules.submit(ReturnToRefuge.new()))
	return rules


func _unaware(rules: RunRules) -> int:
	return rules.state.facts.count(FactTypes.IMPOSTOR_UNAWARE)
