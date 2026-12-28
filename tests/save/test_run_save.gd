# The run save of docs/arquitetura.md, section 8: the RunState goes out and comes
# back the same, as Godot text (var_to_str) with a save_version.
extends GutTest

# Above 2^53, where a JSON float would lose the last digits.
const BIG_SEED := 9007199254740993
const PATH := "user://test_run_save.save"


func after_each() -> void:
	assert_eq(SafeFile.erase(PATH), OK)


func test_old_saves_begin_with_an_empty_hold() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = 21
	data["run"].erase("cargo")
	data["run"].erase("incoming")
	var back := RunSave.from_text(var_to_str(data))
	assert_true(back.cargo.is_empty())
	assert_true(back.incoming.is_empty())


func test_a_run_comes_back_the_same() -> void:
	var rules := _played_run()
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back)
	assert_eq(back.to_dict(), rules.state.to_dict())


func test_a_64_bit_seed_survives() -> void:
	var back := RunSave.from_text(RunSave.to_text(_played_run().state))
	assert_eq(back.run_seed, BIG_SEED)


func test_the_generators_continue_where_they_stopped() -> void:
	var state := _played_run().state
	var back := RunSave.from_text(RunSave.to_text(state))
	for system: StringName in RunRngs.SYSTEMS:
		assert_eq(back.rngs.get_rng(system).randi(), state.rngs.get_rng(system).randi(), "%s" % system)


func test_a_loaded_run_keeps_playing_by_the_same_rules() -> void:
	var content := _content()
	var played := ContentFixture.start_at_the_door(content, BIG_SEED)
	played.submit(OpenDoor.new(&"visitor.knocker"))
	var loaded := RunRules.new(content, RunSave.from_text(RunSave.to_text(played.state)))
	assert_false(loaded.submit(OpenDoor.new(&"visitor.knocker")), "the visitor is already inside")
	assert_true(loaded.submit(ReturnToRefuge.new()))
	assert_eq(loaded.state.facts.count(FactTypes.REFUGE_RETURNED), 1)


func test_writes_and_reads_a_file() -> void:
	var state := _played_run().state
	assert_eq(RunSave.write(state, PATH), OK)
	var back := RunSave.read(PATH)
	assert_not_null(back)
	assert_eq(back.to_dict(), state.to_dict())


func test_the_file_carries_the_save_version() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	assert_eq(data.get("save_version"), RunSave.SAVE_VERSION)


func test_reading_a_missing_file_gives_nothing() -> void:
	assert_null(RunSave.read("user://no_such_run.save"))


func test_a_save_without_version_is_rejected() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data.erase("save_version")
	assert_null(RunSave.from_text(var_to_str(data)))


func test_a_save_from_a_newer_game_is_rejected() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = RunSave.SAVE_VERSION + 1
	assert_null(RunSave.from_text(var_to_str(data)))


func test_a_save_older_than_the_first_version_is_rejected() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = 0
	assert_null(RunSave.from_text(var_to_str(data)))


# REGRESSÃO — pre-PR checklist of #34, section 2: str_to_var takes the process
# down with about 10,000 nested brackets (seen on Godot 4.7.2), so a shared
# save could crash the game before any check ran.
func test_a_deeply_nested_save_is_rejected_without_parsing() -> void:
	assert_null(RunSave.from_text("[".repeat(10000) + "]".repeat(10000)))
	assert_null(RunSave.from_text("{\"a\": ".repeat(5000) + "1" + "}".repeat(5000)))


func test_brackets_inside_strings_do_not_count_as_nesting() -> void:
	var rules := _played_run()
	var text := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(text))
	assert_true(RunSave.nesting_depth("\"[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[\\\"[[\"") == 0)


func test_a_save_larger_than_the_cap_is_rejected() -> void:
	var text := RunSave.to_text(_played_run().state)
	var padded := text.replace("\"day\": 1,", "\"pad\": \"%s\", \"day\": 1," % "x".repeat(RunSave.MAX_BYTES))
	assert_ne(padded, text)
	assert_null(RunSave.from_text(padded))


func test_text_that_is_not_a_save_is_rejected() -> void:
	assert_null(RunSave.from_text(""))
	assert_null(RunSave.from_text("[1, 2, 3]"))
	assert_null(RunSave.from_text("{\"save_version\": 1}"))


# str_to_var builds objects from text such as Object(Node, ...) (seen on Godot
# 4.7.2), so a shared save file could make the game create any class. The save
# only ever holds primitives, so any object in the text means it is not ours.
func test_a_save_that_builds_objects_is_rejected() -> void:
	var text := RunSave.to_text(_played_run().state)
	# Planted in a fact's args, which take any value, so only the object check
	# can refuse it.
	var tampered := text.replace("&\"visitor.knocker\"", "Object(RefCounted,\"script\":null)")
	assert_ne(tampered, text, "the test did not plant the object")
	assert_null(RunSave.from_text(tampered))


# REGRESSÃO — review of #34, finding 1: the parser takes spaces, line breaks and
# ';' comments between the constructor name and '(', which the literal
# "Object(" check missed.
func test_a_save_that_builds_objects_with_spacing_is_rejected() -> void:
	var text := RunSave.to_text(_played_run().state)
	for planted: String in [
		"Object (RefCounted,\"script\":null)",
		"Object\n(RefCounted,\"script\":null)",
		"Object;x\n(RefCounted,\"script\":null)",
		"Resource (\"res://tests/fixtures/visitor_test_knocker.tres\")",
	]:
		var tampered := text.replace("&\"visitor.knocker\"", planted)
		assert_ne(tampered, text)
		assert_null(RunSave.from_text(tampered), "accepted %s" % planted)


# REGRESSÃO — review of #34, finding 8: only the shape was checked, so values
# outside the vocabulary loaded into a state the rules never produce.
func test_values_outside_the_vocabulary_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["place"] = "garden",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["nature"] = "ghost",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["visitor_id"] = "visitor.other",
		func(run: Dictionary) -> void: run["facts"][0]["type"] = "door_kicked",
		func(run: Dictionary) -> void: run["facts"][0]["args"]["visitor"] = Vector2.ONE,
		func(run: Dictionary) -> void: run["facts"][0]["args"]["vistor"] = "visitor.knocker",
		func(run: Dictionary) -> void: run["day"] = 0,
		func(run: Dictionary) -> void: run["facts"][0]["day"] = -1,
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["tells"] = "tell.a",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["tells"] = [7],
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["patience_spent"] = -1,
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["actions_taken"] = "2",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"].erase("actions_taken"),
	]
	for i: int in cases.size():
		assert_null(RunSave.from_text(_with_run(cases[i])), "case %d was accepted" % i)


# REGRESSÃO — review of #34, finding 7: the save was truncated in place, so a
# crash in the middle of a write lost the run.
func test_writing_again_replaces_the_file_and_leaves_no_temporary() -> void:
	var first := _played_run().state
	assert_eq(RunSave.write(first, PATH), OK)
	var second := ContentFixture.start_at_the_door(_content(), 7).state
	assert_eq(RunSave.write(second, PATH), OK)
	assert_eq(RunSave.read(PATH).to_dict(), second.to_dict())
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


# REGRESSÃO — review of #227: on Windows the rename erases the save and then moves the new one: the game may go
# down between the two (review of #227).
func test_a_swap_cut_short_leaves_the_run_in_the_temporary() -> void:
	var state := _played_run().state
	assert_eq(RunSave.write(state, PATH), OK)
	DirAccess.rename_absolute(PATH, PATH + ".tmp")
	var back := RunSave.read(PATH)
	assert_not_null(back)
	if back != null:
		assert_eq(back.to_dict(), state.to_dict())


func test_a_temporary_cut_in_the_middle_never_takes_the_place_of_the_save() -> void:
	var state := _played_run().state
	assert_eq(RunSave.write(state, PATH), OK)
	_leave_a_temporary("{\"save_version\": 25, \"ru")
	assert_eq(RunSave.read(PATH).to_dict(), state.to_dict())
	DirAccess.remove_absolute(PATH)
	assert_null(RunSave.read(PATH))


# REGRESSÃO — review of #227: after a swap cut short the temporary is the only copy, so the next writing must
# not begin by emptying it.
func test_the_only_copy_is_not_written_over() -> void:
	var state := _played_run().state
	_leave_a_temporary(RunSave.to_text(state))
	assert_eq(SafeFile.write(PATH, "the next"), OK)
	assert_eq(FileAccess.get_file_as_string(PATH + ".old"), RunSave.to_text(state))
	assert_eq(FileAccess.get_file_as_string(PATH), "the next")
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


# REGRESSÃO — second review of #227: closing a file does not send it to the disk, and a
# power cut may leave the save whole in name and zeroed inside.
func test_a_save_damaged_by_a_power_cut_gives_the_one_before_it() -> void:
	var before := _played_run().state
	assert_eq(RunSave.write(before, PATH), OK)
	var after := RunSave.from_text(RunSave.to_text(before))
	after.day += 1
	assert_eq(RunSave.write(after, PATH), OK)
	assert_eq(RunSave.read(PATH).day, after.day, "a whole save is never passed over")
	for damage: String in ["", RunSave.to_text(after).left(400)]:
		_leave(PATH, damage)
		var back := RunSave.read(PATH)
		assert_not_null(back)
		if back != null:
			assert_eq(back.to_dict(), before.to_dict())


# REGRESSÃO — second review of #227: the damaged one must not take the place of the
# good one it was passed over for.
func test_going_on_after_the_damage_keeps_the_good_one_and_the_damaged_one_apart() -> void:
	var before := _played_run().state
	assert_eq(RunSave.write(before, PATH), OK)
	assert_eq(RunSave.write(before, PATH), OK)
	_leave(PATH, "damaged")
	assert_not_null(RunSave.read(PATH))
	var after := RunSave.from_text(RunSave.to_text(before))
	after.day += 1
	assert_eq(RunSave.write(after, PATH), OK)
	assert_eq(RunSave.read(PATH).day, after.day)
	assert_eq(FileAccess.get_file_as_string(PATH + ".refused"), "damaged")
	_leave(PATH, "damaged again")
	assert_eq(RunSave.read(PATH).day, before.day)


# Another version of the game wrote it whole: an older run in its place would be a lie.
func test_a_save_of_a_newer_game_is_not_damage() -> void:
	var state := _played_run().state
	assert_eq(RunSave.write(state, PATH), OK)
	assert_eq(RunSave.write(state, PATH), OK)
	_leave(PATH, RunSave.to_text(state).replace('"save_version": %d' % RunSave.SAVE_VERSION, '"save_version": %d' % (RunSave.SAVE_VERSION + 1)))
	assert_null(RunSave.read(PATH))
	assert_true(RunSave.exists(PATH))


# REGRESSÃO — review of #227.
func test_erasing_takes_every_copy() -> void:
	var state := _played_run().state
	assert_eq(RunSave.write(state, PATH), OK)
	assert_eq(RunSave.write(state, PATH), OK)
	_leave(PATH, "damaged")
	assert_not_null(RunSave.read(PATH))
	assert_eq(RunSave.write(state, PATH), OK)
	assert_eq(RunSave.write(state, PATH), OK)
	_leave_a_temporary(RunSave.to_text(state))
	assert_eq(RunSave.erase(PATH), OK)
	assert_null(RunSave.read(PATH))
	assert_false(RunSave.exists(PATH))
	for ending: String in ["", ".tmp", ".old", ".refused"]:
		assert_false(FileAccess.file_exists(PATH + ending), ending)
	assert_eq(RunSave.erase(PATH), OK, "nothing to erase is no error")


# A full disk cuts the text short; here a mark of byte order, which reading drops.
func test_what_does_not_read_back_the_same_does_not_replace_the_save() -> void:
	assert_eq(SafeFile.write(PATH, "good"), OK)
	assert_eq(SafeFile.write(PATH, char(0xFEFF) + "bad"), ERR_FILE_CORRUPT)
	assert_eq(FileAccess.get_file_as_string(PATH), "good")
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func _leave_a_temporary(text: String) -> void:
	_leave(PATH + ".tmp", text)


func _leave(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_writing_where_it_cannot_reports_the_error() -> void:
	assert_ne(RunSave.write(_played_run().state, "user://no_such_folder/run.save"), OK)


# A run saved by the foundation (#34), before the door had tells and patience:
# it loads with an empty draw and a fresh encounter.
func test_a_version_1_run_is_brought_up_to_date() -> void:
	var v1 := {
		"save_version": 1,
		"run": {
			"run_seed": 5,
			"day": 2,
			"rngs": _played_run().state.rngs.to_dict(),
			"visitors": {"visitor.knocker": {"visitor_id": "visitor.knocker", "nature": "impostor", "place": "away"}},
			"facts": [{"type": "door_held", "day": 1, "args": {"visitor": "visitor.knocker"}}],
		},
	}
	var back := RunSave.from_text(var_to_str(v1))
	assert_not_null(back)
	var visitor: VisitorInstance = back.visitors[&"visitor.knocker"]
	assert_eq(visitor.place, VisitorInstance.AWAY)
	assert_eq(visitor.tells, [] as Array[StringName])
	assert_eq(visitor.actions_taken, 0)
	assert_eq(visitor.patience_spent, 0)
	assert_eq(back.facts.count(FactTypes.DOOR_HELD), 1)


# REGRESSÃO — review of #43, finding 2: a version 1 run loaded its impostors
# with no tells at all, a door no observation could solve. Version 1 never drew
# from the tells generator, so the draw on load is the one start() makes.
func test_a_version_1_impostor_gets_the_tells_a_new_run_would_draw() -> void:
	var content := ContentFixture.db([ContentFixture.visitor(&"visitor.other", 1.0)])
	var fresh := ContentFixture.start_at_the_door(content, BIG_SEED)
	var v1 := {
		"save_version": 1,
		"run": {
			"run_seed": BIG_SEED,
			"day": 1,
			"rngs": RunState.new(BIG_SEED).rngs.to_dict(),
			"visitors": {"visitor.other": {"visitor_id": "visitor.other", "nature": "impostor", "place": "outside"}},
			"facts": [],
		},
	}
	var loaded := RunRules.new(content, RunSave.from_text(var_to_str(v1)))
	assert_eq(loaded.state.visitors[&"visitor.other"].tells, fresh.state.visitors[&"visitor.other"].tells)
	assert_gt(loaded.state.visitors[&"visitor.other"].tells.size(), 0)


func test_a_version_1_run_that_is_not_a_run_is_still_rejected() -> void:
	assert_null(RunSave.from_text(var_to_str({"save_version": 1, "run": {"visitors": [1, 2]}})))
	assert_null(RunSave.from_text(var_to_str({"save_version": 1, "run": "run"})))


func _content() -> ContentDB:
	return ContentFixture.db([
		ContentFixture.visitor(&"visitor.knocker"), ContentFixture.visitor(&"visitor.other", 1.0)
	])


# The other visitor is always an impostor, so the run carries drawn tells, an
# encounter under way and the facts of the investigation.
func _played_run() -> RunRules:
	var rules := ContentFixture.start_at_the_door(_content(), BIG_SEED)
	# The helper brings only the first visitor to the door: the other comes as a
	# road would bring them.
	rules.state.visitors[&"visitor.other"].knock_again()
	rules.submit(Investigate.new(&"visitor.other", ContentFixture.ASK))
	rules.submit(OpenDoor.new(&"visitor.knocker"))
	rules.submit(HoldDoor.new(&"visitor.other"))
	rules.submit(ReturnToRefuge.new())
	return rules


func _with_run(change: Callable) -> String:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	change.call(data["run"])
	return var_to_str(data)


func test_a_run_on_the_map_comes_back_the_same() -> void:
	var state := _run_on_the_map(_map_content()).state
	var back := RunSave.from_text(RunSave.to_text(state))
	assert_not_null(back)
	assert_eq(back.to_dict(), state.to_dict())
	assert_eq(back.map_node, ContentFixture.NEAR)


func test_a_loaded_run_goes_on_from_where_the_carriage_stood() -> void:
	var content := _map_content()
	var played := _run_on_the_map(content)
	var loaded := RunRules.new(content, RunSave.from_text(RunSave.to_text(played.state)))
	assert_eq(loaded.state.regions[ContentFixture.REGION].rumor_truths, played.state.regions[ContentFixture.REGION].rumor_truths)
	assert_eq(loaded.revealed_nodes(ContentFixture.REGION), played.revealed_nodes(ContentFixture.REGION))
	assert_false(loaded.can_return_to_refuge())
	assert_true(Ride.take(loaded, ContentFixture.NEAR_FAR))


# A run saved before the map (#54): it loads at the refuge, with no region
# entered yet. Written out as version 2 wrote it, so a later version that
# changes these fields still migrates a real version 2 file.
func test_a_version_2_run_is_brought_up_to_date() -> void:
	var v2 := {
		"save_version": 2,
		"run": {
			"run_seed": 5,
			"day": 1,
			"rngs": RunState.new(5).rngs.to_dict(),
			"visitors": {"visitor.knocker": {
				"visitor_id": "visitor.knocker", "nature": "human", "place": "away",
				"tells": [], "actions_taken": 1, "patience_spent": 1,
			}},
			"facts": [
				{"type": "investigated", "day": 1, "args": {"visitor": "visitor.knocker", "action": "investigation.ask"}},
				{"type": "door_held", "day": 1, "args": {"visitor": "visitor.knocker"}},
				{"type": "refuge_returned", "day": 1, "args": {}},
			],
		},
	}
	var back := RunSave.from_text(var_to_str(v2))
	assert_not_null(back)
	assert_eq(back.region, &"")
	assert_eq(back.map_node, &"")
	assert_eq(back.regions.size(), 0)
	assert_eq(back.facts.count(FactTypes.REFUGE_RETURNED), 1)


func test_map_values_outside_their_shape_are_rejected() -> void:
	var region := String(ContentFixture.REGION)
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["region"] = 5,
		func(run: Dictionary) -> void: run["map_node"] = &"map_node.test.near",
		func(run: Dictionary) -> void: run.erase("map_node"),
		func(run: Dictionary) -> void: run["regions"] = [],
		func(run: Dictionary) -> void: run["regions"][region] = "world",
		func(run: Dictionary) -> void: run["regions"][region]["region_id"] = "region.other",
		func(run: Dictionary) -> void: run["regions"][region]["rumor_truths"] = [],
		func(run: Dictionary) -> void: run["regions"][region]["rumor_truths"]["rumor.test.far"] = 1,
		func(run: Dictionary) -> void: run["map_node"] = "",
		func(run: Dictionary) -> void: run["region"] = "",
		func(run: Dictionary) -> void: run["regions"].erase(region),
		func(run: Dictionary) -> void: run["facts"][-1]["args"]["by"] = "road.test.gate_near",
		# REGRESSÃO — review of #54, block 1: a fact without its args, or with a
		# number for an id, loaded and broke the fog on every query.
		func(run: Dictionary) -> void: run["facts"][-1]["args"].erase("to"),
		func(run: Dictionary) -> void: run["facts"][-1]["args"]["to"] = 7,
		func(run: Dictionary) -> void: run["facts"][0]["args"] = {},
	]
	var text := RunSave.to_text(_run_on_the_map(_map_content()).state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func _map_content() -> ContentDB:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.visitor(&"visitor.knocker"))
	return ContentFixture.db(defs)


# On the near point, a road past the entry, with a rumor heard and the world
# drawn: every map field of the RunState holds something.
func _run_on_the_map(content: ContentDB) -> RunRules:
	var rules := ContentFixture.start_at_the_door(content, BIG_SEED)
	rules.submit(HearRumor.new(ContentFixture.RUMOR_FAR))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	return rules


# A run saved before the stops (#55), on the road with its world drawn: the
# truths stay and the stops are drawn when the rules take the run, as a new run
# with that seed would have them. Written out as version 3 wrote it, like the
# version 2 one above.
func test_a_version_3_run_is_brought_up_to_date() -> void:
	var v3 := {
		"save_version": 3,
		"run": {
			"run_seed": 5,
			"day": 1,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5},
			"region": "region.test",
			"map_node": "map_node.test.near",
			"regions": {"region.test": {"region_id": "region.test", "rumor_truths": {"rumor.test.near": false}}},
			"visitors": {},
			"facts": [{"type": "region_entered", "day": 1, "args": {"region": "region.test"}}],
		},
	}
	var back := RunSave.from_text(var_to_str(v3))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.map_node, ContentFixture.NEAR)
	var content := ContentFixture.db(ContentFixture.region_with_stop())
	var world := RunRules.new(content, back).state.regions[ContentFixture.REGION]
	assert_false(world.rumor_truths[ContentFixture.RUMOR_NEAR], "a truth already drawn changed")
	assert_true(world.finds[ContentFixture.STOP][ContentFixture.FIND_DARK])
	assert_false(world.finds[ContentFixture.STOP][ContentFixture.FIND_TOLD], "the find ignores the rumor's saved truth")


func test_a_run_at_a_stop_comes_back_the_same() -> void:
	var content := ContentFixture.db(ContentFixture.region_with_stop())
	var played := _run_at_a_stop(content)
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_eq(var_to_str(back.to_dict()), var_to_str(played.state.to_dict()))
	var loaded := RunRules.new(content, back)
	assert_true(loaded.searched_this_visit(ContentFixture.LANTERN), "the lantern came down on loading")
	assert_eq(loaded.finds_shown_by(ContentFixture.LANTERN), played.finds_shown_by(ContentFixture.LANTERN))


func test_stop_values_outside_their_shape_are_rejected() -> void:
	var region := String(ContentFixture.REGION)
	var stop := String(ContentFixture.STOP)
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["regions"][region].erase("finds"),
		func(run: Dictionary) -> void: run["regions"][region]["finds"] = [],
		func(run: Dictionary) -> void: run["regions"][region]["finds"][stop] = "find.dark",
		func(run: Dictionary) -> void: run["regions"][region]["finds"][stop]["find.dark"] = 1,
		func(run: Dictionary) -> void: run["regions"][region]["finds"][stop][7] = true,
		func(run: Dictionary) -> void: run["regions"][region]["finds"][7] = {},
	]
	var text := RunSave.to_text(_run_at_a_stop(ContentFixture.db(ContentFixture.region_with_stop())).state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func _run_at_a_stop(content: ContentDB) -> RunRules:
	var rules := ContentFixture.start_at_the_door(content, 20261217)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(SearchStop.new(ContentFixture.LANTERN))
	return rules


func test_the_time_of_day_and_the_post_come_back_the_same() -> void:
	var played := _played_run()
	played.submit(PassTime.new(123))
	played.submit(EnterPost.new(RunState.POST_HATCH))
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.time_of_day, 123)
	assert_eq(back.post, RunState.POST_HATCH)


# A run saved before the clock (#87): its day starts over, since no time was
# ever counted, and the player is walking, as every run before the posts was.
# Written out as version 4 wrote it.
func test_a_version_4_run_is_brought_up_to_date() -> void:
	var v4 := {
		"save_version": 4,
		"run": {
			"run_seed": 5,
			"day": 3,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {},
			"facts": [],
		},
	}
	var back := RunSave.from_text(var_to_str(v4))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.day, 3)
	assert_eq(back.time_of_day, 0)
	assert_eq(back.post, RunState.WALKING)


func test_time_and_post_values_outside_their_shape_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["time_of_day"] = -1,
		func(run: Dictionary) -> void: run["time_of_day"] = "10",
		func(run: Dictionary) -> void: run.erase("time_of_day"),
		func(run: Dictionary) -> void: run["post"] = "garden",
		func(run: Dictionary) -> void: run["post"] = 7,
		func(run: Dictionary) -> void: run.erase("post"),
	]
	var text := RunSave.to_text(_played_run().state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func test_the_weather_and_the_next_lightning_come_back_the_same() -> void:
	var played := _played_run()
	played.state.weather = RunState.WEATHER_STORM
	played.state.next_lightning = 456
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.weather, RunState.WEATHER_STORM)
	assert_eq(back.next_lightning, 456)
	assert_eq(back.rngs.to_dict(), played.state.rngs.to_dict())


# A run saved before the weather (#90) has no weather generator: it starts where
# a new run with that seed would, the other generators keep their place, and the
# rules draw the day's weather as they take the run. Written out as version 5
# wrote it.
func test_a_version_5_run_is_brought_up_to_date() -> void:
	var v5 := {
		"save_version": 5,
		"run": {
			"run_seed": 5,
			"day": 3,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {},
			"facts": [],
			"time_of_day": 80,
			"post": "door",
		},
	}
	var back := RunSave.from_text(var_to_str(v5))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.rngs.to_dict()[String(RunRngs.HOOK)], 5)
	assert_eq(back.rngs.to_dict()[String(RunRngs.WEATHER)], RunRngs.from_seed(5).to_dict()[String(RunRngs.WEATHER)])
	assert_eq(back.weather, &"")
	var rules := RunRules.new(ContentFixture.db([]), back)
	assert_has(RunState.WEATHERS, rules.state.weather)
	assert_gt(rules.state.next_lightning, 80)


# The edges of what test_weather_values_outside_their_shape_are_rejected refuses.
func test_a_lightning_just_ahead_at_the_latest_time_is_taken() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["run"]["time_of_day"] = RunSave.MOST_TIME_OF_DAY
	data["run"]["next_lightning"] = RunSave.MOST_TIME_OF_DAY + 1
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.next_lightning, RunSave.MOST_TIME_OF_DAY + 1)


# REGRESSÃO — checklist of #90: waiting for the lightning was a door action
# with its own id; the bride's opening now asks for the wait, so a run saved in
# the middle of her encounter keeps the wait it had.
func test_a_version_5_wait_for_the_lightning_becomes_the_wait() -> void:
	var fact := {"type": "investigated", "day": 1, "args": {"visitor": "visitor.bride", "action": "investigation.lightning"}}
	var other := {"type": "investigated", "day": 1, "args": {"visitor": "visitor.bride", "action": "investigation.ask"}}
	var v5 := {
		"save_version": 5,
		"run": {
			"run_seed": 5,
			"day": 1,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {},
			"facts": [fact, other],
			"time_of_day": 80,
			"post": "door",
		},
	}
	var back := RunSave.from_text(var_to_str(v5))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.facts.count(FactTypes.INVESTIGATED, {"action": &"investigation.wait"}), 1)
	assert_eq(back.facts.count(FactTypes.INVESTIGATED, {"action": &"investigation.lightning"}), 0)
	assert_eq(back.facts.count(FactTypes.INVESTIGATED, {"action": &"investigation.ask"}), 1)


func test_weather_values_outside_their_shape_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["weather"] = "hail",
		func(run: Dictionary) -> void: run["weather"] = 1,
		func(run: Dictionary) -> void: run.erase("weather"),
		func(run: Dictionary) -> void: run["next_lightning"] = -2,
		func(run: Dictionary) -> void: run["next_lightning"] = "10",
		func(run: Dictionary) -> void: run.erase("next_lightning"),
		func(run: Dictionary) -> void: run["rngs"].erase(String(RunRngs.WEATHER)),
		# REGRESSÃO — review of #90: a lightning behind the clock struck once a
		# gap to catch up, millions of facts in one step, and near the top of
		# int the sum wrapped and the loop never ended.
		func(run: Dictionary) -> void: run["next_lightning"] = run["time_of_day"],
		func(run: Dictionary) -> void:
			run["time_of_day"] = 900000000
			run["next_lightning"] = 0,
		func(run: Dictionary) -> void:
			run["time_of_day"] = RunSave.MOST_TIME_OF_DAY + 1
			run["next_lightning"] = RunSave.MOST_TIME_OF_DAY + 2,
	]
	var text := RunSave.to_text(_played_run().state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func test_the_patience_worn_by_the_time_comes_back_the_same() -> void:
	var played := _played_run()
	played.state.visitors[&"visitor.other"].worn_steps = 137
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back != null:
		assert_eq(back.visitors[&"visitor.other"].worn_steps, 137)


# A run saved before the patience fell with time (#91): no time ever wore
# anybody, so each visitor starts with nothing worn. Written out as version 6
# wrote it.
func test_a_version_6_run_is_brought_up_to_date() -> void:
	var v6 := {
		"save_version": 6,
		"run": {
			"run_seed": 6,
			"day": 2,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5, "weather": 6},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {
				"visitor.knocker": {
					"visitor_id": "visitor.knocker", "nature": "human", "place": "outside",
					"tells": [], "actions_taken": 1, "patience_spent": 2,
				},
			},
			"facts": [],
			"time_of_day": 80,
			"post": "door",
			"weather": "rain",
			"next_lightning": 300,
		},
	}
	var back := RunSave.from_text(var_to_str(v6))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.visitors[&"visitor.knocker"].worn_steps, 0)
	assert_eq(back.visitors[&"visitor.knocker"].patience_spent, 2)


func test_worn_values_outside_their_shape_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["worn_steps"] = -1,
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["worn_steps"] = "3",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"].erase("worn_steps"),
		# REGRESSÃO — achado 5 da revisão do #91: números enormes estouravam a
		# conta da paciência, e o laço do tempo não andava mais na porta.
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["worn_steps"] = RunSave.MOST_TIME_OF_DAY + 1,
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["patience_spent"] = RunSave.MOST_TIME_OF_DAY + 1,
	]
	for i: int in cases.size():
		assert_null(RunSave.from_text(_with_run(cases[i])), "case %d was accepted" % i)


func test_a_knock_on_its_way_comes_back_the_same() -> void:
	var played := _played_run()
	played.state.next_knock = played.state.time_of_day + 70
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back != null:
		assert_eq(back.next_knock, played.state.time_of_day + 70)


# A run saved before the knocks came from the roads (#94) has none on its way;
# whoever knocked then still knocks, in their turn. Written out as version 7
# wrote it.
func test_a_version_7_run_loads_with_no_knock_on_its_way() -> void:
	var visitor := {"visitor_id": "visitor.knocker", "nature": "human", "place": "outside", "tells": [], "actions_taken": 0, "patience_spent": 0, "worn_steps": 0}
	var other := visitor.duplicate()
	other["visitor_id"] = "visitor.other"
	var v7 := {
		"save_version": 7,
		"run": {
			"run_seed": 6,
			"day": 2,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5, "weather": 6},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {"visitor.knocker": visitor, "visitor.other": other},
			"facts": [],
			"time_of_day": 80,
			"post": "door",
			"weather": "rain",
			"next_lightning": 300,
		},
	}
	var back := RunSave.from_text(var_to_str(v7))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.next_knock, RunState.NO_KNOCK)
	assert_eq(back.rngs.to_dict()[String(RunRngs.DOOR)], 4)
	var rules := RunRules.new(_content(), back)
	assert_eq(rules.visitor_at_door(), &"visitor.knocker")
	rules.submit(OpenDoor.new(&"visitor.knocker"))
	assert_eq(rules.visitor_at_door(), &"visitor.other")


func test_knock_values_outside_their_shape_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["next_knock"] = -2,
		func(run: Dictionary) -> void: run["next_knock"] = "10",
		func(run: Dictionary) -> void: run.erase("next_knock"),
		# Behind the clock it would knock at once, as if no road had been needed.
		func(run: Dictionary) -> void: run["next_knock"] = run["time_of_day"],
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["place"] = "roof",
	]
	var text := RunSave.to_text(_played_run().state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func test_a_visitor_on_the_step_comes_back_the_same() -> void:
	var played := _played_run()
	played.state.visitors[&"visitor.knocker"].place = VisitorInstance.ON_STEP
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back != null:
		assert_eq(back.visitors[&"visitor.knocker"].place, VisitorInstance.ON_STEP)


func test_a_visitor_lost_from_the_step_comes_back_the_same() -> void:
	var played := _played_run()
	played.state.visitors[&"visitor.knocker"].place = VisitorInstance.LOST
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back != null:
		assert_eq(back.visitors[&"visitor.knocker"].place, VisitorInstance.LOST)


# A run saved before the journey (card #96) never drew from its generator: it
# starts where a new run with that seed would have it, and the others stay
# where they were. Written out as version 8 wrote it.
func test_a_version_8_run_gets_the_journey_generator_a_new_run_would_have() -> void:
	var visitor := {"visitor_id": "visitor.knocker", "nature": "human", "place": "on_step", "tells": [], "actions_taken": 0, "patience_spent": 0, "worn_steps": 0}
	var v8 := {
		"save_version": 8,
		"run": {
			"run_seed": 6,
			"day": 2,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5, "weather": 6},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {"visitor.knocker": visitor},
			"facts": [],
			"time_of_day": 80,
			"post": "door",
			"weather": "rain",
			"next_lightning": 300,
			"next_knock": -1,
		},
	}
	var back := RunSave.from_text(var_to_str(v8))
	assert_not_null(back)
	if back == null:
		return
	var rngs := back.rngs.to_dict()
	assert_eq(rngs[String(RunRngs.JOURNEY)], RunRngs.fresh_state(6, RunRngs.JOURNEY))
	assert_eq(rngs[String(RunRngs.DOOR)], 4)
	assert_eq(rngs[String(RunRngs.WEATHER)], 6)
	assert_eq(back.visitors[&"visitor.knocker"].place, VisitorInstance.ON_STEP)


func test_journey_values_outside_their_shape_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["rngs"].erase(String(RunRngs.JOURNEY)),
		func(run: Dictionary) -> void: run["rngs"][String(RunRngs.JOURNEY)] = "7",
		func(run: Dictionary) -> void: run["facts"].append({"type": String(FactTypes.OIL_TAKEN), "day": 1, "args": {}}),
		func(run: Dictionary) -> void: run["facts"].append({"type": String(FactTypes.VISITOR_FELL), "day": 1, "args": {"visitor": 3}}),
	]
	var text := RunSave.to_text(_played_run().state)
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


# Card #89: where each visitor's encounter begins in the log comes back, so the
# talk stands where it stood and the opening counts the same facts.
func test_where_the_encounter_begins_comes_back_the_same() -> void:
	var played := _played_run()
	played.state.visitors[&"visitor.knocker"].knock_again()
	played.submit(Investigate.new(&"visitor.knocker", ContentFixture.LANTERN))
	var from := played.state.visitors[&"visitor.knocker"].encounter_from
	assert_eq(from, played.state.facts.size() - 1, "the lantern did not open the encounter")
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.visitors[&"visitor.knocker"].encounter_from, from)
	assert_eq(back.visitors[&"visitor.other"].encounter_from, played.state.visitors[&"visitor.other"].encounter_from)


# A run saved before the talk (card #89) counted an encounter back by its
# investigations: the mark goes on the first of them, so the run reads the same
# encounter. Nobody investigated, or away from the door: no fact of the
# encounter yet. Written out as version 9 wrote it.
func test_a_version_9_run_marks_where_each_encounter_began() -> void:
	var knocker := {"visitor_id": "visitor.knocker", "nature": "human", "place": "outside", "tells": [], "actions_taken": 2, "patience_spent": 2, "worn_steps": 0}
	var other := {"visitor_id": "visitor.other", "nature": "impostor", "place": "outside", "tells": [], "actions_taken": 0, "patience_spent": 1, "worn_steps": 0}
	var away := {"visitor_id": "visitor.away", "nature": "human", "place": "away", "tells": [], "actions_taken": 1, "patience_spent": 1, "worn_steps": 0}
	var investigated := func(visitor: String) -> Dictionary:
		return {"type": "investigated", "day": 1, "args": {"visitor": visitor, "action": "investigation.lantern"}}
	var v9 := {
		"save_version": 9,
		"run": {
			"run_seed": 6,
			"day": 1,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5, "weather": 6, "journey": 7},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {"visitor.knocker": knocker, "visitor.other": other, "visitor.away": away},
			"facts": [
				investigated.call("visitor.knocker"),
				{"type": "door_held", "day": 1, "args": {"visitor": "visitor.knocker"}},
				investigated.call("visitor.knocker"),
				investigated.call("visitor.away"),
				investigated.call("visitor.knocker"),
				{"type": "question_asked", "day": 1, "args": {"visitor": "visitor.knocker", "question": "question.knocker.who", "tone": "welcome"}},
			],
			"time_of_day": 80,
			"post": "door",
			"weather": "rain",
			"next_lightning": 300,
			"next_knock": -1,
		},
	}
	var back := RunSave.from_text(var_to_str(v9))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.visitors[&"visitor.knocker"].encounter_from, 2, "not the first of the last two investigations")
	assert_eq(back.visitors[&"visitor.other"].encounter_from, VisitorInstance.NOT_YET)
	assert_eq(back.visitors[&"visitor.away"].encounter_from, VisitorInstance.NOT_YET)


func test_encounter_marks_outside_the_log_are_rejected() -> void:
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["encounter_from"] = -2,
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["encounter_from"] = "1",
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"].erase("encounter_from"),
		func(run: Dictionary) -> void: run["visitors"]["visitor.knocker"]["encounter_from"] = (run["facts"] as Array).size(),
		func(run: Dictionary) -> void: run["facts"].append({"type": String(FactTypes.OIL_GIVEN), "day": 1, "args": {"visitor": "visitor.knocker"}}),
	]
	for i: int in cases.size():
		assert_null(RunSave.from_text(_with_run(cases[i])), "case %d was accepted" % i)


# A run saved before the window (card #98): the window was always uncovered,
# whoever was ignored just left, and the ignored generator starts where a new
# run with that seed would have it. Written out as version 10 wrote it.
func test_a_version_10_run_loads_uncovered_with_no_plan() -> void:
	var visitor := {"visitor_id": "visitor.knocker", "nature": "human", "place": "away", "tells": [], "actions_taken": 0, "patience_spent": 0, "worn_steps": 0, "encounter_from": VisitorInstance.NOT_YET}
	var v10 := {
		"save_version": 10,
		"run": {
			"run_seed": 6,
			"day": 2,
			"rngs": {"world": 1, "visitors": 2, "tells": 3, "door": 4, "hook": 5, "weather": 6, "journey": 7},
			"region": "",
			"map_node": "",
			"regions": {},
			"visitors": {"visitor.knocker": visitor},
			"facts": [],
			"time_of_day": 80,
			"post": "door",
			"weather": "rain",
			"next_lightning": 300,
			"next_knock": -1,
		},
	}
	var back := RunSave.from_text(var_to_str(v10))
	assert_not_null(back)
	if back == null:
		return
	var rngs := back.rngs.to_dict()
	assert_eq(rngs[String(RunRngs.IGNORED)], RunRngs.fresh_state(6, RunRngs.IGNORED))
	assert_eq(rngs[String(RunRngs.JOURNEY)], 7)
	assert_false(back.window_covered)
	assert_eq(back.ignored, &"")
	assert_eq(back.ignored_plan, &"")
	assert_eq(back.ignored_due, RunState.NOTHING_DUE)


func test_window_values_outside_their_shape_are_rejected() -> void:
	var played := _played_run()
	# The one held at the door, away like every ignored visitor.
	played.state.ignored = &"visitor.other"
	played.state.ignored_plan = RunState.IGNORED_WAIT
	played.state.ignored_due = played.state.time_of_day + 40
	var text := RunSave.to_text(played.state)
	assert_not_null(RunSave.from_text(text), "the plan itself is accepted")
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run.erase("window_covered"),
		func(run: Dictionary) -> void: run["window_covered"] = 1,
		func(run: Dictionary) -> void: run["rngs"].erase(String(RunRngs.IGNORED)),
		func(run: Dictionary) -> void: run["ignored"] = 3,
		func(run: Dictionary) -> void: run["ignored"] = "visitor.nobody",
		func(run: Dictionary) -> void: run["ignored_plan"] = "dance",
		# Leaving and coming back later are never kept: they happen at once.
		func(run: Dictionary) -> void: run["ignored_plan"] = String(RunState.IGNORED_LEAVE),
		func(run: Dictionary) -> void: run["ignored_plan"] = "",
		func(run: Dictionary) -> void: run["ignored_due"] = "40",
		# Behind the clock it would come due on the first step.
		func(run: Dictionary) -> void: run["ignored_due"] = run["time_of_day"],
		func(run: Dictionary) -> void: run["ignored_due"] = RunState.NOTHING_DUE,
		# No visitor, but a plan or a due time left over.
		func(run: Dictionary) -> void:
			run["ignored"] = ""
			run["ignored_plan"] = "",
		func(run: Dictionary) -> void:
			run["ignored"] = ""
			run["ignored_due"] = RunState.NOTHING_DUE,
		func(run: Dictionary) -> void: run["facts"].append({"type": String(FactTypes.VISITOR_AT_WINDOW), "day": 1, "args": {}}),
		# Review of #98: covering the window sends the face away, and whoever is
		# planning something is away from the door.
		func(run: Dictionary) -> void:
			run["window_covered"] = true
			run["ignored_plan"] = String(RunState.IGNORED_AT_WINDOW),
		func(run: Dictionary) -> void: run["ignored"] = "visitor.knocker",
	]
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


# The Feira's siege (card #49): the stop drawn for it is part of the region's
# world, and a run saved before it has none drawn yet.
func test_the_siege_stop_comes_back_the_same() -> void:
	var played := _run_on_the_map(_map_content())
	played.state.regions[ContentFixture.REGION].siege_stop = &"stop.besieged"
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.regions[ContentFixture.REGION].siege_stop, &"stop.besieged")
	assert_eq(back.to_dict(), played.state.to_dict())


func test_a_version_11_run_has_no_siege_stop_drawn() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_run_on_the_map(_map_content()).state))
	data["save_version"] = 11
	for region: Variant in data["run"]["regions"].values():
		(region as Dictionary).erase("siege_stop")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.regions[ContentFixture.REGION].siege_stop, &"")


func test_siege_values_outside_their_shape_are_rejected() -> void:
	var text := RunSave.to_text(_run_on_the_map(_map_content()).state)
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run["regions"][String(ContentFixture.REGION)].erase("siege_stop"),
		func(run: Dictionary) -> void: run["regions"][String(ContentFixture.REGION)]["siege_stop"] = 3,
	]
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


# The stowaway (card #99).
func test_the_stowaway_comes_back_the_same() -> void:
	var state := _with_a_stowaway()
	var back := RunSave.from_text(RunSave.to_text(state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.next_noise, state.next_noise)
	assert_eq(back.to_dict(), state.to_dict())


func test_a_version_14_run_has_nobody_on_the_roof() -> void:
	var state := _run_on_the_map(_map_content()).state
	var data: Dictionary = str_to_var(RunSave.to_text(state))
	data["save_version"] = 14
	assert_true((data["run"] as Dictionary).erase("next_noise"))
	assert_true((data["run"]["rngs"] as Dictionary).erase(String(RunRngs.STOWAWAY)))
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.next_noise, RunState.NO_NOISE)
	assert_eq(back.rngs.get_rng(RunRngs.STOWAWAY).state, RunRngs.fresh_state(state.run_seed, RunRngs.STOWAWAY))


func test_a_version_15_run_draws_the_last_night_as_a_new_one_would() -> void:
	var state := _run_on_the_map(_map_content()).state
	var data: Dictionary = str_to_var(RunSave.to_text(state))
	data["save_version"] = 15
	assert_true((data["run"]["rngs"] as Dictionary).erase(String(RunRngs.NIGHT)))
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.rngs.get_rng(RunRngs.NIGHT).state, RunRngs.fresh_state(state.run_seed, RunRngs.NIGHT))


func test_stowaway_values_outside_their_shape_are_rejected() -> void:
	var text := RunSave.to_text(_with_a_stowaway())
	var cases: Array[Callable] = [
		func(run: Dictionary) -> void: run.erase("next_noise"),
		func(run: Dictionary) -> void: run["next_noise"] = "40",
		func(run: Dictionary) -> void: run["next_noise"] = run["time_of_day"],
		func(run: Dictionary) -> void: run["next_noise"] = RunState.NO_NOISE,
		func(run: Dictionary) -> void: run["rngs"].erase(String(RunRngs.STOWAWAY)),
		# A noise with nobody to make it.
		func(run: Dictionary) -> void:
			for visitor: Dictionary in run["visitors"].values():
				visitor["place"] = String(VisitorInstance.AWAY),
		func(run: Dictionary) -> void:
			run["region"] = ""
			run["map_node"] = "",
		func(run: Dictionary) -> void:
			var twin: Dictionary = (run["visitors"].values()[0] as Dictionary).duplicate(true)
			twin["visitor_id"] = "visitor.twin"
			twin["place"] = String(VisitorInstance.ON_ROOF)
			run["visitors"]["visitor.twin"] = twin,
	]
	for i: int in cases.size():
		var data: Dictionary = str_to_var(text)
		cases[i].call(data["run"])
		assert_null(RunSave.from_text(var_to_str(data)), "case %d was accepted" % i)


func _with_a_stowaway() -> RunState:
	var state := _run_on_the_map(_map_content()).state
	assert_false(state.visitors.is_empty())
	state.visitors.values()[0].place = VisitorInstance.ON_ROOF
	state.next_noise = state.time_of_day + 40
	return state


# The lantern (card #92): its oil, its light and its place, and the time out and
# in the dark that the strain counts.
func test_the_lantern_and_the_time_out_come_back_the_same() -> void:
	var state := _run_on_the_map(_map_content()).state
	state.oil = 7
	state.oil_steps = 31
	state.lantern_lit = false
	state.lantern_at_window = true
	state.last_drop = true
	state.steps_out = 900
	state.steps_dark = 200
	var back := RunSave.from_text(RunSave.to_text(state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq([back.oil, back.oil_steps, back.lantern_lit, back.lantern_at_window, back.last_drop, back.steps_out, back.steps_dark], [7, 31, false, true, true, 900, 200])
	assert_eq(back.to_dict(), state.to_dict())


func test_a_version_12_run_leaves_its_oil_to_be_counted_and_its_roads_lit() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_run_on_the_map(_map_content()).state))
	data["save_version"] = 12
	for field: String in ["oil", "oil_steps", "lantern_lit", "lantern_at_window", "last_drop", "steps_out", "steps_dark"]:
		assert_true((data["run"] as Dictionary).erase(field), field)
	var roads := 0
	data["run"]["facts"] = data["run"]["facts"].filter(func(fact: Dictionary) -> bool: return fact["type"] != String(FactTypes.ROAD_TAKEN))
	for fact: Dictionary in data["run"]["facts"]:
		roads += int((fact["args"] as Dictionary).erase("lit"))
	assert_gt(roads, 0, "the run travelled no road")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(back.oil, RunState.OIL_NOT_COUNTED)
	assert_true(back.lantern_lit)
	assert_eq([back.steps_out, back.steps_dark], [0, 0])
	assert_eq(back.facts.count(FactTypes.ROAD_TRAVELLED, {"lit": FactTypes.LIT}), roads)


# Version 13 came before the left window's cloth (card #127): that window was
# always uncovered, whatever the right one's cloth did.
func test_a_version_13_run_loads_with_the_left_window_uncovered() -> void:
	var played := _played_run()
	played.state.window_covered = true
	var data: Dictionary = str_to_var(RunSave.to_text(played.state))
	data["save_version"] = 13
	assert_true((data["run"] as Dictionary).erase("left_window_covered"))
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back == null:
		return
	assert_false(back.left_window_covered)
	assert_true(back.window_covered)


func test_the_left_cloth_comes_back_as_it_was_and_only_as_a_bool() -> void:
	var played := _played_run()
	played.state.left_window_covered = true
	var data: Dictionary = str_to_var(RunSave.to_text(played.state))
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_true(back.left_window_covered)
		assert_false(back.window_covered)
	data["run"]["left_window_covered"] = 1
	assert_null(RunSave.from_text(var_to_str(data)), "a number was accepted")
	(data["run"] as Dictionary).erase("left_window_covered")
	assert_null(RunSave.from_text(var_to_str(data)), "a missing field was accepted")


func test_lantern_values_outside_their_shape_are_rejected() -> void:
	var text := RunSave.to_text(_run_on_the_map(_map_content()).state)
	var cases: Dictionary = {
		"oil": [RunState.OIL_NOT_COUNTED - 1, RunSave.MOST_TIME_OF_DAY + 1, 3.5, null],
		"oil_steps": [-1, RunSave.MOST_TIME_OF_DAY + 1, "1"],
		"lantern_lit": [1, null],
		"lantern_at_window": ["yes"],
		"last_drop": [0],
		"steps_out": [-1, RunSave.MOST_TIME_OF_DAY + 1],
		# More dark than time out.
		"steps_dark": [-1, 1 << 30],
	}
	for field: String in cases:
		for value: Variant in cases[field]:
			var data: Dictionary = str_to_var(text)
			data["run"][field] = value
			assert_null(RunSave.from_text(var_to_str(data)), "%s = %s was accepted" % [field, value])
	var unlit: Dictionary = str_to_var(text)
	for fact: Dictionary in unlit["run"]["facts"]:
		(fact["args"] as Dictionary).erase("lit")
	assert_null(RunSave.from_text(var_to_str(unlit)), "a road that does not say whether it was lit")


# Card #156: a run saved on the road goes on from there, to the same arrival.
func test_a_run_saved_on_the_road_arrives_as_one_never_saved() -> void:
	var content := _map_content()
	(content.road(ContentFixture.GATE_NEAR)).seconds = 6
	var played := RunRules.start(content, BIG_SEED)
	played.submit(EnterRegion.new(ContentFixture.REGION))
	played.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	played.submit(PassTime.new(25))
	var back := RunSave.from_text(RunSave.to_text(played.state))
	assert_not_null(back)
	if back == null:
		return
	assert_eq(var_to_str(back.to_dict()), var_to_str(played.state.to_dict()))
	var loaded := RunRules.new(content, back)
	assert_true(loaded.on_road())
	assert_almost_eq(loaded.road_progress(), 25.0 / 60.0, 0.0001)
	for rules: RunRules in [played, loaded]:
		rules.submit(PassTime.new(300))
		assert_eq(rules.state.facts.count(FactTypes.ROAD_TRAVELLED), 1)
		assert_eq(rules.carriage_node(), ContentFixture.NEAR)
	assert_eq(var_to_str(loaded.state.to_dict()), var_to_str(played.state.to_dict()))


# Two saves of version 16 are out there: from before the wheel's times (#174) and
# from after. Both open standing where they were, with nothing to arrive at.
func test_a_version_16_run_opens_standing_at_its_point() -> void:
	for wheel: bool in [false, true]:
		var data: Dictionary = str_to_var(RunSave.to_text(_run_on_the_map(_map_content()).state))
		data["save_version"] = 16
		data["run"]["facts"] = data["run"]["facts"].filter(func(fact: Dictionary) -> bool: return fact["type"] != String(FactTypes.ROAD_TAKEN))
		for field: String in ["road", "road_to", "road_steps", "road_left", "road_lit"]:
			assert_true((data["run"] as Dictionary).erase(field), field)
		data["run"]["approach_steps"] = 40
		data["run"]["watching_steps"] = 7
		if not wheel:
			data["run"].erase("approach_steps")
			data["run"].erase("watching_steps")
		var back := RunSave.from_text(var_to_str(data))
		assert_not_null(back)
		if back == null:
			continue
		assert_eq(back.watching_steps, 7 if wheel else 0)
		assert_eq(back.pursuit.distance, 260 if wheel else 0)
		var rules := RunRules.new(_map_content(), back)
		var node := rules.carriage_node()
		var arrivals := back.facts.count(FactTypes.ROAD_TRAVELLED)
		assert_false(rules.on_road())
		rules.submit(PassTime.new(1000))
		assert_eq(rules.carriage_node(), node)
		assert_eq(back.facts.count(FactTypes.ROAD_TRAVELLED), arrivals)


func test_a_road_that_cannot_be_is_rejected() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var standing := RunSave.to_text(rules.state)
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	var riding := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(riding))
	var cases: Array[Array] = [
		[riding, "road", ""], [riding, "road", 3], [riding, "road_to", ""], [riding, "road_to", String(ContentFixture.GATE)],
		[riding, "road_left", 0], [riding, "road_left", -1], [riding, "road_left", 11], [riding, "road_left", 1.5],
		[riding, "road_steps", RunSave.MOST_TIME_OF_DAY + 1], [riding, "road_lit", 1],
		[standing, "road", "road.test.gate_near"], [standing, "road_to", "map_node.test.near"],
		[standing, "road_left", 5], [standing, "road_steps", 5], [standing, "road_lit", true],
	]
	for case: Array in cases:
		var data: Dictionary = str_to_var(case[0])
		data["run"][case[1]] = case[2]
		assert_null(RunSave.from_text(var_to_str(data)), "%s = %s was accepted" % [case[1], case[2]])
	for field: String in ["road", "road_to", "road_steps", "road_left", "road_lit", "watching_steps", "pursuit"]:
		var data: Dictionary = str_to_var(riding)
		data["run"].erase(field)
		assert_null(RunSave.from_text(var_to_str(data)), "%s missing was accepted" % field)


# Card #157: whoever was at the wheel keeps the seconds he had left, and the count
# a road or the refuge still carried from the last stop brings nobody.
func test_a_version_17_run_keeps_the_wheels_approach_only_where_it_counted() -> void:
	var standing := RunRules.start(_map_content(), BIG_SEED)
	standing.submit(EnterRegion.new(ContentFixture.REGION))
	var riding := RunRules.start(_map_content(), BIG_SEED)
	riding.submit(EnterRegion.new(ContentFixture.REGION))
	riding.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	var refuge := RunRules.start(_map_content(), BIG_SEED)
	for case: Array in [
		[standing, 0, Pursuit.AWAY, 0], [standing, 120, Pursuit.COMING, 180], [standing, 300, Pursuit.COMING, 100],
		[riding, 120, Pursuit.AWAY, 0], [refuge, 120, Pursuit.AWAY, 0],
	]:
		var data: Dictionary = str_to_var(RunSave.to_text((case[0] as RunRules).state))
		data["save_version"] = 17
		data["run"].erase("pursuit")
		data["run"]["rngs"].erase("ringmaster")
		data["run"]["approach_steps"] = case[1]
		var back := RunSave.from_text(var_to_str(data))
		assert_not_null(back)
		if back == null:
			continue
		assert_eq([back.pursuit.phase, back.pursuit.distance], [case[2], case[3]])
		assert_eq(back.rngs.get_rng(RunRngs.RINGMASTER).state, RunRngs.fresh_state(BIG_SEED, RunRngs.RINGMASTER))
		assert_false((back.to_dict()).has("approach_steps"))


func test_a_pursuit_that_cannot_be_is_rejected() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	var refuge := RunSave.to_text(rules.state)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	var alone := RunSave.to_text(rules.state)
	rules.state.pursuit.come(500)
	var coming := RunSave.to_text(rules.state)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.state.pursuit.watched = true
	rules.state.pursuit.bow(140)
	var bowing := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(coming))
	assert_not_null(RunSave.from_text(bowing))
	for case: Array in [
		[alone, "distance", 5], [alone, "left", 5], [alone, "bows", 1], [alone, "phase", "coming"], [alone, "phase", "lost"], [alone, "phase", 3],
		[alone, "watched", true], [refuge, "watched", true],
		[coming, "distance", 0], [coming, "distance", -1], [coming, "distance", 1.5], [coming, "distance", RunSave.MOST_TIME_OF_DAY + 1],
		[coming, "left", 5], [coming, "phase", "bowing"], [coming, "phase", "resting"], [coming, "phase", "away"],
		[bowing, "left", 0], [bowing, "bows", 0], [bowing, "phase", "coming"], [bowing, "watched", 1],
	]:
		var data: Dictionary = str_to_var(case[0])
		data["run"]["pursuit"][case[1]] = case[2]
		assert_null(RunSave.from_text(var_to_str(data)), "%s = %s was accepted" % [case[1], case[2]])
	# A look from the refuge's own door.
	var at_refuge := RunRules.start(_map_content(), BIG_SEED)
	at_refuge.submit(EnterPost.new(RunState.POST_DOOR))
	at_refuge.state.pursuit.watched = true
	assert_null(RunSave.from_text(RunSave.to_text(at_refuge.state)))
	# The wheel's count of version 17 is checked before it is turned into this.
	for count: Variant in [-5, "x", null]:
		var older: Dictionary = str_to_var(alone)
		older["save_version"] = 17
		older["run"].erase("pursuit")
		older["run"]["approach_steps"] = count
		assert_null(RunSave.from_text(var_to_str(older)), "approach_steps = %s was accepted" % count)
	# Behind a carriage that is at the refuge.
	var home: Dictionary = str_to_var(refuge)
	home["run"]["pursuit"] = (str_to_var(coming) as Dictionary)["run"]["pursuit"]
	assert_null(RunSave.from_text(var_to_str(home)))


# Card #160: he may wait at the carriage with the road just over, and nowhere else
# may a road have nothing left. Card #180: a run says how it ended.
func test_a_wait_at_the_carriage_that_cannot_be_is_rejected() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	rules.state.pursuit.reach(80, 920)
	rules.state.road_left = 0
	var waiting := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(waiting))
	rules.state.pursuit.left = 0
	rules.state.facts.record(FactTypes.RUN_ENDED, 1, {"ending": FactTypes.PLAYER_TAKEN})
	var ended := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(ended))
	for case: Array in [[waiting, "left", 0], [waiting, "distance", 0], [waiting, "phase", "resting"], [ended, "phase", "resting"]]:
		var data: Dictionary = str_to_var(case[0])
		data["run"]["pursuit"][case[1]] = case[2]
		assert_null(RunSave.from_text(var_to_str(data)), "%s = %s was accepted" % [case[1], case[2]])
	for args: Dictionary in [{}, {"ending": "nothing"}, {"ending": 3}]:
		var data: Dictionary = str_to_var(ended)
		data["run"]["facts"][-1]["args"] = args
		assert_null(RunSave.from_text(var_to_str(data)), "%s was accepted" % args)


func test_a_version_18_run_ended_by_the_last_night_and_goes_on_being_pursued() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.state.pursuit.come(500)
	var coming: Dictionary = str_to_var(RunSave.to_text(rules.state))
	coming["save_version"] = 18
	var back := RunSave.from_text(var_to_str(coming))
	assert_not_null(back)
	assert_eq(back.pursuit.distance, 500)
	rules.submit(ReturnToRefuge.new())
	rules.state.facts.record(FactTypes.RUN_ENDED, 1, {"ending": FactTypes.LAST_NIGHT})
	var over: Dictionary = str_to_var(RunSave.to_text(rules.state))
	over["save_version"] = 18
	over["run"]["facts"][-1]["args"] = {}
	back = RunSave.from_text(var_to_str(over))
	assert_not_null(back)
	if back != null:
		assert_eq(RunRules.new(_map_content(), back).ending(), FactTypes.LAST_NIGHT)


func test_a_version_19_run_opens_with_the_carousel_at_rest() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.state.turn_steps = 7
	var data: Dictionary = str_to_var(RunSave.to_text(rules.state))
	assert_eq(RunSave.from_text(var_to_str(data)).turn_steps, 7)
	for wrong: Variant in [-1, "7", RunSave.MOST_TIME_OF_DAY + 1]:
		var broken := data.duplicate(true)
		broken["run"]["turn_steps"] = wrong
		assert_null(RunSave.from_text(var_to_str(broken)), "%s was accepted" % wrong)
	data["save_version"] = 19
	data["run"].erase("turn_steps")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.turn_steps, 0)


# REGRESSÃO — review of #157: a visitor the catalog no longer has stays at the door
# in the state, and covers nothing for the rules. The save refused a look then, and
# the run was lost.
func test_a_look_saved_with_a_visitor_gone_from_the_catalog_opens() -> void:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.state.visitors[&"visitor.gone"] = VisitorInstance.new(&"visitor.gone", VisitorInstance.HUMAN, VisitorInstance.OUTSIDE)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	assert_true(rules.submit(WatchRoad.new()))
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back)
	if back != null:
		assert_true(back.pursuit.watched)


# Card #162: who keeps watch comes back as they were, and an older run has nobody.
func test_a_version_20_run_opens_with_nobody_at_the_watch() -> void:
	var rules := _with_a_lookout()
	rules.state.lookout.saw = Lookout.NEAR
	var data: Dictionary = str_to_var(RunSave.to_text(rules.state))
	var same := RunSave.from_text(var_to_str(data))
	assert_not_null(same)
	if same != null:
		assert_eq(same.lookout.to_dict(), rules.state.lookout.to_dict())
	data["save_version"] = 20
	data["run"].erase("lookout")
	data["run"]["rngs"].erase("lookout")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.lookout.to_dict(), Lookout.new().to_dict())
		assert_eq(back.rngs.get_rng(RunRngs.LOOKOUT).state, RunRngs.fresh_state(BIG_SEED, RunRngs.LOOKOUT))


func test_a_watch_that_cannot_be_is_rejected() -> void:
	var rules := _with_a_lookout()
	var text := RunSave.to_text(rules.state)
	assert_not_null(RunSave.from_text(text))
	for case: Array in [
		["visitor", "visitor.nobody"], ["visitor", 3], ["left", 0], ["left", -1], ["left", 1.5], ["left", RunSave.MOST_TIME_OF_DAY + 1],
		["saw", "a ghost"], ["saw", null],
	]:
		var data: Dictionary = str_to_var(text)
		data["run"]["lookout"][case[0]] = case[1]
		assert_null(RunSave.from_text(var_to_str(data)), "%s = %s was accepted" % case)
	# Outside, at the refuge, a sight of nobody's, and a word that is none.
	var outside: Dictionary = str_to_var(text)
	outside["run"]["visitors"]["visitor.knocker"]["place"] = "away"
	var nobody: Dictionary = str_to_var(text)
	nobody["run"]["lookout"] = {"visitor": "", "left": 5, "saw": "near"}
	var home: Dictionary = str_to_var(RunSave.to_text(RunRules.start(_map_content(), BIG_SEED).state))
	home["run"]["lookout"]["left"] = 5
	var told: Dictionary = str_to_var(text)
	told["run"]["facts"].append({"type": "lookout_told", "day": 1, "args": {"visitor": "visitor.knocker", "sight": "a ghost"}})
	for data: Dictionary in [outside, nobody, home, told]:
		assert_null(RunSave.from_text(var_to_str(data)))


# One the catalog no longer has rides no more, and nobody is left at the watch.
func test_a_lookout_gone_from_the_catalog_is_nobody() -> void:
	var rules := _with_a_lookout()
	var gone := VisitorInstance.new(&"visitor.gone", VisitorInstance.HUMAN, VisitorInstance.INSIDE)
	rules.state.visitors[&"visitor.gone"] = gone
	rules.state.lookout.visitor = &"visitor.gone"
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back)
	if back != null:
		assert_eq(RunRules.new(_map_content(), back).lookout(), &"")


# Card #196: an older run may have a copy from here on, drawn as a new one of its seed.
func test_a_version_22_run_opens_with_the_generator_of_the_copies() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = 22
	data["run"]["rngs"].erase("copy")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.rngs.get_rng(RunRngs.COPY).state, RunRngs.fresh_state(BIG_SEED, RunRngs.COPY))


# Card #196: the same for the impostor who does not know.
func test_a_version_23_run_opens_with_the_generator_of_the_unaware() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = 23
	data["run"]["rngs"].erase("unaware")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.rngs.get_rng(RunRngs.UNAWARE).state, RunRngs.fresh_state(BIG_SEED, RunRngs.UNAWARE))


# Card #196: the same for the two who knock together.
func test_a_version_24_run_opens_with_the_generator_of_the_pair() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["save_version"] = 24
	data["run"]["rngs"].erase("pair")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.rngs.get_rng(RunRngs.PAIR).state, RunRngs.fresh_state(BIG_SEED, RunRngs.PAIR))


func test_a_night_decided_for_nothing_known_is_refused() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_played_run().state))
	data["run"]["facts"].append({"type": "night_decided", "day": 1, "args": {"visitor": "visitor.knocker", "choice": "stays"}})
	assert_not_null(RunSave.from_text(var_to_str(data)))
	data["run"]["facts"][-1]["args"]["choice"] = "sleeps"
	assert_null(RunSave.from_text(var_to_str(data)))


func _with_a_lookout() -> RunRules:
	var rules := RunRules.start(_map_content(), BIG_SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.state.visitors[&"visitor.knocker"].place = VisitorInstance.INSIDE
	rules.state.lookout.post(&"visitor.knocker", 40)
	return rules
