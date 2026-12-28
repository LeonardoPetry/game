# The maps of the three expeditions (card #167; docs/run.md, section 3): forward only, what
# is left behind stays behind, the siege on the dangerous way of the second (card #176) and
# a piece of the show found again before the carousel (card #171). On the game's own maps:
# that no way through them leaves the run with nowhere to go is what these tests are for.
extends GutTest

const FEIRA := &"region.feira"
const PIECES: Array[StringName] = [&"page", &"rope", &"mask"]
const FIRST_WAYS: Array[StringName] = [&"road.feira.to_people", &"road.feira.to_wreck"]


# Each way through an expedition, from the gate back to the gate, as its roads.
# The last one ends at the theater (card #179): the road on is only for a run with a piece missing.
func test_every_way_through_each_expedition_comes_back_or_ends_at_the_theater() -> void:
	var expected := [2, 6, 2]
	for trip: int in [1, 2, 3]:
		var ways := _ways(trip)
		assert_eq(ways.size(), expected[trip - 1], "expedition %d: %s" % [trip, ways])
		for way: Array in ways:
			var rules := _at_trip(trip)
			assert_false(rules.can_return_to_refuge(), "it has gone nowhere yet")
			for road: StringName in way:
				_catch_the_pieces(rules)
				if rules.show_holds_the_carriage():
					break
				assert_true(Ride.take(rules, road), "%s, in %s" % [road, way])
				_answer_whoever_comes(rules)
			if trip == 3:
				assert_eq(rules.current_stop(), &"stop.feira.mask_theater", "%s" % [way])
				assert_eq(rules.piece_to_set(), &"mask")
				assert_eq(_offered(rules), [] as Array[StringName])
				assert_false(rules.can_return_to_refuge())
				continue
			assert_true(rules.can_return_to_refuge(), "%s ends away from the gate" % [way])
			assert_eq(_offered(rules), [] as Array[StringName], "out again by the gate")
			assert_true(rules.submit(ReturnToRefuge.new()))


# Whatever was left behind in the first two, all three pieces are had at the theater.
func test_no_way_reaches_the_theater_without_a_piece() -> void:
	for way: Array in _ways(3):
		for missing: Array in [[], [&"page"], [&"rope"], [&"page", &"rope"]]:
			var rules := _at_trip(3, missing)
			for road: StringName in way:
				if rules.stop_in_view() == &"stop.feira.mask_theater":
					for piece: StringName in PIECES:
						assert_true(rules.has_show_piece(piece), "%s without the %s, by %s" % [missing, piece, way])
				if rules.piece_holds_the_carriage():
					assert_eq(_offered(rules), [] as Array[StringName])
					assert_false(rules.submit(TravelRoad.new(road)), "it left a piece behind")
				_catch_the_pieces(rules)
				if rules.show_holds_the_carriage():
					break
				assert_true(Ride.take(rules, road))
				_answer_whoever_comes(rules)
			assert_true(rules.show_holds_the_carriage(), "%s without %s" % [way, missing])


# The rope waits at the wheel in the second; before the third no other stop has a piece twice.
func test_a_piece_comes_back_only_in_the_third() -> void:
	for road: StringName in FIRST_WAYS:
		var second := _at_trip(2, [&"page"])
		Ride.take(second, road)
		assert_false(_pieces_here(second).has(&"rope"))
		assert_false(second.piece_holds_the_carriage())
		var third := _at_trip(3, [&"rope"])
		Ride.take(third, road)
		assert_eq(_pieces_here(third), [&"rope"] as Array[StringName])
		assert_true(third.piece_holds_the_carriage())


func test_only_forward_and_by_one_side() -> void:
	var rules := _at_trip(1)
	assert_eq(_offered(rules), FIRST_WAYS)
	assert_eq(rules.roads_left_behind(FEIRA), [] as Array[StringName])
	assert_true(rules.submit(TravelRoad.new(&"road.feira.to_wreck")))
	assert_eq(_offered(rules), [] as Array[StringName], "on the road")
	assert_eq(rules.roads_left_behind(FEIRA), [&"road.feira.people_camp", &"road.feira.to_people"] as Array[StringName])
	Ride.arrive(rules)
	_answer_whoever_comes(rules)
	assert_eq(_offered(rules), [&"road.feira.wreck_camp"] as Array[StringName])
	assert_eq(rules.roads_taken(FEIRA), [&"road.feira.to_wreck"] as Array[StringName])
	for refused: StringName in [&"road.feira.to_wreck", &"road.feira.to_people", &"road.feira.wreck_turnoff", &"road.feira.gate_camp"]:
		assert_false(rules.submit(TravelRoad.new(refused)), refused)
	assert_false(rules.submit(ReturnToRefuge.new()), "from the middle of the way")


# The sheet at the refuge is the next expedition's, whole and with nothing struck out.
func test_at_the_refuge_the_map_is_the_next_one() -> void:
	var rules := _at_trip(1)
	assert_eq(rules.map_shown(FEIRA).id, &"map.feira.first")
	_ride_through(rules)
	assert_eq(rules.map_shown(FEIRA).id, &"map.feira.second")
	assert_eq(rules.roads_taken(FEIRA), [] as Array[StringName])
	assert_eq(rules.roads_left_behind(FEIRA), [] as Array[StringName])
	assert_eq(rules.revealed_nodes(FEIRA).size(), 7)
	assert_eq(rules.known_roads(FEIRA).size(), 10)


# Card #176: never in the first expedition, in the second only by the camp, once.
func test_the_siege_waits_on_the_dangerous_way_of_the_second() -> void:
	for trip: int in [1, 2, 3]:
		for way: Array in _ways(trip):
			var rules := _at_trip(trip)
			for road: StringName in way:
				_catch_the_pieces(rules)
				Ride.take(rules, road)
				_answer_whoever_comes(rules)
			assert_eq(rules.state.facts.count(FactTypes.SIEGE_BEGAN), 1 if way.has(&"road.feira.fork_camp") else 0, "expedition %d by %s" % [trip, way])


func test_the_way_of_the_people_always_brings_someone() -> void:
	var by_wreck := {}
	for run_seed: int in range(1, 13):
		for road: StringName in FIRST_WAYS:
			var rules := _at_trip(2, [], run_seed)
			# Past the first knock of the run, which is sure on any road (card #134).
			rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.mother"})
			Ride.take(rules, road)
			var knocks := rules.state.next_knock != RunState.NO_KNOCK
			if road == &"road.feira.to_people":
				assert_true(knocks, "seed %d" % run_seed)
			else:
				by_wreck[knocks] = true
	assert_eq(by_wreck.size(), 2, "the other way is by chance")


# The carriage that waits for a piece always lets the hook reach it: with no oil no search
# would show it, and the run would end there.
func test_what_holds_the_carriage_is_in_reach_with_no_oil() -> void:
	for road: StringName in FIRST_WAYS:
		var rules := _at_trip(3, [&"page", &"rope"])
		Ride.take(rules, road)
		_answer_whoever_comes(rules)
		rules.state.oil = 0
		rules.state.last_drop = false
		assert_false(rules.lantern_burns())
		for find: StringName in [&"find.page", &"find.rope"]:
			assert_true(rules.piece_holds_the_carriage())
			assert_has(rules.finds_to_hook(), find)
			var tries := 0
			while rules.held_find() != find and tries < 5:
				rules.submit(PullHook.new(find, 1.0))
				tries += 1
			assert_true(rules.submit(WindIn.new()), "%s by %s" % [find, road])
		assert_false(rules.piece_holds_the_carriage())
		_answer_whoever_comes(rules)
		assert_true(Ride.take(rules, _offered(rules)[0]))
		_answer_whoever_comes(rules)
		assert_true(rules.piece_holds_the_carriage(), "the mask")
		assert_has(rules.finds_to_hook(), &"find.mask")


# A run saved with the hook gone, from before these maps, is let go.
func test_with_no_hook_nothing_holds_the_carriage() -> void:
	var rules := _at_trip(3, [&"rope"])
	Ride.take(rules, &"road.feira.to_wreck")
	_answer_whoever_comes(rules)
	rules.state.facts.record(FactTypes.HOOK_LOST, 1, {"stop": rules.current_stop()})
	assert_false(rules.piece_holds_the_carriage())
	assert_eq(_offered(rules), [&"road.feira.wreck_carousel"] as Array[StringName])


# The stretch to the crossroads is the start of the next road: it burns no oil, brings
# nobody and shakes nobody off, or each choice would cost two roads.
func test_the_stretch_to_the_crossroads_costs_nothing() -> void:
	for run_seed: int in range(1, 13):
		var rules := _at_trip(2, [], run_seed)
		Ride.take(rules, &"road.feira.to_wreck")
		_answer_whoever_comes(rules)
		rules.state.visitors[&"visitor.mother"].place = VisitorInstance.ON_STEP
		rules.state.lantern_lit = true
		rules.state.oil = 10
		rules.state.oil_steps = 0
		var strain := rules.expedition_strain()
		Ride.take(rules, &"road.feira.wreck_turnoff")
		assert_eq(_offered(rules), [&"road.feira.turnoff_back", &"road.feira.turnoff_fork"] as Array[StringName])
		assert_true(rules.submit(TravelRoad.new(&"road.feira.turnoff_fork")))
		assert_eq(rules.state.oil, 10)
		Ride.arrive(rules)
		assert_eq(rules.stop_in_view(), &"")
		assert_eq(rules.state.next_knock, RunState.NO_KNOCK, "seed %d" % run_seed)
		assert_eq(rules.state.visitors[&"visitor.mother"].place, VisitorInstance.ON_STEP)
		assert_lt(rules.expedition_strain() - strain, 0.5)
		assert_eq(_offered(rules), [&"road.feira.fork_camp", &"road.feira.fork_wheel"] as Array[StringName])


# Whoever was about to knock is not shaken off by the stretch: they knock at the crossroads.
func test_who_was_coming_knocks_at_the_crossroads() -> void:
	var rules := _at_trip(2)
	Ride.take(rules, &"road.feira.to_people")
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)
	var before := rules.state.facts.count(FactTypes.VISITOR_KNOCKED)
	rules.state.pursuit.come(40 * PassTime.STEPS_PER_SECOND)
	var behind := rules.state.pursuit.distance
	assert_true(rules.submit(TravelRoad.new(&"road.feira.people_turnoff")))
	assert_lte(rules.state.pursuit.distance, behind)
	Ride.arrive(rules)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), before)
	rules.submit(PassTime.new(60 * PassTime.STEPS_PER_SECOND))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), before + 1)


# With nothing to bring the piece back, the hook lost would hold the carriage for good.
func test_the_hook_is_not_lost_in_the_last_expedition() -> void:
	for trip: int in [2, 3]:
		var rules := _at_trip(trip, [&"rope"])
		Ride.take(rules, &"road.feira.to_wreck")
		rules.state.facts.record(FactTypes.HAND_HURT, 1, {"stop": rules.current_stop()})
		rules._lose_to_the_rope(rules.current_stop())
		assert_eq(rules.state.facts.count(FactTypes.HOOK_LOST), 0 if trip == 3 else 1)
		# And by the yank that takes the hook itself.
		rules = _at_trip(trip, [&"rope"])
		Ride.take(rules, &"road.feira.to_wreck")
		_answer_whoever_comes(rules)
		rules.state.lantern_lit = true
		rules.submit(SearchStop.new(&"investigation.periscope"))
		var balance := rules._content.balance().duplicate() as BalanceDef
		balance.hook_hold_chance = 1.0
		balance.hook_follow_share = 0.0
		balance.hook_lost_share = 1.0
		rules._content._balance = balance
		assert_true(rules.submit(PullHook.new(rules.finds_to_hook()[0], 1.0)))
		assert_true(rules.submit(YankRope.new()))
		assert_eq(rules.state.facts.count(FactTypes.HOOK_LOST), 0 if trip == 3 else 1)


# A run saved on the ring, before these maps: at a point this expedition's map lacks, or on
# a road no map has any more, it can always go home.
func test_a_run_saved_on_the_ring_goes_home() -> void:
	var rules := RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(FEIRA))
	rules.submit(TravelRoad.new(&"road.feira.gate_mask_theater"))
	var back := RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_true(back.on_road())
	assert_false(back.can_return_to_refuge())
	Ride.arrive(back)
	assert_eq(_offered(back), [] as Array[StringName])
	assert_true(back.submit(ReturnToRefuge.new()))
	# At one its map has, the ways ahead are the new ones.
	rules = RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(FEIRA))
	rules.state.regions[FEIRA].siege_stop = &"stop.feira.carousel"
	Ride.take(rules, &"road.feira.gate_camp")
	back = RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(_offered(back), [&"road.feira.camp_gate"] as Array[StringName])
	# Back at one it had already left, no road is offered, so home it goes.
	Ride.take(rules, &"road.feira.ferris_wheel_camp")
	Ride.take(rules, &"road.feira.ferris_wheel_camp")
	assert_eq(rules.carriage_node(), &"map_node.feira.camp")
	back = RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(_offered(back), [] as Array[StringName])
	assert_true(back.submit(ReturnToRefuge.new()))


func test_the_way_taken_comes_back_from_the_save() -> void:
	var rules := _at_trip(2)
	Ride.take(rules, &"road.feira.to_people")
	var back := RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(back.roads_left_behind(FEIRA), rules.roads_left_behind(FEIRA))
	assert_true(back.roads_left_behind(FEIRA).has(&"road.feira.wreck_turnoff"))
	assert_eq(_offered(back), [&"road.feira.people_turnoff"] as Array[StringName])


# Card #168: the left rope takes the road the left window shows, on every way through the
# three maps, and never one the map would refuse.
func test_the_ropes_take_what_their_windows_show() -> void:
	var choices := 0
	for trip: int in [1, 2, 3]:
		for way: Array in _ways(trip):
			var rules := _at_trip(trip)
			for road: StringName in way:
				_catch_the_pieces(rules)
				if rules.show_holds_the_carriage():
					break
				var sides := rules.crossroads_at(rules.carriage_node())
				var ropes := [rules.way_by(true), rules.way_by(false)]
				if sides.is_empty():
					assert_eq(ropes, [road, road], "one way ahead: either rope")
				else:
					choices += 1
					assert_eq(ropes, sides)
					assert_ne(sides[0], sides[1])
					assert_has(sides, road)
					assert_eq(rules.stop_in_view(), &"", "a stop takes the window of a choice")
				assert_true(rules.submit(TravelRoad.new(road)))
				assert_eq([rules.way_by(true), rules.way_by(false)], [&"", &""], "a second pull, on the way")
				Ride.arrive(rules)
				_answer_whoever_comes(rules)
			assert_eq([rules.way_by(true), rules.way_by(false)], [&"", &""], "out again by the gate, or on from the theater")
			if rules.show_holds_the_carriage():
				continue
			assert_eq(rules.crossroads_at(rules.carriage_node()), [] as Array[StringName], "the gate at the end is no choice")
	assert_gt(choices, 10)


# The core holds the carriage by the piece not caught, by the ropes too.
func test_no_rope_leaves_the_piece_behind() -> void:
	var rules := _at_trip(3, [&"rope"])
	Ride.take(rules, &"road.feira.to_wreck")
	_answer_whoever_comes(rules)
	assert_true(rules.piece_holds_the_carriage())
	assert_eq([rules.way_by(true), rules.way_by(false)], [&"", &""])


func test_the_sides_come_back_from_the_save() -> void:
	var rules := _at_trip(2)
	Ride.take(rules, &"road.feira.to_people")
	_answer_whoever_comes(rules)
	Ride.take(rules, &"road.feira.people_turnoff")
	var back := RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(back.crossroads_at(back.carriage_node()), [&"road.feira.turnoff_back", &"road.feira.turnoff_fork"] as Array[StringName])
	assert_eq(back.way_by(true), &"road.feira.turnoff_back")


# At the gate at the start of this expedition, with the pieces of the ones before but these.
func _at_trip(trip: int, missing: Array = [], run_seed := 4) -> RunRules:
	var rules := RunRules.start(ContentDB.load_dir(), run_seed)
	for each: int in range(1, trip):
		assert_true(rules.submit(EnterRegion.new(FEIRA)))
		_ride_through(rules)
	for piece: StringName in PIECES.slice(0, trip - 1):
		if not missing.has(piece):
			rules.state.facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": "stop.test", "find": "find.%s" % piece})
	assert_true(rules.submit(EnterRegion.new(FEIRA)))
	return rules


# The shortest way of the expedition out, with nothing taken on it.
func _ride_through(rules: RunRules) -> void:
	while rules.carriage_node() != &"map_node.feira.gate" or not rules.can_return_to_refuge():
		var ahead := _offered(rules)
		var home := ahead.filter(func(id: StringName) -> bool: return String(id).ends_with("_back"))
		assert_true(Ride.take(rules, home[0] if not home.is_empty() else ahead[0]))
		_answer_whoever_comes(rules)
	# From the second on, the carriage eats something of the player's.
	rules.state.cargo.append({"find": "find.food", "stop": "stop.feira.camp", "owner": ""})
	assert_true(rules.submit(ReturnToRefuge.new()))
	if rules.hunger != null:
		var bill := str(rules.state.facts.count(FactTypes.HUNGER_DUE))
		assert_true(rules.submit(FeedCarriage.new(bill, rules.meals()[0], true)))


func _offered(rules: RunRules) -> Array[StringName]:
	var roads: Array[StringName] = []
	for node: MapNodeDef in rules.map_shown(FEIRA).nodes:
		var road := rules.road_to(node.id)
		if road != &"":
			roads.append(road)
	roads.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return roads


func _pieces_here(rules: RunRules) -> Array[StringName]:
	var pieces: Array[StringName] = []
	for entry: StopFindDef in rules._finds_here():
		if entry.find.show_piece != &"":
			pieces.append(entry.find.show_piece)
	return pieces


func _catch_the_pieces(rules: RunRules) -> void:
	for entry: StopFindDef in rules._finds_here():
		if entry.find.show_piece != &"":
			rules._collect_find(rules.current_stop(), entry.find.id)


# Nobody at the door, and the Apresentador far, for the next road.
func _answer_whoever_comes(rules: RunRules) -> void:
	rules.state.pursuit = Pursuit.new()
	rules.state.next_knock = RunState.NO_KNOCK
	if rules.visitor_at_door() != &"":
		rules.submit(HoldDoor.new(rules.visitor_at_door()))


func _ways(trip: int) -> Array[Array]:
	var map := ContentDB.load_dir().region(FEIRA).map_for(trip)
	var ways: Array[Array] = []
	_walk(map, map.entry, [], ways)
	return ways


func _walk(map: MapDef, at: MapNodeDef, so_far: Array, ways: Array[Array]) -> void:
	for road: RoadDef in map.roads:
		if road.from != at:
			continue
		var way := so_far + [road.id]
		if road.to == map.entry:
			ways.append(way)
		else:
			_walk(map, road.to, way, ways)
