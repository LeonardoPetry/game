extends GutTest

const ROADS := [&"road.feira.gate_camp", &"road.feira.ferris_wheel_camp", &"road.feira.carousel_ferris_wheel"]
const PROPS := [&"find.page", &"find.rope", &"find.mask"]
const TRADE := &"choice.feira.page_oil"


func _wait_for_page(rules: RunRules) -> StringName:
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	var caller := rules.visitor_at_door()
	assert_ne(caller, &"")
	assert_not_null(rules.offered_prop(caller))
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])
	return caller


func _at_camp() -> RunRules:
	var rules := RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	Ride.take(rules, ROADS[0])
	return rules


# Card #156: the page somebody will bring is not seen lying there from the road.
func test_the_page_ahead_is_not_seen_from_the_road() -> void:
	var rules := RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &""
	rules.submit(TravelRoad.new(ROADS[0]))
	assert_eq(rules.stop_in_view(), &"stop.feira.camp")
	assert_does_not_have(rules.plain_finds_in_view(), PROPS[0])


func test_boarding_hands_over_the_page_once(on_step: bool = use_parameters([true, false])) -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	var answer: Command = LetClimb.new(caller) if on_step else OpenDoor.new(caller)
	rules.submit(answer)
	rules.submit(answer)
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(rules.state.facts.count(FactTypes.FIND_COLLECTED, {"find": PROPS[0]}), 1)
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])


func test_page_payment_checks_the_gap_caller_and_remaining_cargo() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	var pay := &"choice.feira.page_food"
	var item := {"find": "find.food", "stop": String(rules.current_stop()), "owner": ""}
	rules.state.cargo.append(item)
	assert_false(rules.submit(Choose.new(caller, pay)))
	rules.submit(Investigate.new(caller, RunRules.DOOR_GAP))
	assert_has(rules.choices_offered(caller), pay)
	assert_false(rules.submit(Choose.new(&"visitor.absent", pay)))
	rules.state.cargo.clear()
	assert_false(rules.submit(Choose.new(caller, pay)))
	rules.state.cargo.append(item)
	var oil := rules.oil_left()
	assert_true(rules.submit(Choose.new(caller, pay)))
	assert_eq(rules.oil_left(), oil)
	assert_false(rules.submit(Choose.new(caller, pay)))
	rules = RunRules.new(OldRing.content(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_true(rules.state.cargo.is_empty())
	assert_eq(rules.visitor_at_door(), &"")
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(rules.state.facts.count(FactTypes.ITEM_GIVEN), 1)
	Ride.take(rules, ROADS[0])
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.state.cargo.is_empty())


func test_camp_oil_goes_to_the_lantern_once_even_with_a_full_hold() -> void:
	var rules := _at_camp()
	assert_true(rules.submit(SearchStop.new(&"investigation.periscope")))
	var oil := &"find.lamp_oil"
	rules.state.oil = 1
	for slot: int in rules._content.balance().hold_capacity:
		rules.state.cargo.append({"find": "find.food", "stop": String(rules.current_stop()), "owner": ""})
	assert_true(rules.submit(PullHook.new(oil, 1.0)))
	if rules.held_by() != &"":
		assert_true(rules.submit(WindIn.new()))
	assert_false(rules.submit(PullHook.new(oil, 1.0)))
	assert_eq(rules.oil_left(), 3)
	assert_true(rules.state.incoming.is_empty())


func test_a_forced_entry_brings_the_page_inside() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	var visitor: VisitorInstance = rules.state.visitors[caller]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.patience_spent = 100
	rules.submit(Investigate.new(caller, RunRules.DOOR_GAP))
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(visitor.place, VisitorInstance.INSIDE)


func test_trade_needs_the_gap_and_enough_oil_and_survives_a_save() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	assert_does_not_have(rules.choices_offered(caller), TRADE)
	rules.submit(Investigate.new(caller, RunRules.DOOR_GAP))
	rules = RunRules.new(OldRing.content(), RunSave.from_text(RunSave.to_text(rules.state)))
	rules.state.oil = 1
	rules.submit(Choose.new(caller, TRADE))
	assert_false(rules.has_show_piece(&"page"))
	rules.state.oil = 3
	assert_has(rules.choices_offered(caller), TRADE)
	rules.submit(Choose.new(caller, TRADE))
	assert_eq(rules.oil_left(), 1)
	assert_true(rules.has_show_piece(&"page"))
	assert_eq(rules.visitor_at_door(), &"")
	assert_does_not_have(rules.finds_in_plain_sight(), PROPS[0])


func test_the_three_props_survive_a_save_after_each_catch(siege: StringName = use_parameters([&"stop.feira.camp", &"stop.feira.ferris_wheel", &"stop.feira.carousel", &"stop.feira.mask_theater"])) -> void:
	var db := OldRing.content()
	assert_eq(db.errors, PackedStringArray())
	var rules := RunRules.start(db, 17)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = siege
	for i: int in ROADS.size():
		assert_false(rules.show_complete())
		Ride.take(rules, ROADS[i])
		if rules.siege_active():
			# Leave the crowd behind, then return on the same road.
			Ride.take(rules, ROADS[i])
			Ride.take(rules, ROADS[i])
		if i == 0 and siege == &"stop.feira.camp":
			# Everybody was in the crowd. The page falls without a caller.
			rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
			assert_eq(rules.visitor_at_door(), &"")
			assert_has(rules.finds_in_plain_sight(), PROPS[0])
		elif i == 0:
			rules.submit(IgnoreVisitor.new(_wait_for_page(rules)))
			assert_has(rules.finds_in_plain_sight(), PROPS[0])
		rules.submit(SearchStop.new(&"investigation.lantern"))
		if PROPS[i] == &"find.mask":
			# The carousel stands in the light (card #175).
			rules.submit(PutOutLantern.new())
		assert_has(rules.finds_to_hook(), PROPS[i])
		rules.submit(PullHook.new(PROPS[i], 1.0))
		if rules.held_by() != &"":
			rules.submit(WindIn.new())
		assert_does_not_have(rules.finds_to_hook(), PROPS[i])
		rules = RunRules.new(db, RunSave.from_text(RunSave.to_text(rules.state)))
		assert_true(rules.has_show_piece(db.find(PROPS[i]).show_piece))
	assert_true(rules.show_complete())


# REGRESSÃO — card #212: the game told of the paper in the wind, and the hatch stayed
# shut until some search was made.
func test_a_page_from_the_hook_brings_the_first_meal_without_a_passenger() -> void:
	var rules := _at_camp()
	rules.submit(IgnoreVisitor.new(_wait_for_page(rules)))
	assert_true(rules.submit(PullHook.new(PROPS[0], 1.0)))
	if rules.held_by() != &"":
		assert_true(rules.submit(WindIn.new()))
	assert_true(rules.has_show_piece(&"page"))
	Ride.take(rules, ROADS[0])
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.at_fire().is_empty())
	assert_eq(rules.hunger.args["place"], "camp")
	assert_true(rules.submit(FeedCarriage.new("1", "keepsake")))
	assert_true(rules.has_show_piece(&"page"))
	assert_true(rules.state.cargo.is_empty())


func test_the_page_left_behind_can_be_hooked_with_no_search() -> void:
	var rules := _at_camp()
	var caller := _wait_for_page(rules)
	assert_does_not_have(rules.finds_to_hook(), PROPS[0], "it is still with who brought it")
	rules.submit(IgnoreVisitor.new(caller))
	assert_eq(rules.finds_to_hook(), rules.finds_in_plain_sight(), "a throw at what lies in sight comes back empty")
	assert_has(rules.finds_to_hook(), PROPS[0])
	assert_true(rules.can_throw_hook())
	rules.submit(PutOutLantern.new())
	assert_eq(rules.finds_to_hook(), [PROPS[0]] as Array[StringName], "the dark shows the rest")


func test_losing_a_prop_does_not_remove_it_from_the_only_stop_that_has_it() -> void:
	var rules := _at_camp()
	rules.submit(IgnoreVisitor.new(_wait_for_page(rules)))
	rules.submit(SearchStop.new(&"investigation.lantern"))
	rules.state.facts.record(FactTypes.FIND_LOST, 1, {"stop": rules.current_stop(), "find": PROPS[0]})
	assert_has(rules.finds_to_hook(), PROPS[0])
	assert_false(rules.has_show_piece(&"page"))


func _at_wheel() -> RunRules:
	var rules := _at_camp()
	# Somebody already came to the door: no road owes the first knock.
	rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.mother"})
	Ride.take(rules, ROADS[1])
	rules.state.next_knock = RunState.NO_KNOCK
	rules.state.next_lightning = RunState.NO_LIGHTNING
	rules.state.pursuit.come(700)
	return rules


func test_waiting_for_the_flash_costs_distance_even_in_dry_weather() -> void:
	var rules := _at_wheel()
	var risk := rules.hold_chance()
	rules.submit(SearchStop.new(&"investigation.periscope"))
	assert_does_not_have(rules.finds_to_hook(), PROPS[1])
	rules.submit(PassTime.new(70))
	assert_false(rules.lightning_lit_this_visit())
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(59))
	assert_false(rules.lightning_lit_this_visit())
	rules = RunRules.new(OldRing.content(), RunSave.from_text(RunSave.to_text(rules.state)))
	rules.submit(PassTime.new(21))
	assert_eq(rules.state.facts.count(FactTypes.LIGHTNING_STRUCK, {"stop": &"stop.feira.ferris_wheel"}), 1)
	assert_eq(rules.state.pursuit.distance, 700 - 150, "the wait did not cost distance")
	assert_eq(rules.hold_chance(), risk, "his nearness weighs on the hook")
	assert_has(rules.finds_to_hook(), PROPS[1])
	rules.submit(PullHook.new(PROPS[1], 1.0))
	if rules.held_by() != &"":
		rules.submit(WindIn.new())
	assert_true(rules.has_show_piece(&"rope"))


func test_lantern_reveals_the_rope_immediately_for_oil() -> void:
	var rules := _at_wheel()
	var oil := rules.oil_left()
	rules.submit(SearchStop.new(&"investigation.lantern"))
	assert_eq(rules.oil_left(), oil - 1)
	assert_has(rules.finds_to_hook(), PROPS[1])
	assert_eq(rules.state.pursuit.distance, 700)


# Card #160: what waiting at the wheel costs is his distance, up to someone of the
# carriage's, and the hook's chance stays the stop's own to his last step.
func test_waiting_at_the_wheel_leaves_the_hook_as_it_was() -> void:
	var rules := _at_wheel()
	rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": &"region.feira"})
	var risk := rules.hold_chance()
	for step: int in 700:
		assert_eq(rules.hold_chance(), risk)
		rules.submit(PassTime.new(1))
	assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_REACHED), 1)


# The wheel calls nobody by itself: he comes when the expedition brings him.
func test_the_wheel_does_not_bring_him() -> void:
	var rules := _at_camp()
	Ride.take(rules, ROADS[1])
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAY)


# He keeps his distance when he was already behind the carriage.
func test_arriving_at_the_wheel_pursued_does_not_bring_him_nearer() -> void:
	var rules := _at_camp()
	rules.state.pursuit.come(1800)
	Ride.take(rules, ROADS[1])
	assert_eq(rules.state.pursuit.distance, 1800 - 450)


func test_a_natural_flash_replaces_the_guaranteed_one() -> void:
	var rules := _at_wheel()
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	rules.state.next_lightning = rules.state.time_of_day + 10
	rules.submit(PassTime.new(10))
	assert_has(rules.finds_to_hook(), PROPS[1])
	rules.state.next_lightning = RunState.NO_LIGHTNING
	rules.submit(PassTime.new(60))
	assert_eq(rules.state.facts.count(FactTypes.LIGHTNING_STRUCK, {"stop": &"stop.feira.ferris_wheel"}), 1)


func test_leaving_the_wheel_gives_a_lead_and_resets_the_wait() -> void:
	var rules := _at_wheel()
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(40))
	rules.submit(LeavePost.new())
	rules.submit(TravelRoad.new(ROADS[1]))
	assert_eq(rules.state.pursuit.distance, 700 - 40 + 200)
	Ride.arrive(rules)
	Ride.take(rules, ROADS[1])
	assert_eq(rules.state.watching_steps, 0)


func test_the_crowd_stops_the_applause_and_hides_the_rope() -> void:
	var rules := _at_camp()
	rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.ferris_wheel"
	Ride.take(rules, ROADS[1])
	rules.state.next_lightning = RunState.NO_LIGHTNING
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(70))
	assert_true(rules.siege_active())
	assert_eq(rules.state.pursuit.phase, Pursuit.AWAY, "he came in the middle of the crowd")
	assert_lt(rules.ringmaster_proximity(), 0.0)
	assert_false(rules.lightning_lit_this_visit())
