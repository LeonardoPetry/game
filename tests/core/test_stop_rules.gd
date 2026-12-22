# The stops in the core (card #55; docs/brainstorm.md, "Paradas"): what lies at
# each stop is drawn with the region's world, a rumor about it decides the find
# it speaks of, and searching with the periscope or the lantern records what the
# player saw, and so does a lightning that falls while the player looks (card
# #90).
# Left out on purpose: taking a find (#56) and the oil a search costs (#57),
# tested in test_hook_rules.gd and test_oil_rules.gd; how a stop looks
# (tests/game/test_stop_scene.gd).
extends GutTest

const SEED := 20261217
const STOP := ContentFixture.STOP
const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const PLAIN := ContentFixture.FIND_PLAIN
const DARK := ContentFixture.FIND_DARK
const FLASH := ContentFixture.FIND_FLASH
const TOLD := ContentFixture.FIND_TOLD
const KNOCKER := &"visitor.knocker"


func test_only_a_point_with_a_stop_is_one() -> void:
	var rules := _start()
	assert_eq(rules.current_stop(), &"", "a stop at the refuge")
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.current_stop(), &"", "a stop at the gate")
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(rules.current_stop(), STOP)


func test_arriving_at_a_stop_checks_its_rules_and_the_gate_does_not() -> void:
	var defs := ContentFixture.region_with_stop()
	var always := ContentFixture.fact_count(FactTypes.REGION_ENTERED)
	defs.append(ContentFixture.rule(&"rule.arrived", Checkpoints.STOP_ARRIVE, always))
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED), 0, "the gate is no stop")
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED), 1)
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_eq(rules.state.facts.count(FactTypes.RULE_FIRED), 1, "leaving the stop fired its rules")


func test_only_what_lies_in_plain_sight_shows_before_searching() -> void:
	var rules := _at_stop()
	assert_eq(rules.finds_in_plain_sight(), _ids([PLAIN]))
	for action: StringName in [LANTERN, PERISCOPE]:
		assert_eq(rules.finds_shown_by(action), _ids([]), "%s shows before it is used" % action)
	assert_eq(rules.finds_shown_by_lightning(), _ids([]), "the flash shows before it falls")


# The absent find and the one of the false rumor are never handed to the screen.
func test_each_search_shows_and_records_only_what_it_reveals() -> void:
	var rules := _at_stop()
	assert_true(rules.submit(SearchStop.new(LANTERN)))
	assert_eq(rules.finds_shown_by(LANTERN), _ids([DARK, TOLD]))
	assert_eq(rules.finds_shown_by_lightning(), _ids([]))
	assert_eq(rules.state.facts.count(FactTypes.STOP_SEARCHED, {"stop": STOP, "action": LANTERN}), 1)
	assert_eq(_seen(rules), _ids([DARK, TOLD]))
	_flash(rules)
	rules.submit(LeavePost.new())
	rules.submit(SearchStop.new(PERISCOPE))
	assert_eq(_seen(rules), _ids([DARK, TOLD, FLASH, PLAIN]))


func test_a_find_is_recorded_as_seen_once_in_the_run() -> void:
	var rules := _at_stop()
	_flash(rules)
	_flash(rules)
	assert_eq(rules.state.facts.count(FactTypes.LIGHTNING_STRUCK, {"stop": STOP}), 2)
	assert_eq(rules.state.facts.count(FactTypes.FIND_SEEN), 1)


# Card #90: the lightning is the weather, never a search. Its flash shows the
# stop to whoever looks at it, from the window or through the periscope.
func test_the_lightning_shows_the_stop_from_the_window_and_the_periscope() -> void:
	for post: StringName in [RunState.POST_WINDOW, RunState.POST_PERISCOPE]:
		var rules := _at_stop()
		_flash(rules, post)
		assert_true(rules.lightning_lit_this_visit(), "%s" % post)
		assert_eq(rules.finds_shown_by_lightning(), _ids([FLASH]), "%s" % post)
		assert_eq(_seen(rules), _ids([FLASH]), "%s" % post)
		assert_eq(rules.state.facts.count(FactTypes.STOP_SEARCHED), 0, "the lightning searched the stop")


func test_the_lightning_shows_nothing_to_whoever_looks_elsewhere() -> void:
	for post: StringName in [RunState.WALKING, RunState.POST_HATCH, RunState.POST_DOOR]:
		var rules := _at_stop()
		_flash(rules, post)
		assert_eq(rules.state.facts.count(FactTypes.LIGHTNING_STRUCK, {"stop": &""}), 1, "%s" % post)
		assert_false(rules.lightning_lit_this_visit(), "%s" % post)
		assert_eq(rules.finds_shown_by_lightning(), _ids([]), "%s" % post)
		assert_eq(_seen(rules), _ids([]), "%s" % post)


# A knock interrupts the stop (docs/arquitetura.md, 7): the periscope looks at
# the visitor then.
func test_the_lightning_shows_nothing_of_the_stop_while_someone_knocks() -> void:
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED))
	_go_to_stop(rules)
	# Someone knocks at the stop: the road left the prologue's knock behind (#94).
	Knocks.again(rules)
	_flash(rules, RunState.POST_PERISCOPE)
	assert_false(rules.lightning_lit_this_visit())
	assert_eq(_seen(rules), _ids([]))


# The flash goes, but what it showed stays shown for the visit, so the hook
# can be thrown at it in the dark, from memory.
func test_what_the_lightning_showed_lasts_until_the_carriage_leaves() -> void:
	var rules := _at_stop()
	_flash(rules)
	rules.submit(PassTime.new(1))
	assert_eq(rules.finds_shown_by_lightning(), _ids([FLASH]))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_false(rules.lightning_lit_this_visit(), "the last visit's flash still showed")
	assert_eq(rules.finds_shown_by_lightning(), _ids([]))


# The lantern goes back down when the carriage leaves: the next visit starts in
# the dark again, though what was seen stays seen.
func test_a_search_lasts_until_the_carriage_leaves() -> void:
	var rules := _at_stop()
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.searched_this_visit(LANTERN))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_false(rules.searched_this_visit(LANTERN), "away from the stop")
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_false(rules.searched_this_visit(LANTERN), "back at the stop")
	assert_eq(rules.finds_shown_by(LANTERN), _ids([]))
	assert_eq(_seen(rules), _ids([DARK, TOLD]))


func test_searching_away_from_a_stop_is_refused() -> void:
	var rules := _start()
	assert_false(rules.submit(SearchStop.new(LANTERN)))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	assert_false(rules.submit(SearchStop.new(LANTERN)))
	assert_eq(rules.state.facts.count(FactTypes.STOP_SEARCHED), 0)


func test_only_the_actions_that_search_a_stop_do() -> void:
	var rules := _at_stop()
	assert_false(rules.submit(SearchStop.new(ContentFixture.ASK)), "asking searched the stop")
	assert_false(rules.submit(SearchStop.new(&"investigation.nothing")))
	assert_eq(rules.state.facts.count(FactTypes.STOP_SEARCHED), 0)


# The door interrupts any step of the expedition (docs/arquitetura.md, 7).
func test_a_knock_interrupts_the_search() -> void:
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED))
	_go_to_stop(rules)
	# Someone knocks at the stop: the road left the prologue's knock behind (#94).
	Knocks.again(rules)
	assert_false(rules.can_search_stop())
	assert_false(rules.submit(SearchStop.new(LANTERN)), "the search went on over the knocking")
	rules.submit(HoldDoor.new(KNOCKER))
	assert_true(rules.can_search_stop())
	assert_true(rules.submit(SearchStop.new(LANTERN)))


# Section 6: what a point holds never depends on the order of the visits. It is
# there from the moment the carriage enters, before the stop is reached.
func test_the_finds_are_drawn_on_entering_the_region() -> void:
	var rules := _start()
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var drawn := rules.state.regions[ContentFixture.REGION].finds
	assert_eq(drawn.keys(), [STOP])
	assert_true(drawn[STOP][DARK])
	assert_false(drawn[STOP][ContentFixture.FIND_ABSENT])


func test_a_rumor_decides_the_find_it_speaks_of() -> void:
	var drawn := _at_stop().state.regions[ContentFixture.REGION].finds
	assert_true(drawn[STOP][TOLD], "a true rumor put nothing there")
	assert_false(drawn[STOP][ContentFixture.FIND_LIED], "a false rumor told the truth")


func test_the_same_seed_draws_the_same_finds_and_seeds_differ() -> void:
	var defs := ContentFixture.region_with_stop()
	for entry: StopFindDef in (ContentFixture.find(defs, STOP) as StopDef).finds:
		entry.chance = 0.5
	var db := ContentFixture.db(defs)
	var different := {}
	for run_seed: int in 20:
		var first := _drawn(db, run_seed)
		assert_eq(_drawn(db, run_seed), first)
		different[str(first)] = true
	assert_gt(different.size(), 5, "every seed draws the same stop")


# A find the content added after the world was drawn gets what a new run would,
# and the ones already drawn stay (as the rumors do since #54).
func test_a_find_added_later_is_drawn_and_the_others_stay() -> void:
	var db := ContentFixture.db(ContentFixture.region_with_stop())
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(db, SEED))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var finds: Dictionary = rules.state.regions[ContentFixture.REGION].finds[STOP]
	finds.erase(DARK)
	finds[PLAIN] = false
	var again := RunRules.new(db, RunState.from_dict(rules.state.to_dict()))
	var after: Dictionary = again.state.regions[ContentFixture.REGION].finds[STOP]
	assert_true(after[DARK], "the missing find was not drawn")
	assert_false(after[PLAIN], "a find already drawn changed")


# REGRESSÃO — review of #55, block 1: a rumor the content added about a find the
# run had already drawn took a truth of its own, so a true rumor led to nothing.
func test_a_rumor_added_later_tells_what_was_already_drawn() -> void:
	var db := ContentFixture.db(ContentFixture.region_with_stop())
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(db, SEED))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var world := rules.state.regions[ContentFixture.REGION]
	world.rumor_truths.erase(ContentFixture.RUMOR_NEAR)
	world.rumor_truths.erase(ContentFixture.RUMOR_NEAR_LIE)
	world.finds[STOP][TOLD] = false
	world.finds[STOP][ContentFixture.FIND_LIED] = true
	var after := RunRules.new(db, RunState.from_dict(rules.state.to_dict())).state.regions[ContentFixture.REGION]
	assert_false(after.rumor_truths[ContentFixture.RUMOR_NEAR], "a true rumor leads to nothing")
	assert_true(after.rumor_truths[ContentFixture.RUMOR_NEAR_LIE], "a false rumor turns out right")
	assert_false(after.finds[STOP][TOLD])


# A run saved at a stop the content has since taken away still loads and leaves.
func test_a_stop_gone_from_the_catalog_is_no_stop() -> void:
	var rules := _at_stop()
	var without := RunRules.new(ContentFixture.db(ContentFixture.region()), RunState.from_dict(rules.state.to_dict()))
	assert_eq(without.current_stop(), &"")
	assert_eq(without.finds_in_plain_sight(), _ids([]))
	assert_false(without.submit(SearchStop.new(LANTERN)))


func _start() -> RunRules:
	var db := ContentFixture.db(ContentFixture.region_with_stop())
	assert_eq(db.errors, PackedStringArray())
	return Knocks.everyone(ContentFixture.start_at_the_door(db, SEED))


func _at_stop() -> RunRules:
	var rules := _start()
	_go_to_stop(rules)
	return rules


func _go_to_stop(rules: RunRules) -> void:
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))


# A lightning falls while the player stands at this post.
func _flash(rules: RunRules, post: StringName = RunState.POST_WINDOW) -> void:
	if rules.state.post != post:
		rules.submit(LeavePost.new())
		if post != RunState.WALKING:
			rules.submit(EnterPost.new(post))
	rules.submit(PassTime.new(rules.state.next_lightning - rules.state.time_of_day))


func _drawn(db: ContentDB, run_seed: int) -> Dictionary:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(db, run_seed))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	return rules.state.regions[ContentFixture.REGION].finds


func _seen(rules: RunRules) -> Array[StringName]:
	var seen: Array[StringName] = []
	for fact: Fact in rules.state.facts.entries():
		if fact.type == FactTypes.FIND_SEEN:
			assert_eq(StringName(fact.args["stop"]), STOP)
			seen.append(StringName(fact.args["find"]))
	return seen


func _ids(ids: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(ids)
	return typed
