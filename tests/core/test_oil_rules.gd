# The lantern's oil in the core (card #57; docs/brainstorm.md, "Pressão"): each
# road burns its length, the way back too, and so does each lantern search at a
# stop; the refuge fills the lantern again. Without oil the periscope is blind
# and the lantern shows nothing at a stop, while the door goes on as before.
# The player reads the oil only from the flame. What the lit lantern burns by the
# time, the dark and the strain are in test_lantern_rules.gd (card #92).
# Left out on purpose: how the flame looks (tests/game/test_carriage_scene.gd)
# and the knocks that grow with the strain (tests/core/test_knock_rules.gd).
extends GutTest

const SEED := 20261217
const STOP := ContentFixture.STOP
const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const PLAIN := ContentFixture.FIND_PLAIN
const DARK := ContentFixture.FIND_DARK
const FLASH := ContentFixture.FIND_FLASH
const TOLD := ContentFixture.FIND_TOLD
const GATE_NEAR := ContentFixture.GATE_NEAR
const NEAR_FAR := ContentFixture.NEAR_FAR
const GATE_SIDE := ContentFixture.GATE_SIDE


func test_the_lantern_starts_full_and_each_road_burns_its_length_both_ways() -> void:
	var defs := _defs(10, 2)
	(ContentFixture.find(defs, NEAR_FAR) as RoadDef).length = 2
	var rules := _start(defs)
	assert_eq(rules.oil_left(), 10, "a full lantern at the refuge")
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.oil_left(), 10, "entering the region burns nothing")
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.oil_left(), 8)
	rules.submit(TravelRoad.new(NEAR_FAR))
	assert_eq(rules.oil_left(), 4, "a road of length 2")
	rules.submit(TravelRoad.new(NEAR_FAR))
	assert_eq(rules.oil_left(), 0, "the way back burns as much as the way out")


func test_only_the_lantern_search_burns_at_a_stop() -> void:
	var rules := _at_stop(_defs(10, 2))
	rules.submit(SearchStop.new(PERISCOPE))
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(rules.state.next_lightning))
	assert_eq(rules.oil_left(), 8, "the periscope or the lightning burned oil")
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.oil_left(), 7)
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.oil_left(), 6, "searching again with the lantern is another search")


func test_the_door_burns_no_oil() -> void:
	var defs := _defs(10, 2)
	defs.append(ContentFixture.visitor(&"visitor.knocker", 0.0))
	var rules := _start(defs)
	assert_true(rules.submit(Investigate.new(&"visitor.knocker", LANTERN)))
	assert_eq(rules.oil_left(), 10)


func test_the_refuge_fills_the_lantern() -> void:
	var rules := _at_stop(_defs(10, 2))
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.oil_left(), 5)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.oil_left(), 10)
	assert_eq(rules.expedition_strain(), 0)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_eq(rules.oil_left(), 8, "the next expedition burns from a full lantern")


func test_a_new_day_does_not_fill_the_lantern() -> void:
	var rules := _at_stop(_defs(10, 2))
	rules.submit(StartNextDay.new())
	assert_eq(rules.oil_left(), 8)


# Going on in the dark is going further still: the knocks of the roads (#94)
# read the strain, which the empty lantern does not stop.
func test_the_strain_counts_on_past_an_empty_lantern() -> void:
	var rules := _start(_defs(4, 2))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	for i: int in 3:
		rules.submit(TravelRoad.new(GATE_SIDE))
	assert_eq(rules.oil_left(), 0)
	assert_eq(rules.expedition_strain(), 8.0, "two lit roads of 2, and a dark one that counts double (card #92)")


# The oil of a run saved before it was a field is counted from the facts (card
# #92), and the strain of any run is.
func test_a_road_gone_from_the_catalog_still_counts_one_length() -> void:
	var defs := _defs(10, 2)
	var rules := _start(defs)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.state.facts.record(FactTypes.ROAD_TRAVELLED, 1, {"road": &"road.test.gone", "from": ContentFixture.GATE, "to": ContentFixture.GATE, "lit": FactTypes.LIT})
	assert_eq(rules.expedition_strain(), 2.0)
	assert_eq(_counted_again(defs, rules).oil_left(), 8)


func test_a_search_gone_from_the_catalog_burned_nothing() -> void:
	var defs := _defs(10, 2)
	var rules := _at_stop(defs)
	rules.state.facts.record(FactTypes.STOP_SEARCHED, 1, {"stop": STOP, "action": &"investigation.gone", "saw": FactTypes.SAW})
	assert_eq(_counted_again(defs, rules).oil_left(), 8)
	assert_true(rules.search_sees(&"investigation.gone"))


func test_the_flame_shrinks_as_the_oil_burns() -> void:
	var rules := _start(_defs(10, 1))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var flames: Array[StringName] = [rules.flame()]
	for i: int in 10:
		rules.submit(TravelRoad.new(GATE_SIDE))
		flames.append(rules.flame())
	var full := RunRules.FLAME_FULL
	var low := RunRules.FLAME_LOW
	var dying := RunRules.FLAME_DYING
	var out := RunRules.FLAME_OUT
	assert_eq(flames, [full, full, full, full, full, low, low, low, dying, dying, out] as Array[StringName])


# The periscope sees by the lantern's light, and the lightning needs none: in the
# dark only the flash shows the stop, and what lies in plain sight comes with it.
func test_without_oil_the_periscope_and_the_lantern_show_nothing_at_a_stop() -> void:
	var rules := _at_stop(_defs(2, 2))
	assert_false(rules.lantern_burns())
	for action: StringName in [PERISCOPE, LANTERN]:
		assert_true(rules.submit(SearchStop.new(action)), "%s refused in the dark" % action)
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	rules.submit(PassTime.new(rules.state.next_lightning - rules.state.time_of_day))
	assert_eq(rules.finds_shown_by(PERISCOPE), _ids([]))
	assert_eq(rules.finds_shown_by(LANTERN), _ids([]))
	assert_eq(rules.finds_shown_by_lightning(), _ids([FLASH]))
	assert_false(rules.lantern_lights_stop(), "a dead lantern lights the stop")
	assert_eq(_seen(rules), _ids([FLASH]))
	assert_eq(rules.finds_to_hook(), _ids([FLASH, PLAIN]))


func test_a_blind_periscope_gives_the_hook_nothing_in_plain_sight() -> void:
	var rules := _at_stop(_defs(2, 2))
	rules.submit(SearchStop.new(PERISCOPE))
	assert_eq(rules.finds_to_hook(), _ids([]))
	assert_false(rules.can_throw_hook())


# A lantern search that burns the last drop keeps the lantern burning at the
# window until the carriage leaves, and the periscope sees by it.
func test_the_last_drop_lights_the_stop_until_the_carriage_leaves() -> void:
	var rules := _at_stop(_defs(3, 2))
	assert_true(rules.lantern_burns())
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.oil_left(), 0)
	assert_true(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_DYING)
	assert_true(rules.lantern_lights_stop())
	assert_eq(rules.finds_shown_by(LANTERN), _ids([DARK, TOLD]))
	rules.submit(SearchStop.new(PERISCOPE))
	assert_eq(rules.finds_shown_by(PERISCOPE), _ids([PLAIN]))
	rules.submit(TravelRoad.new(GATE_NEAR))
	assert_false(rules.lantern_burns())
	assert_eq(rules.flame(), RunRules.FLAME_OUT)


# Decided by Leonardo on 17/12: only the stops go dark. At the door the lantern
# still makes the eyes shine, so the simulator's N and M hold.
func test_the_door_still_reveals_with_the_lantern_out() -> void:
	var defs := _defs(2, 2)
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).impostor_min_tells = 2
	defs.append(ContentFixture.visitor(&"visitor.knocker", 1.0))
	var rules := _at_stop(defs)
	# Knocking at the stop: the road left the prologue's knock behind (#94).
	Knocks.again(rules)
	assert_false(rules.lantern_burns())
	assert_true(rules.submit(Investigate.new(&"visitor.knocker", LANTERN)))
	assert_eq(rules.seen_tells(&"visitor.knocker"), _ids([ContentFixture.EYE_SHINE]))


func test_the_oil_comes_back_the_same_from_a_save() -> void:
	var defs := _defs(10, 2)
	var rules := _at_stop(defs)
	rules.submit(SearchStop.new(LANTERN))
	var loaded := RunRules.new(ContentFixture.db(defs), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(loaded.oil_left(), rules.oil_left())
	assert_eq(loaded.flame(), rules.flame())


# The stop of the fixture with the lantern and the periscope needing the light,
# a lantern search burning one, and a lantern of `full` that burns `per_length`
# on each length of road.
func _defs(full: int, per_length: int) -> Array[Resource]:
	var defs := ContentFixture.region_with_stop()
	var lantern := ContentFixture.find(defs, LANTERN) as InvestigationDef
	lantern.oil_cost = 1
	lantern.needs_light = true
	(ContentFixture.find(defs, PERISCOPE) as InvestigationDef).needs_light = true
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.lantern_oil = full
	balance.oil_per_length = per_length
	balance.flame_low_from = 0.5
	balance.flame_dying_from = 0.8
	return defs


func _start(defs: Array[Resource]) -> RunRules:
	var db := ContentFixture.db(defs)
	assert_eq(db.errors, PackedStringArray())
	return Knocks.everyone(ContentFixture.start_at_the_door(db, SEED))


func _at_stop(defs: Array[Resource]) -> RunRules:
	var rules := _start(defs)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(GATE_NEAR))
	return rules


# The same run with its oil counted from the facts, as one saved before the field.
func _counted_again(defs: Array[Resource], rules: RunRules) -> RunRules:
	rules.state.oil = RunState.OIL_NOT_COUNTED
	return RunRules.new(ContentFixture.db(defs), rules.state)


func _seen(rules: RunRules) -> Array[StringName]:
	var seen: Array[StringName] = []
	for fact: Fact in rules.state.facts.entries():
		if fact.type == FactTypes.FIND_SEEN:
			seen.append(StringName(fact.args["find"]))
	return seen


func _ids(ids: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(ids)
	return typed
