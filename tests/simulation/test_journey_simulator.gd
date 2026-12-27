# Fresh journeys (#183). Only the fault fixtures tamper with a run. The short
# batch samples all policies and fork types, leaving the product to the CLI.
extends GutTest

var _content: ContentDB


func before_all() -> void:
	_content = ContentDB.load_dir()


func test_routes_cover_every_window_combination() -> void:
	var routes := JourneySimulator.routes()
	assert_eq(routes.size(), 24)
	for first: String in ["E", "D"]:
		for middle: String in ["EE", "DE", "EDE", "DDE", "EDD", "DDD"]:
			for last: String in ["E", "D"]:
				assert_has(routes, "%s/%s/%s" % [first, middle, last])


func test_short_batch_reaches_an_ending_or_a_real_defeat() -> void:
	assert_eq(_content.errors, PackedStringArray())
	for policy: String in JourneySimulator.POLICIES:
		for route: String in ["E/EE/D", "D/DDE/E", "E/EDD/D"]:
			var result := JourneySimulator.new(_content, 1, policy, route).play()
			if not result.error.is_empty():
				fail_test(result.failure())
				return
			assert_has([FactTypes.CURTAIN, FactTypes.PLAYER_TAKEN, FactTypes.STARVED, FactTypes.REPLACED], result.ending)
			assert_gt(result.steps, result.stopped)
			assert_gt(result.bills, 0)
			if result.phase == "teatro" or result.ending == FactTypes.CURTAIN:
				assert_eq(result.pieces.size(), 3)


func test_same_seed_repeats_commands_and_facts() -> void:
	var first := JourneySimulator.new(_content, 1, "investigar", "E/EE/E")
	var second := JourneySimulator.new(_content, 1, "investigar", "E/EE/E")
	var result := first.play()
	assert_eq(result.error, "")
	assert_eq(result.trace(), second.play().trace())
	assert_eq_deep(first.rules.state.facts.to_array(), second.rules.state.facts.to_array())
	assert_string_contains(result.trace(), "Investigate(")
	assert_string_contains(result.trace(), "TravelRoad(")


# Intercept arrival, after the real command has begun but before its audit.
func _broken(fault: String, expected: String) -> void:
	var sim := JourneySimulator.new(_content, 8, "aceitar", "E/EE/E")
	var state := sim.rules.state
	var map := sim.rules.map_shown(JourneySimulator.REGION)
	var roads := map.roads.duplicate()
	sim.rules.fact_recorded.connect(func(fact: Fact) -> void:
		if fact.type != FactTypes.REGION_ENTERED:
			return
		match fault:
			"stuck":
				map.roads.clear()
			"save":
				state.day = 0
			"theater":
				state.map_node = CurtainSimulator.THEATER
			"duplicate":
				for index: int in 2:
					state.facts.record(FactTypes.FIND_COLLECTED, 1, {"find": "find.page", "stop": "stop.feira.camp"})
			"taken":
				state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": "visitor.courier", "place": "inside"})
			"death":
				state.facts.record(FactTypes.RUN_ENDED, 1, {"ending": FactTypes.PLAYER_TAKEN})
			"tail":
				state.facts.record(FactTypes.RUN_ENDED, 1, {"ending": FactTypes.STARVED})
				state.facts.record(FactTypes.RINGMASTER_APPEARED, 1)
	)
	var result := sim.play()
	map.roads.assign(roads)
	assert_string_contains(result.error, expected)
	var replay := result.failure()
	for detail: String in ["semente 8", "aceitar", "E/EE/E", "EnterRegion(", "region.feira"]:
		assert_string_contains(replay, detail)


func test_no_way_forward() -> void:
	_broken("stuck", "sem estrada")


func test_corrupt_save() -> void:
	_broken("save", "save recusado")


func test_duplicate_piece() -> void:
	_broken("duplicate", "peça duplicada")


func test_theater_without_pieces() -> void:
	_broken("theater", "teatro sem")


func test_first_trip_passenger_taken() -> void:
	_broken("taken", "captura na primeira")


func test_first_trip_player_taken() -> void:
	_broken("death", "captura na primeira")


func test_fact_after_run_ended() -> void:
	_broken("tail", "após run_ended")
