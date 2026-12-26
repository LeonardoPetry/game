# The lit lantern and the dark (card #92; docs/brainstorm.md, "O relógio, a
# lanterna e a luz"): lit, it burns oil by the time out in a region, on top of
# the roads; the player lights it and puts it out when they want; and the dark
# makes the expedition's strain grow faster, so the knocks come sooner, as much
# as each region says.
# Left out on purpose: what the roads and the searches burn
# (test_oil_rules.gd), the impostor's harm (test_journey_rules.gd) and the key
# that lights the lantern (tests/game/test_lantern_scene.gd).
extends GutTest

const SEED := 20261221
const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const DARK_FIND := ContentFixture.FIND_DARK
const GATE_NEAR := ContentFixture.GATE_NEAR
const NEAR_FAR := ContentFixture.NEAR_FAR
const KNOCKER := &"visitor.knocker"
## The second the fixture's roads take, in minutes: the strain counts it too (#156).
const ROAD_MINUTE := 1.0 / 60.0
const SECOND := PassTime.STEPS_PER_SECOND


func test_the_lit_lantern_burns_oil_by_the_time() -> void:
	var rules := _out(10)
	rules.submit(PassTime.new(10 * SECOND - 1))
	assert_eq(rules.oil_left(), 10)
	rules.submit(PassTime.new(1))
	assert_eq(rules.oil_left(), 9, "10 seconds burn one point")
	rules.submit(PassTime.new(25 * SECOND))
	assert_eq(rules.oil_left(), 7)


func test_at_the_refuge_the_time_burns_nothing_and_strains_nothing() -> void:
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(_defs(10)), SEED)
	rules.submit(PassTime.new(300 * SECOND))
	assert_eq(rules.oil_left(), 10)
	assert_eq(rules.expedition_strain(), 0.0)


func test_put_out_it_burns_nothing_but_the_roads() -> void:
	var rules := _out(10)
	assert_true(rules.submit(PutOutLantern.new()))
	assert_false(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_OUT)
	rules.submit(PassTime.new(300 * SECOND))
	assert_eq(rules.oil_left(), 10)
	assert_true(Ride.take(rules, GATE_NEAR))
	assert_eq(rules.oil_left(), 8, "the road burns with the lantern out too (decided on 17/12)")
	assert_true(rules.submit(LightLantern.new()))
	assert_true(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_FULL)


# Off and on again keeps what was burned of the point: no free light in between.
func test_the_part_of_a_point_burned_is_kept_while_the_lantern_is_out() -> void:
	var rules := _out(10)
	for i: int in 4:
		rules.submit(PassTime.new(5 * SECOND))
		rules.submit(PutOutLantern.new())
		rules.submit(PassTime.new(7 * SECOND))
		rules.submit(LightLantern.new())
	assert_eq(rules.oil_left(), 8)


func test_lighting_and_putting_out_are_refused_when_they_change_nothing() -> void:
	var rules := _out(10)
	assert_false(rules.submit(LightLantern.new()), "it burns already")
	assert_true(rules.submit(PutOutLantern.new()))
	assert_false(rules.submit(PutOutLantern.new()), "it is out already")
	rules.state.oil = 0
	assert_false(rules.can_light_lantern())
	assert_false(rules.submit(LightLantern.new()), "no oil to light")
	assert_false(rules.submit(TakeLanternDown.new()), "it does not hang at the window")


func test_the_lantern_goes_out_when_the_time_burns_the_last_oil() -> void:
	var rules := _out(2)
	watch_signals(rules)
	rules.submit(PassTime.new(20 * SECOND - 1))
	assert_true(rules.lantern_burns())
	var painted: int = get_signal_emit_count(rules, "state_changed")
	rules.submit(PassTime.new(1))
	assert_eq(rules.oil_left(), 0)
	assert_false(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_OUT)
	assert_signal_emit_count(rules, "state_changed", painted + 1, "the cabin was not told the flame went out")


# The screens repaint on state_changed: the time tells them only when the flame
# looks different, not on each step it burns.
func test_the_time_repaints_only_when_the_flame_changes() -> void:
	var rules := _out(10)
	watch_signals(rules)
	for i: int in 49:
		rules.submit(PassTime.new(SECOND))
	assert_signal_emit_count(rules, "state_changed", 0)
	rules.submit(PassTime.new(SECOND))
	assert_eq(rules.flame(), RunRules.FLAME_LOW)
	assert_signal_emit_count(rules, "state_changed", 1)


# Section 2 of the architecture: the same at any frame rate.
func test_one_long_step_burns_and_strains_like_many_short_ones() -> void:
	var long := _out(3)
	var short := _out(3)
	long.submit(PassTime.new(507))
	for i: int in 507:
		short.submit(PassTime.new(1))
	assert_eq(long.state.to_dict(), short.state.to_dict())
	assert_eq(long.state.steps_dark, 507 - 300, "the dark starts as the oil ends")


func test_the_strain_counts_the_roads_and_the_time_out() -> void:
	var rules := _out(100)
	assert_eq(rules.expedition_strain(), 0.0)
	rules.submit(PassTime.new(120 * SECOND))
	assert_almost_eq(rules.expedition_strain(), 2.0, 0.0001, "1 a minute")
	Ride.take(rules, GATE_NEAR)
	assert_almost_eq(rules.expedition_strain(), 5.0 + ROAD_MINUTE, 0.0001, "3 for a length of road, and its time")


# Decided on 18/12 (card #85): burning less oil must not lower the measure that
# brings the knocks, and a search is only the time it takes.
func test_the_oil_burned_is_no_strain() -> void:
	var rules := _out(100)
	Ride.take(rules, GATE_NEAR)
	var strain := rules.expedition_strain()
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.expedition_strain(), strain)


func test_the_dark_strains_faster_on_the_road_and_standing_still() -> void:
	var rules := _out(100)
	rules.submit(PutOutLantern.new())
	rules.submit(PassTime.new(60 * SECOND))
	assert_almost_eq(rules.expedition_strain(), 2.0, 0.0001, "a minute in the dark counts double")
	Ride.take(rules, GATE_NEAR)
	assert_almost_eq(rules.expedition_strain(), 8.0 + 2.0 * ROAD_MINUTE, 0.0001, "and so does a dark road")
	rules.submit(LightLantern.new())
	Ride.take(rules, NEAR_FAR)
	assert_almost_eq(rules.expedition_strain(), 11.0 + 3.0 * ROAD_MINUTE, 0.0001, "a lit road after it does not")


func test_the_road_remembers_whether_it_was_lit() -> void:
	var rules := _out(100)
	Ride.take(rules, GATE_NEAR)
	rules.submit(PutOutLantern.new())
	Ride.take(rules, NEAR_FAR)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"road": GATE_NEAR, "lit": FactTypes.LIT}), 1)
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"road": NEAR_FAR, "lit": FactTypes.DARK}), 1)


func test_the_dark_makes_the_knock_likelier() -> void:
	var lit := _out(100)
	var dark := _out(100)
	dark.submit(PutOutLantern.new())
	for rules: RunRules in [lit, dark]:
		var balance := rules._content.balance()
		balance.knock_chance = 0.1
		balance.knock_chance_per_strain = 0.05
		Ride.take(rules, GATE_NEAR)
	assert_almost_eq(lit.knock_chance(), 0.1 + 0.05 * (3.0 + ROAD_MINUTE), 0.0001)
	assert_almost_eq(dark.knock_chance(), (0.1 + 0.05 * (6.0 + 2.0 * ROAD_MINUTE)) * 1.5, 0.0001)


# docs/brainstorm.md, "O custo do escuro": in some regions the dark is safer.
func test_a_region_may_make_the_dark_the_safer_choice() -> void:
	var defs := _defs(100)
	var region := ContentFixture.find(defs, ContentFixture.REGION) as RegionDef
	region.dark_strain_factor = 0.5
	region.dark_knock_factor = 0.5
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules._content.balance().knock_chance = 0.4
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(PutOutLantern.new())
	Ride.take(rules, GATE_NEAR)
	assert_almost_eq(rules.expedition_strain(), 1.5 + 0.5 * ROAD_MINUTE, 0.0001)
	assert_almost_eq(rules.knock_chance(), 0.2, 0.0001)


func test_the_refuge_fills_and_lights_the_lantern_and_clears_the_strain() -> void:
	var rules := _out(10)
	rules.submit(PassTime.new(15 * SECOND))
	rules.submit(PutOutLantern.new())
	rules.submit(PassTime.new(15 * SECOND))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.oil_left(), 10)
	assert_true(rules.lantern_burns())
	assert_eq(rules.expedition_strain(), 0.0)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(PassTime.new(9 * SECOND))
	assert_eq(rules.oil_left(), 10, "the part burned before the refuge was still owed")


# Raising the lantern is raising a light: at the window and at a visitor alike.
func test_raising_the_lantern_lights_it() -> void:
	var defs := _defs(10)
	defs.append(ContentFixture.visitor(KNOCKER, 1.0))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(PutOutLantern.new())
	assert_true(rules.submit(Investigate.new(KNOCKER, LANTERN)))
	assert_true(rules.lantern_burns(), "raised at a visitor in the dark")
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, GATE_NEAR)
	rules.submit(PutOutLantern.new())
	assert_true(rules.submit(SearchStop.new(LANTERN)))
	assert_true(rules.lantern_lights_stop(), "hung at the window in the dark")
	assert_has(rules.finds_shown_by(LANTERN), DARK_FIND)
	assert_eq(rules.oil_left(), 7, "a road and a search")


# The player puts it out when they want (Decidido), so the lantern its search
# hung at the window can come down before the carriage leaves.
func test_the_lantern_comes_down_from_the_window() -> void:
	var rules := _out(10)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.submit(TakeLanternDown.new()))
	assert_false(rules.lantern_lights_stop())
	assert_true(rules.lantern_burns(), "it keeps burning in the hand")
	rules.submit(PutOutLantern.new())
	rules.submit(LightLantern.new())
	assert_false(rules.lantern_lights_stop(), "lit in the hand it jumped back to the window")
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.lantern_lights_stop(), "raised again")


func test_putting_out_the_lantern_at_the_window_darkens_the_stop() -> void:
	var rules := _out(10)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.submit(PutOutLantern.new()))
	assert_false(rules.lantern_lights_stop())
	assert_false(rules.search_sees(PERISCOPE), "the periscope sees by the lantern")
	rules.submit(LightLantern.new())
	assert_false(rules.lantern_lights_stop())


# Hung at the window, it burns dry there and stays there: the hand takes it down
# in the dark as in the light.
func test_a_lantern_burnt_dry_at_the_window_still_hangs_there() -> void:
	var rules := _out(4)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.lantern_hangs_at_window())
	rules.submit(PassTime.new(120 * SECOND))
	assert_false(rules.lantern_burns())
	assert_false(rules.lantern_lights_stop())
	assert_true(rules.lantern_hangs_at_window(), "it went back to its hook on its own")
	assert_true(rules.submit(TakeLanternDown.new()))
	assert_false(rules.lantern_hangs_at_window())
	assert_false(rules.submit(TakeLanternDown.new()))


# The last drop of a search lights the visit (#57), but only as long as the
# player lets it burn.
func test_the_last_drop_put_out_is_gone() -> void:
	var rules := _out(3)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.oil_left(), 0)
	rules.submit(PassTime.new(60 * SECOND))
	assert_true(rules.lantern_burns(), "the last drop lights the stop until the carriage leaves")
	assert_eq(rules.state.steps_dark, 0)
	rules.submit(PutOutLantern.new())
	assert_false(rules.submit(LightLantern.new()))
	assert_false(rules.lantern_burns())


func test_a_road_after_the_last_drop_is_dark() -> void:
	var rules := _out(3)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	Ride.take(rules, NEAR_FAR)
	assert_false(rules.lantern_burns())
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"lit": FactTypes.DARK}), 1)


# Decided by Leonardo on 18/12 (card #96): put out by an impostor, it stays out
# until the next road, whatever the player does.
func test_the_player_cannot_light_what_an_impostor_put_out() -> void:
	var defs := _defs(10)
	defs.append(ContentFixture.visitor(KNOCKER, 1.0))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	Ride.take(rules, GATE_NEAR)
	assert_false(rules.lantern_burns())
	assert_false(rules.submit(LightLantern.new()))
	var oil := rules.oil_left()
	rules.submit(PassTime.new(60 * SECOND))
	assert_eq(rules.oil_left(), oil, "out, it burned")
	assert_eq(rules.state.steps_dark, 60 * SECOND)
	balance.mischief_chance = 0.0
	Ride.take(rules, NEAR_FAR)
	assert_true(rules.lantern_burns())
	assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED, {"lit": FactTypes.DARK}), 0, "the next road finds it lit")


# With the player's own dark there is nothing for the impostor to put out: it
# takes oil instead.
func test_an_impostor_finds_no_flame_in_the_player_s_dark() -> void:
	var defs := _defs(10)
	defs.append(ContentFixture.visitor(KNOCKER, 1.0))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(PutOutLantern.new())
	var balance := rules._content.balance()
	balance.mischief_chance = 1.0
	balance.mischief_snuff_share = 1.0
	Ride.take(rules, GATE_NEAR)
	assert_eq(rules.state.facts.count(FactTypes.LANTERN_SNUFFED), 0)
	assert_eq(rules.state.facts.count(FactTypes.OIL_TAKEN), 1)
	assert_true(rules.submit(LightLantern.new()))


# A run saved before the oil was a field (save version 12) counts it from its
# facts, as the rules did then.
func test_a_run_from_before_the_oil_field_counts_it_from_its_facts() -> void:
	var defs := _defs(5)
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	var loaded := _as_version_12(defs, rules)
	assert_eq(loaded.oil_left(), 2, "5, a road of 2 and a search of 1")
	assert_true(loaded.lantern_burns())
	assert_true(loaded.lantern_lights_stop(), "the lantern left the window on load")
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(SearchStop.new(LANTERN))
	loaded = _as_version_12(defs, rules)
	assert_eq(loaded.oil_left(), 0)
	assert_true(loaded.lantern_burns(), "the last drop went out on load")
	Ride.take(rules, NEAR_FAR)
	loaded = _as_version_12(defs, rules)
	assert_false(loaded.lantern_burns())
	assert_false(loaded.lantern_lights_stop())


# The numbers changed since the save, or the file did: never more than full.
func test_a_loaded_lantern_never_holds_more_than_a_full_one() -> void:
	var defs := _defs(10)
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.state.oil = 99
	var loaded := RunRules.new(ContentFixture.db(defs), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(loaded.oil_left(), 10)


# REGRESSÃO — review of #92: what a search showed was judged by the light of now,
# so the time burning the last oil took the held find off the rope with no
# answer, and the old hold came back on a later visit.
func test_the_lantern_going_out_leaves_the_rope_held() -> void:
	var defs := _defs(4)
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).hook_hold_chance = 1.0
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.submit(PullHook.new(DARK_FIND, 1.0)))
	assert_eq(rules.held_find(), DARK_FIND)
	rules.submit(PassTime.new(60 * SECOND))
	assert_false(rules.lantern_burns())
	assert_eq(rules.held_find(), DARK_FIND, "the find left the rope as the light went")
	assert_true(Ride.take(rules, GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.HOOK_RELEASED, {"find": DARK_FIND}), 1)
	assert_eq(rules.held_by(), &"")


# What a search showed is hooked from memory in the dark, as a lightning's find
# is (docs/brainstorm.md, "O que dá para fisgar").
func test_what_was_seen_is_hooked_after_the_light_goes() -> void:
	var rules := _out(10)
	Ride.take(rules, GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(PutOutLantern.new())
	assert_has(rules.finds_to_hook(), DARK_FIND)
	assert_true(rules.submit(PullHook.new(DARK_FIND, 1.0)), "the throw was refused")


# REGRESSÃO — review of #92: a look made in the dark counted as the visit's
# search, so what it showed once the lantern was lit was never recorded as seen.
func test_a_blind_search_is_made_again_once_there_is_light() -> void:
	var defs := _defs(10)
	(ContentFixture.find(defs, PERISCOPE) as InvestigationDef).oil_cost = 0
	for stop: Resource in defs:
		if stop is StopDef:
			for entry: StopFindDef in (stop as StopDef).finds:
				entry.revealed_by.append(ContentFixture.find(defs, PERISCOPE) as InvestigationDef)
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, GATE_NEAR)
	rules.submit(PutOutLantern.new())
	assert_true(rules.search_serves(PERISCOPE))
	rules.submit(SearchStop.new(PERISCOPE))
	assert_eq(rules.state.facts.count(FactTypes.FIND_SEEN), 0)
	assert_false(rules.search_serves(PERISCOPE), "blind again")
	rules.submit(LightLantern.new())
	assert_eq(rules.finds_shown_by(PERISCOPE), [] as Array[StringName], "shown with no search that saw")
	assert_true(rules.search_serves(PERISCOPE))
	rules.submit(SearchStop.new(PERISCOPE))
	assert_gt(rules.state.facts.count(FactTypes.FIND_SEEN), 0)
	assert_false(rules.search_serves(PERISCOPE))


# Taken down and put out, it can be raised at the window again, which lights it;
# with no oil to light, once a visit is enough.
func test_a_lantern_taken_down_is_raised_again_while_it_lights() -> void:
	var rules := _out(10)
	Ride.take(rules, GATE_NEAR)
	assert_true(rules.search_serves(LANTERN))
	rules.submit(SearchStop.new(LANTERN))
	assert_false(rules.search_serves(LANTERN), "it hangs there already")
	rules.submit(TakeLanternDown.new())
	assert_true(rules.search_serves(LANTERN), "burning in the hand")
	rules.submit(PutOutLantern.new())
	assert_true(rules.search_serves(LANTERN), "out, with oil to light")
	rules.state.oil = 0
	assert_false(rules.search_serves(LANTERN), "with nothing left to light")


# REGRESSÃO — review of #92: a faster lantern than the one a run was saved with
# burned more points than it held, down to the mark of oil not counted yet.
func test_a_run_loaded_with_a_faster_lantern_never_burns_below_empty() -> void:
	var defs := _defs(10)
	var rules := _out(10)
	rules.state.oil = 1
	rules.state.oil_steps = 95
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).seconds_per_oil = 2.0
	rules = RunRules.new(ContentFixture.db(defs), rules.state)
	rules.submit(PassTime.new(1))
	assert_eq(rules.state.oil, 0)


func _as_version_12(defs: Array[Resource], rules: RunRules) -> RunRules:
	var data: Dictionary = str_to_var(RunSave.to_text(rules.state))
	data["save_version"] = 12
	for field: String in ["oil", "oil_steps", "lantern_lit", "lantern_at_window", "last_drop", "steps_out", "steps_dark"]:
		data["run"].erase(field)
	# No version before 17 says when a road was taken.
	data["run"]["facts"] = data["run"]["facts"].filter(func(fact: Dictionary) -> bool: return fact["type"] != String(FactTypes.ROAD_TAKEN))
	for fact: Dictionary in data["run"]["facts"]:
		(fact["args"] as Dictionary).erase("lit")
		(fact["args"] as Dictionary).erase("saw")
	var state := RunSave.from_text(var_to_str(data))
	assert_not_null(state)
	return RunRules.new(ContentFixture.db(defs), state) if state != null else ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)


# Out in the region, at its entry.
func _out(full: int) -> RunRules:
	var db := ContentFixture.db(_defs(full))
	assert_eq(db.errors, PackedStringArray())
	var rules := ContentFixture.start_at_the_door(db, SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	return rules


# A lantern of `full` that a road burns by 2, a search by 1 and 10 seconds by 1;
# a strain of 3 a road and 1 a minute, twice that in the dark. No lightning, so
# only the time's own effects repaint.
func _defs(full: int) -> Array[Resource]:
	var defs := ContentFixture.region_with_stop()
	var lantern := ContentFixture.find(defs, LANTERN) as InvestigationDef
	lantern.oil_cost = 1
	lantern.needs_light = true
	(ContentFixture.find(defs, PERISCOPE) as InvestigationDef).needs_light = true
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.lantern_oil = full
	balance.oil_per_length = 2
	balance.seconds_per_oil = 10.0
	balance.flame_low_from = 0.5
	balance.flame_dying_from = 0.8
	balance.strain_per_length = 3.0
	balance.strain_per_minute = 1.0
	balance.lightning_every_dry = 0.0
	balance.lightning_every_rain = 0.0
	balance.lightning_every_storm = 0.0
	var region := ContentFixture.find(defs, ContentFixture.REGION) as RegionDef
	region.dark_strain_factor = 2.0
	region.dark_knock_factor = 1.5
	return defs
