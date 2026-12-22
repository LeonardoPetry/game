# The window and the ignored visitor (card #98; docs/brainstorm.md, "Recusar:
# Segurar e Ignorar" and "A janela"). The window can be covered: then nobody
# outside sees the player, and the player searches nothing through it, nor does
# a lightning show the stop from it. Ignoring is pretending nobody is in: the
# visitor decides alone, from a generator of its own, whether to leave, wait
# and knock again, look in at the window or come back another day resentful.
# At an uncovered window the face sees the player and the pretending falls;
# looking at it from the window shows what the gap shows.
# The fixture's numbers: patience 5 at 10 s a point (100 steps), N is 1, and
# away from the door the time leaves 320 steps for N, so a grudge wears at most
# 500 - 320 - 1 = 179 steps (tests/core/test_patience_rules.gd).
extends GutTest

const SEED := 20261218
const KNOCKER := &"visitor.knocker"
const SECOND := &"visitor.second"
const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const DOOR_GAP := &"investigation.door_gap"
const NO_SHADOW := &"tell.no_shadow_in_lightning"
const SEEN_THROUGH_GAP := &"tell.seen_through_gap"
const MOST_GRUDGE := 179


func test_the_window_starts_uncovered_and_covers_once() -> void:
	var rules := _rules()
	assert_false(rules.window_covered())
	assert_true(rules.submit(CoverWindow.new()))
	assert_true(rules.window_covered())
	assert_false(rules.submit(CoverWindow.new()), "covered already")
	assert_true(rules.submit(UncoverWindow.new()))
	assert_false(rules.window_covered())
	assert_false(rules.submit(UncoverWindow.new()), "uncovered already")


# The left window's cloth (card #127) is the player's own: no rule looks at it,
# so it neither hides them from who looks in at the right window nor stops a
# search, and each cloth goes up and down alone.
func test_the_left_cloth_covers_alone_and_changes_no_rule() -> void:
	var rules := _at_stop()
	assert_false(rules.left_window_covered())
	assert_true(rules.submit(CoverWindow.new(true)))
	assert_true(rules.left_window_covered())
	assert_false(rules.window_covered(), "the right cloth came down with the left one")
	assert_false(rules.submit(CoverWindow.new(true)), "covered already")
	assert_true(rules.can_search_stop_with(LANTERN), "the left cloth stops a search of the right window")
	assert_true(rules.submit(CoverWindow.new()))
	assert_true(rules.submit(UncoverWindow.new(true)))
	assert_false(rules.left_window_covered())
	assert_true(rules.window_covered(), "the right cloth went up with the left one")
	assert_false(rules.submit(UncoverWindow.new(true)), "uncovered already")


func test_a_covered_window_searches_nothing_but_the_periscope_does() -> void:
	var rules := _at_stop()
	rules.submit(CoverWindow.new())
	assert_false(rules.can_search_stop_with(LANTERN))
	assert_false(rules.submit(SearchStop.new(LANTERN)), "the lantern searches through the window")
	assert_true(rules.can_search_stop_with(PERISCOPE))
	assert_true(rules.submit(SearchStop.new(PERISCOPE)), "the periscope looks from the roof")
	rules.submit(UncoverWindow.new())
	assert_true(rules.submit(SearchStop.new(LANTERN)))


func test_a_covered_window_shows_no_stop_in_the_lightning() -> void:
	var rules := _at_stop()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(CoverWindow.new())
	_strike(rules)
	assert_eq(_strikes(rules)[0].args["stop"], &"")
	assert_false(rules.lightning_lit_this_visit())
	rules.submit(UncoverWindow.new())
	_strike(rules)
	assert_eq(_strikes(rules)[1].args["stop"], ContentFixture.STOP)
	rules.submit(LeavePost.new())
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	rules.submit(CoverWindow.new())
	_strike(rules)
	assert_eq(_strikes(rules)[2].args["stop"], ContentFixture.STOP, "the periscope sees past the cloth")


# The weights pick the plan from the roll, in their order: leave, wait, window,
# later. Numbers unlike the catalog's, so the test reads the weights.
func test_the_weights_pick_what_the_ignored_visitor_does() -> void:
	var balance := BalanceDef.new()
	balance.ignored_leave_weight = 10
	balance.ignored_wait_weight = 30
	balance.ignored_window_weight = 40
	balance.ignored_later_weight = 20
	assert_eq(RunRules.ignored_plan_for(0.0, balance), RunState.IGNORED_LEAVE)
	assert_eq(RunRules.ignored_plan_for(0.099, balance), RunState.IGNORED_LEAVE)
	assert_eq(RunRules.ignored_plan_for(0.1, balance), RunState.IGNORED_WAIT)
	assert_eq(RunRules.ignored_plan_for(0.399, balance), RunState.IGNORED_WAIT)
	assert_eq(RunRules.ignored_plan_for(0.4, balance), RunState.IGNORED_WINDOW)
	assert_eq(RunRules.ignored_plan_for(0.799, balance), RunState.IGNORED_WINDOW)
	assert_eq(RunRules.ignored_plan_for(0.8, balance), RunState.IGNORED_LATER)
	assert_eq(RunRules.ignored_plan_for(1.0, balance), RunState.IGNORED_LATER, "randf can return 1.0")
	balance.ignored_later_weight = 0
	assert_eq(RunRules.ignored_plan_for(1.0, balance), RunState.IGNORED_WINDOW, "the last weight that is not zero")
	for weight: StringName in [&"ignored_leave_weight", &"ignored_wait_weight", &"ignored_window_weight"]:
		balance.set(weight, 0)
	assert_eq(RunRules.ignored_plan_for(0.5, balance), RunState.IGNORED_LEAVE, "no weight at all: they leave")
	assert_eq(RunRules.ignored_plan_for(0.5, null), RunState.IGNORED_LEAVE)


# The plan comes from its own generator (docs/arquitetura.md, section 6): the
# door's, which draws the knocks, does not move.
func test_ignoring_draws_from_its_own_generator() -> void:
	var rules := _rules(RunState.IGNORED_WAIT)
	var door := rules.state.rngs.get_rng(RunRngs.DOOR).state
	var ignored := rules.state.rngs.get_rng(RunRngs.IGNORED).state
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(rules.state.rngs.get_rng(RunRngs.DOOR).state, door)
	assert_ne(rules.state.rngs.get_rng(RunRngs.IGNORED).state, ignored)


func test_the_same_seed_ignores_the_same_way() -> void:
	var plans: Array = []
	for i: int in 2:
		var rules := _rules_weighted(1, 1, 1, 1)
		rules.submit(IgnoreVisitor.new(KNOCKER))
		plans.append([rules.state.ignored_plan, rules.state.ignored_due, rules.state.visitors[KNOCKER].worn_steps])
	assert_eq(plans[0], plans[1])


func test_one_who_leaves_is_simply_gone() -> void:
	var rules := _rules(RunState.IGNORED_LEAVE)
	assert_true(rules.submit(IgnoreVisitor.new(KNOCKER)))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	assert_eq(rules.state.ignored, &"")
	assert_eq(rules.state.ignored_due, RunState.NOTHING_DUE)
	assert_eq(_worn(rules), 0)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


func test_one_who_waits_knocks_again_after_a_while() -> void:
	var rules := _on_the_road(RunState.IGNORED_WAIT)
	var balance := rules._content.balance()
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(rules.visitor_at_door(), &"", "pretending works for a while")
	var wait := rules.state.ignored_due - rules.state.time_of_day
	assert_between(wait, roundi(balance.ignored_return_least * PassTime.STEPS_PER_SECOND), roundi(balance.ignored_return_most * PassTime.STEPS_PER_SECOND))
	rules.submit(PassTime.new(wait - 1))
	assert_eq(rules.visitor_at_door(), &"")
	rules.submit(PassTime.new(1))
	assert_eq(rules.visitor_at_door(), KNOCKER)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": KNOCKER}), 1)
	assert_eq(rules.state.ignored, &"")
	assert_eq(rules.state.ignored_due, RunState.NOTHING_DUE)


func test_one_who_waits_gives_up_if_someone_else_is_at_the_door() -> void:
	var rules := _at_the_gate(_two_visitors(RunState.IGNORED_WAIT))
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.state.visitors[SECOND].knock_again()
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), SECOND)
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	assert_eq(rules.state.ignored, &"")


# The plan stays where the visitor was: a road, the refuge or a new day leaves
# them behind.
func test_leaving_the_place_leaves_the_ignored_behind() -> void:
	var leaves: Dictionary[String, Callable] = {
		"a road": func(rules: RunRules) -> void: rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)),
		"the refuge": func(rules: RunRules) -> void: rules.submit(ReturnToRefuge.new()),
		"a new day": func(rules: RunRules) -> void: rules.submit(StartNextDay.new()),
	}
	for how: String in leaves:
		for plan: StringName in [RunState.IGNORED_WAIT, RunState.IGNORED_WINDOW]:
			var rules := _rules(plan)
			rules.submit(EnterRegion.new(ContentFixture.REGION))
			rules.state.visitors[KNOCKER].knock_again()
			rules.submit(IgnoreVisitor.new(KNOCKER))
			assert_eq(rules.state.ignored, KNOCKER)
			leaves[how].call(rules)
			assert_eq(rules.state.ignored, &"", "%s, %s" % [how, plan])
			assert_eq(rules.state.ignored_due, RunState.NOTHING_DUE)
			rules.submit(PassTime.new(100000))
			assert_eq(rules.face_at_window(), &"")
			assert_eq(rules.state.facts.count(FactTypes.VISITOR_AT_WINDOW), 0)


# The face's facts come between the ignoring and the next encounter: the door
# still ended as ignored, nothing sent the visitor away, and looking from the
# window is no investigation of the next encounter.
func test_the_face_at_the_window_leaves_the_encounter_as_the_door_ended_it() -> void:
	var rules := _face_at_window()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_eq(rules.encounter_end(KNOCKER), FactTypes.VISITOR_IGNORED)
	assert_eq(rules.action_that_sent_away(KNOCKER), &"")
	assert_eq(rules.choice_that_sent_away(KNOCKER), &"")
	rules.state.visitors[KNOCKER].knock_again()
	assert_false(rules.investigated_this_encounter(KNOCKER, DOOR_GAP), "the window's look counted at the door")


# REGRESSÃO — review of #98: whoever was ignored at the refuge kept their plan
# into the region, and knocked or looked in at the gate they were left behind at.
func test_entering_a_region_leaves_behind_who_was_ignored_at_the_refuge() -> void:
	for plan: StringName in [RunState.IGNORED_WAIT, RunState.IGNORED_WINDOW]:
		var rules := _rules(plan)
		assert_eq(rules.visitor_at_door(), KNOCKER, "nobody knocks at the refuge")
		rules.submit(IgnoreVisitor.new(KNOCKER))
		assert_eq(rules.state.ignored, KNOCKER)
		rules.submit(EnterRegion.new(ContentFixture.REGION))
		assert_eq(rules.state.ignored, &"", "%s" % plan)
		assert_eq(rules.state.ignored_due, RunState.NOTHING_DUE)


# REGRESSÃO — review of #98: a run saved with a face at the window, loaded with
# a catalog that no longer has that visitor, broke the window's post and the
# lightning; a catalog with no balance broke the face's coming.
func test_a_face_the_catalog_lost_shows_nothing_and_breaks_nothing() -> void:
	var rules := _face_at_window()
	var lost := RunRules.new(_db([], RunState.IGNORED_WINDOW), rules.state)
	lost.submit(EnterPost.new(RunState.POST_WINDOW))
	_strike(lost)
	assert_eq(lost.state.facts.count(FactTypes.TELL_SEEN), 0)
	var planned := _on_the_road(RunState.IGNORED_WINDOW)
	planned.submit(IgnoreVisitor.new(KNOCKER))
	var no_balance := RunRules.new(ContentDB.from_defs([_visitor(KNOCKER, 0.0)], Translation.new()), planned.state)
	no_balance.submit(PassTime.new(planned.state.ignored_due - planned.state.time_of_day))
	assert_eq(no_balance.face_at_window(), &"", "a face with no balance to say how long")
	assert_eq(no_balance.state.facts.count(FactTypes.VISITOR_AT_WINDOW), 0)


func test_the_face_at_an_uncovered_window_sees_the_player_for_a_while() -> void:
	var rules := _on_the_road(RunState.IGNORED_WINDOW)
	var balance := rules._content.balance()
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day - 1))
	assert_eq(rules.face_at_window(), &"")
	rules.submit(PassTime.new(1))
	assert_eq(rules.face_at_window(), KNOCKER)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_AT_WINDOW, {"visitor": KNOCKER}), 1)
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY, "the window is no way in")
	var stays := roundi(balance.window_face_seconds * PassTime.STEPS_PER_SECOND)
	assert_eq(rules.state.ignored_due - rules.state.time_of_day, stays)
	rules.submit(PassTime.new(stays - 1))
	assert_eq(rules.face_at_window(), KNOCKER)
	rules.submit(PassTime.new(1))
	assert_eq(rules.face_at_window(), &"")
	assert_eq(rules.state.ignored, &"")
	assert_eq(rules.visitor_at_door(), &"", "they go, they do not knock")


func test_the_face_tells_the_screens_when_it_comes_and_goes() -> void:
	var rules := _on_the_road(RunState.IGNORED_WINDOW)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	# No lightning in between, which would ask a repaint of its own.
	rules.state.next_lightning = RunState.NO_LIGHTNING
	watch_signals(rules)
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_signal_emit_count(rules, "state_changed", 1, "the face came")
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_signal_emit_count(rules, "state_changed", 2, "the face went")


func test_a_covered_window_keeps_the_pretending() -> void:
	var rules := _on_the_road(RunState.IGNORED_WINDOW)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(CoverWindow.new())
	var worn := _worn(rules)
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(rules.face_at_window(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_AT_WINDOW), 0)
	assert_eq(rules.state.ignored, &"", "they found nobody and went")
	assert_eq(_worn(rules), worn, "nobody deceived them")


func test_covering_the_window_shuts_the_face_out() -> void:
	var rules := _face_at_window()
	assert_true(rules.submit(CoverWindow.new()))
	assert_eq(rules.face_at_window(), &"")
	assert_eq(rules.state.ignored, &"")
	assert_eq(rules.state.ignored_due, RunState.NOTHING_DUE)


# Deceived, they come back resentful: the grudge wears the patience as the time
# does, and never below what N needs, like the time away from the door.
func test_the_deceived_face_comes_back_resentful() -> void:
	var rules := _on_the_road(RunState.IGNORED_WINDOW)
	rules._content.balance().ignored_grudge = 1
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(_worn(rules), 0, "not yet deceived")
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(_worn(rules), 100, "one point")


func test_one_who_comes_back_later_is_resentful_at_once() -> void:
	var rules := _rules(RunState.IGNORED_LATER)
	rules._content.balance().ignored_grudge = 1
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(_worn(rules), 100)
	assert_eq(rules.state.ignored, &"", "nothing more today")
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


func test_the_grudge_never_takes_what_n_needs() -> void:
	var rules := _rules(RunState.IGNORED_LATER)
	rules._content.balance().ignored_grudge = 3
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(_worn(rules), MOST_GRUDGE)
	Knocks.again(rules)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(_worn(rules), MOST_GRUDGE, "a second grudge finds no room either")


func test_a_visitor_the_time_never_wears_bears_no_grudge() -> void:
	var visitor := ContentFixture.visitor(KNOCKER, 0.0)
	var rules := ContentFixture.start_at_the_door(_db([visitor], RunState.IGNORED_LATER), SEED)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	assert_eq(_worn(rules), 0)
	assert_eq(rules.state.visitors[KNOCKER].patience_spent, 0)


# Looking at the face from the window shows what the gap would: an impostor's
# tells and a human's quirks alike.
func test_looking_at_the_face_from_the_window_shows_what_the_gap_shows() -> void:
	var rules := _face_at_window(1.0)
	assert_eq(rules.seen_tells(KNOCKER), _ids([]), "walking, the player has not looked")
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_eq(rules.seen_tells(KNOCKER), _ids([SEEN_THROUGH_GAP]))
	assert_eq(rules.state.visitors[KNOCKER].actions_taken, 0, "looking costs no patience")
	assert_eq(rules.state.facts.count(FactTypes.INVESTIGATED), 0)


func test_a_face_that_comes_to_the_player_at_the_window_is_seen_at_once() -> void:
	var rules := _on_the_road(RunState.IGNORED_WINDOW, 1.0)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(rules.seen_tells(KNOCKER), _ids([SEEN_THROUGH_GAP]))


func test_a_human_at_the_window_shows_their_quirks() -> void:
	var rules := _face_at_window(0.0)
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	assert_eq(rules.seen_tells(KNOCKER), _ids([SEEN_THROUGH_GAP]), "the quirk of the fixture's visitor")


# The flash lights the face for a player at the window, but the window has no
# backdrop for a shadow to fall on: the lightning's tells show at the door only
# (review of #98).
func test_the_lightning_lights_the_face_at_the_window_but_shows_no_tell() -> void:
	var rules := _face_at_window(1.0)
	rules.state.visitors[KNOCKER].tells.append(NO_SHADOW)
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	_strike(rules)
	assert_eq(_strikes(rules)[0].args["visitor"], KNOCKER)
	assert_does_not_have(rules.seen_tells(KNOCKER), NO_SHADOW)


func test_the_lightning_shows_no_face_to_whoever_is_not_at_the_window() -> void:
	for post: StringName in [RunState.WALKING, RunState.POST_PERISCOPE, RunState.POST_HATCH]:
		var rules := _face_at_window(1.0)
		rules.state.visitors[KNOCKER].tells.append(NO_SHADOW)
		if post != RunState.WALKING:
			rules.submit(EnterPost.new(post))
		_strike(rules)
		assert_eq(_strikes(rules)[0].args["visitor"], &"", "%s" % post)
		assert_does_not_have(rules.seen_tells(KNOCKER), NO_SHADOW, "%s" % post)


# A newer ignored visitor takes the place of an older one's plan: one at a
# time, like the knocks.
func test_a_newer_ignored_visitor_takes_the_plan() -> void:
	var rules := _at_the_gate(_two_visitors(RunState.IGNORED_WAIT))
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.state.visitors[SECOND].knock_again()
	rules.submit(IgnoreVisitor.new(SECOND))
	assert_eq(rules.state.ignored, SECOND)
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), SECOND)
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)


# Driving off from someone knocking is no choice of theirs: they are left
# behind with no plan (card #94).
func test_driving_off_draws_no_plan() -> void:
	var rules := _rules(RunState.IGNORED_WAIT)
	var ignored := rules.state.rngs.get_rng(RunRngs.IGNORED).state
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": KNOCKER}), 1)
	assert_eq(rules.state.ignored, &"")
	assert_eq(rules.state.rngs.get_rng(RunRngs.IGNORED).state, ignored)


# The face, the cloth and the plan are saved with the run.
func test_the_window_and_the_plan_survive_a_save() -> void:
	var rules := _rules(RunState.IGNORED_WINDOW)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(CoverWindow.new())
	var loaded := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(loaded)
	assert_true(loaded.window_covered)
	assert_eq(loaded.ignored, KNOCKER)
	assert_eq(loaded.ignored_plan, RunState.IGNORED_WINDOW)
	assert_eq(loaded.ignored_due, rules.state.ignored_due)
	assert_eq(loaded.rngs.get_rng(RunRngs.IGNORED).state, rules.state.rngs.get_rng(RunRngs.IGNORED).state)


func _face_at_window(impostor_chance: float = 0.0) -> RunRules:
	var rules := _on_the_road(RunState.IGNORED_WINDOW, impostor_chance)
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(PassTime.new(rules.state.ignored_due - rules.state.time_of_day))
	assert_eq(rules.face_at_window(), KNOCKER)
	return rules


# REGRESSÃO — revisão do #97: the refuge is the safe zone. Whoever was ignored
# there came back to the door or the window with the player out at the camp.
func test_at_the_refuge_whoever_was_ignored_only_leaves() -> void:
	for plan: StringName in [RunState.IGNORED_WAIT, RunState.IGNORED_WINDOW]:
		var rules := _rules()
		assert_eq(rules.current_region(), &"")
		assert_true(rules.submit(IgnoreVisitor.new(KNOCKER)))
		rules.state.ignored = KNOCKER
		rules.state.ignored_plan = plan
		rules.state.ignored_due = rules.state.time_of_day + 1
		rules.submit(PassTime.new(2))
		assert_ne(rules.visitor_at_door(), KNOCKER, "%s: knocked again" % plan)
		assert_eq(rules.face_at_window(), &"", "%s: at the window" % plan)
		assert_eq(rules.state.ignored, &"")


# Every ignored visitor does what `plan` says.
func _rules(plan: StringName = RunState.IGNORED_LEAVE, impostor_chance: float = 0.0) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_db([_visitor(KNOCKER, impostor_chance)], plan), SEED)
	# An impostor shows the tell the gap reveals, and a human has it as a quirk.
	rules.state.visitors[KNOCKER].tells.assign([SEEN_THROUGH_GAP] if impostor_chance >= 1.0 else [])
	return rules


# Knocking at the region's gate: at the refuge the ignored only leave (card #97).
func _on_the_road(plan: StringName, impostor_chance: float = 0.0) -> RunRules:
	return _at_the_gate(_rules(plan, impostor_chance))


func _at_the_gate(rules: RunRules) -> RunRules:
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	# No other knock comes while the ignored one makes up their mind.
	rules.state.next_knock = RunState.NO_KNOCK
	rules.state.visitors[KNOCKER].knock_again()
	return rules


func _rules_weighted(leave: int, wait: int, window: int, later: int) -> RunRules:
	var db := _db([_visitor(KNOCKER, 0.0)], RunState.IGNORED_LEAVE)
	var balance := db.balance()
	balance.ignored_leave_weight = leave
	balance.ignored_wait_weight = wait
	balance.ignored_window_weight = window
	balance.ignored_later_weight = later
	return ContentFixture.start_at_the_door(db, SEED)


func _two_visitors(plan: StringName) -> RunRules:
	return ContentFixture.start_at_the_door(_db([_visitor(KNOCKER, 0.0), _visitor(SECOND, 0.0)], plan), SEED)


func _at_stop() -> RunRules:
	var rules := _rules()
	rules.submit(IgnoreVisitor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(rules.current_stop(), ContentFixture.STOP)
	return rules


# The region with its stop, the gap and its tell, a storm every day, a face
# that stays a minute, and the weights set so the ignored always do `plan`.
func _db(visitors: Array[VisitorDef], plan: StringName) -> ContentDB:
	var defs := ContentFixture.region_with_stop()
	var gap := ContentFixture.investigation(DOOR_GAP)
	var through_gap := ContentFixture.tell(SEEN_THROUGH_GAP, [gap])
	var no_shadow := ContentFixture.tell(NO_SHADOW, [])
	no_shadow.shown_by_lightning = true
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.impostor_tells.append_array([through_gap, no_shadow])
	balance.dry_chance = 0.0
	balance.rain_chance = 0.0
	# Longer than a storm's longest gap (22.5 s): a lightning falls while the
	# face is still there.
	balance.window_face_seconds = 60.0
	balance.ignored_leave_weight = 1 if plan == RunState.IGNORED_LEAVE else 0
	balance.ignored_wait_weight = 1 if plan == RunState.IGNORED_WAIT else 0
	balance.ignored_window_weight = 1 if plan == RunState.IGNORED_WINDOW else 0
	balance.ignored_later_weight = 1 if plan == RunState.IGNORED_LATER else 0
	defs.append_array([gap, through_gap, no_shadow])
	for visitor: VisitorDef in visitors:
		# A human's quirk is what the gap reveals, so the window shows it too.
		visitor.quirks.assign([through_gap])
		defs.append(visitor)
	return ContentFixture.db(defs)


func _visitor(id: StringName, impostor_chance: float) -> VisitorDef:
	var visitor := ContentFixture.visitor(id, impostor_chance)
	visitor.seconds_per_patience = 10.0
	return visitor


func _strike(rules: RunRules) -> void:
	rules.submit(PassTime.new(rules.state.next_lightning - rules.state.time_of_day))


func _strikes(rules: RunRules) -> Array[Fact]:
	var found: Array[Fact] = []
	for fact: Fact in rules.state.facts.entries():
		if fact.type == FactTypes.LIGHTNING_STRUCK:
			found.append(fact)
	return found


func _worn(rules: RunRules) -> int:
	return rules.state.visitors[KNOCKER].worn_steps


func _ids(ids: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(ids)
	return typed
