# The map held in the hands (card #137): what the screen of the map draws on the
# sheet, and the sheet itself. How it looks is checked by eye in captures; here,
# what a change could break unseen.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261222
const FEIRA := &"region.feira"

var _saved_content: ContentDB
var _saved_rules: RunRules
var _defs: Array[Resource]


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


# The gate's drawing goes from pencil to ink as the carriage gets there, and
# the places a road away appear in pencil.
func test_a_place_is_blank_then_a_study_then_in_ink() -> void:
	var main := await _main_with_map()
	var paper := _sheet(main).paper
	assert_eq(paper.known, _known([0, 0, 0, 0, 1]))
	assert_eq(_sheet(main).carriage, Vector2.INF, "a carriage is marked at the refuge")
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open(main)
	assert_eq(paper.known, _known([1, 1, 0, 0, 2]))
	assert_ne(_sheet(main).carriage, Vector2.INF)


# The game only logs what the catalog refuses, and still opens the map.
func test_a_drawing_the_sheet_does_not_have_leaves_the_map_open() -> void:
	var main := await _main_with_map()
	var paper := _sheet(main).paper
	assert_eq((autofree(MapPaper.new()) as MapPaper).known.size(), ContentDB.MAP_DRAWINGS, "the catalog and the sheet count other drawings")
	(ContentFixture.find(_defs, ContentFixture.GATE) as MapNodeDef).drawing = ContentDB.MAP_DRAWINGS
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open(main)
	assert_eq(paper.known, _known([1, 1, 0, 0, 0]))
	assert_eq(paper.names.size(), 3, "the places after it are gone")


func test_a_road_is_dashed_until_the_carriage_rides_it() -> void:
	var main := await _main_with_map()
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open(main)
	assert_eq(_ridden(main).count(true), 0)
	assert_gt(_ridden(main).size(), 0)
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	await _open(main)
	assert_eq(_ridden(main).count(true), 0, "the road is inked before its end")
	Ride.arrive(Game)
	await _open(main)
	assert_eq(_ridden(main).count(true), 1)


# Card #156: the ring goes along the road with the carriage, either way.
func test_the_ring_rides_along_the_road() -> void:
	var main := await _main_with_map()
	Game.content.road(ContentFixture.GATE_NEAR).seconds = 100
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open(main)
	var gate := _sheet(main).carriage
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	Game.submit(PassTime.new(250))
	await _open(main)
	var quarter := _sheet(main).carriage
	Game.submit(PassTime.new(500))
	await wait_process_frames(2)
	var late := _sheet(main).carriage
	Ride.arrive(Game)
	await _open(main)
	var near := _sheet(main).carriage
	assert_lt(gate.distance_to(quarter), near.distance_to(quarter))
	assert_lt(near.distance_to(late), gate.distance_to(late))
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	Game.submit(PassTime.new(250))
	await _open(main)
	assert_lt(near.distance_to(_sheet(main).carriage), gate.distance_to(_sheet(main).carriage), "the way back begins at the far end")


func test_the_sheet_goes_up_and_down_with_the_map() -> void:
	var main := await _main_with_map()
	assert_true(_sheet(main).raised)
	main.get_node("Interface/Map").hide()
	await wait_process_frames(2)
	assert_false(_sheet(main).raised)
	await wait_seconds(MapSheet.RAISE_SECONDS + 0.2)
	assert_false(_sheet(main).visible, "the lowered sheet is still drawn")


# With the lantern in hand, it stood through the sheet.
func test_the_lantern_in_hand_goes_down_while_both_hands_hold_the_map() -> void:
	var main := await _main_with_map()
	var carriage := main.get_node("WorldView/World/Carriage")
	var lantern := carriage.get_node("%Lantern") as Node3D
	var fist := carriage.get_node("%Fist") as Node3D
	main.get_node("Interface/Map").hide()
	carriage.set(&"lantern_in_hand", true)
	await wait_process_frames(3)
	var carried := lantern.global_position.y
	assert_true(fist.visible)
	main.get_node("Interface/Map").show()
	await wait_process_frames(3)
	assert_lt(lantern.global_position.y, carried - 0.2)
	assert_false(fist.visible, "a third hand holds the lantern")


# REGRESSÃO — review of #137: at the door and the window the lantern has places
# of its own, where it stayed up through the sheet with the fist round it; and
# the right hand stayed at the door, a third one.
func test_no_third_hand_stays_up_at_a_post_with_the_map_open() -> void:
	for post: StringName in [RunState.POST_DOOR, RunState.POST_WINDOW]:
		var main := await _main_with_map()
		var carriage := main.get_node("WorldView/World/Carriage")
		main.get_node("Interface/Map").hide()
		# Held out at the window by the search, it has left the hand (posts.gd).
		carriage.set(&"lantern_in_hand", post == RunState.POST_DOOR)
		Game.rules.state.post = post
		carriage.call(&"approach_door", post == RunState.POST_DOOR)
		carriage.set(&"_lantern_raised", post == RunState.POST_DOOR)
		carriage.set(&"_lantern_at_window", post == RunState.POST_WINDOW)
		carriage.call(&"_settle", 1.0)
		assert_true((carriage.get_node("%Fist") as Node3D).visible, "nothing is held at %s: the test proves nothing" % post)
		carriage.set(&"hands_on_map", true)
		carriage.call(&"_settle", 1.0)
		assert_false((carriage.get_node("%Fist") as Node3D).visible, "a fist at %s" % post)
		assert_false((carriage.get(&"_hand") as Node3D).visible, "the right hand at %s" % post)
		var eyes := carriage.get_node("Walker/Eyes") as Camera3D
		var lantern := carriage.get_node("%Lantern") as Node3D
		if post == RunState.POST_DOOR:
			assert_lt(eyes.to_local(lantern.global_position).y, -0.3, "the lantern is still raised at the door")
		carriage.set(&"hands_on_map", false)
		carriage.call(&"_settle", 1.0)
		assert_true((carriage.get_node("%Fist") as Node3D).visible, "the lantern did not come back at %s" % post)
		main.free()


# REGRESSÃO — review of #137: crouched, the lowered lantern went under the floor.
func test_the_lowered_lantern_stays_over_the_floor() -> void:
	var main := await _main_with_map()
	var carriage := main.get_node("WorldView/World/Carriage")
	var walker := carriage.get_node("Walker") as CabinWalker
	carriage.set(&"lantern_in_hand", true)
	walker.toggle_crouch()
	walker.place_eyes(2.0)
	for pitch: float in [0.0, -0.8]:
		walker.angles.x = pitch
		walker.place_eyes(0.0)
		carriage.call(&"_settle", 1.0)
		var over := (carriage.get_node("%Lantern") as Node3D).global_position.y - walker.global_position.y
		assert_gt(over, 0.13, "looking %s, the lantern is in the floor" % pitch)


# REGRESSÃO — review of #137: the window's lens is narrower (42°), and the sheet
# did not fit in it; and the names, placed once, were off while the lens changed.
func test_the_sheet_and_its_names_stay_put_in_any_lens() -> void:
	var eyes := Camera3D.new()
	add_child_autofree(eyes)
	eyes.current = true
	var sheet := MapSheet.new()
	eyes.add_child(sheet)
	sheet.raised = true
	sheet._process(MapSheet.RAISE_SECONDS)
	var spots: Array[Vector2] = [Vector2.ZERO, MapPaper.SHEET, Vector2(100, 300)]
	eyes.fov = 70.0
	var at := spots.map(sheet.to_screen)
	var screen := Rect2(Vector2.ZERO, eyes.get_viewport().get_visible_rect().size)
	for fov: float in [70.0, 55.0, 42.0]:
		eyes.fov = fov
		sheet._process(0.0)
		for i: int in spots.size():
			var place := sheet.global_transform * sheet._bend(spots[i] / MapPaper.SHEET - Vector2(0.5, 0.5))
			var drawn := eyes.unproject_position(place)
			assert_almost_eq(drawn, at[i], Vector2(0.5, 0.5), "drawn elsewhere at %s°" % fov)
			assert_almost_eq(sheet.to_screen(spots[i]), at[i], Vector2(0.5, 0.5), "written elsewhere at %s°" % fov)
			assert_true(screen.has_point(drawn), "off the screen at %s°" % fov)


# REGRESSÃO — card #137, seen by Matheus: a finger came through the parchment. Past the reach of the thumb, nothing of a
# hand is before the sheet.
func test_no_finger_comes_through_the_sheet() -> void:
	var sheet := MapSheet.new()
	add_child_autofree(sheet)
	var reach := 0.5 - 0.055 / MapSheet.SIZE.x
	var checked := 0
	for hand: Node3D in sheet._hands:
		for mesh: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
			if mesh.name == "AccentCover":
				continue
			var to_sheet := hand.transform * _within(mesh, hand)
			for surface: int in mesh.mesh.get_surface_count():
				for corner: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var spot := to_sheet * corner
					var at := Vector2(spot.x / MapSheet.SIZE.x, -spot.y / MapSheet.SIZE.y)
					if absf(at.x) < reach:
						checked += 1
						if spot.z > sheet._bend(at).z:
							fail_test("a finger comes through at %s" % at)
							return
	assert_gt(checked, 100, "no finger reaches behind the sheet")


func test_a_road_stops_short_of_the_names() -> void:
	var paper := MapPaper.new()
	autofree(paper)
	paper.names = [Rect2(40, -10, 20, 20)]
	var stretches := paper._clear_of_names(PackedVector2Array([
		Vector2(0, 0), Vector2(20, 0), Vector2(50, 0), Vector2(70, 0), Vector2(90, 0)]))
	assert_eq(stretches, [PackedVector2Array([Vector2(0, 0), Vector2(20, 0)]), PackedVector2Array([Vector2(70, 0), Vector2(90, 0)])])


# Every road of the Feira shows some of itself between the names, from the
# gate, or the player would not see that it is there.
func test_no_road_of_the_feira_hides_under_the_names() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	for trip: int in 3:
		await _open(main)
		var paper := _sheet(main).paper
		assert_eq(paper.roads.size(), [5, 10, 6][trip])
		for road: Dictionary in paper.roads:
			var seen := 0
			for i: int in 41:
				if not paper._under_name(MapPaper.along(road["from"], road["bend"], road["to"], i / 40.0)):
					seen += 1
			assert_gt(seen, 24, "expedition %d: %s goes along under a name" % [trip + 1, road])
		# The map of the next expedition is the one held at the refuge.
		Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
		Game.state_changed.emit()


# What the carriage did not take is struck out, and only that (card #167).
func test_the_way_left_behind_is_struck_out() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	assert_eq(_left(main), 0)
	Game.submit(EnterRegion.new(FEIRA))
	await _open(main)
	assert_eq(_left(main), 0)
	Game.submit(TravelRoad.new(&"road.feira.to_wreck"))
	await _open(main)
	assert_eq(_left(main), 2)


# The last expedition does not leave a piece of the show behind, and says why (card #171).
func test_the_map_says_why_the_carriage_stands_still() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	for trip: int in 2:
		Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	Game.submit(EnterRegion.new(FEIRA))
	Ride.take(Game, &"road.feira.to_wreck")
	await _open(main)
	var why := main.get_node("Interface/Map").get("_note") as Label
	assert_true(why.is_visible_in_tree())
	assert_eq(why.text, "ui.map.piece_holds")
	for entry: StopFindDef in Game.rules._finds_here():
		if entry.find.show_piece != &"":
			Game.rules._collect_find(Game.rules.current_stop(), entry.find.id)
	Game.state_changed.emit()
	await wait_process_frames(2)
	assert_false(why.is_visible_in_tree())


# Card #170: with the flame out the parchment is bare, on the road too, and comes back with it.
func test_in_the_dark_the_sheet_shows_nothing() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	Game.submit(EnterRegion.new(FEIRA))
	Game.submit(TravelRoad.new(&"road.feira.to_wreck"))
	var sheet := _sheet(main)
	await _open(main)
	assert_ne(sheet.carriage, Vector2.INF)
	assert_gt(sheet.paper.roads.size(), 0)
	Game.submit(PutOutLantern.new())
	await wait_process_frames(3)
	assert_eq(sheet.carriage, Vector2.INF)
	assert_eq(sheet.paper.roads.size(), 0)
	assert_eq(sheet.paper.known.max(), 0.0)
	assert_false(sheet.lit)
	Game.submit(LightLantern.new())
	await wait_process_frames(3)
	assert_gt(sheet.paper.roads.size(), 0)
	assert_true(sheet.lit)


func test_the_caption_is_read_above_the_open_map() -> void:
	var main := await _main_with_map()
	var caption := main.get_node("Interface/JourneyCaption") as Label
	caption.text = "x"
	caption.visible = true
	await wait_process_frames(2)
	var screen := Rect2(Vector2.ZERO, caption.get_parent_area_size())
	assert_true(screen.encloses(caption.get_global_rect()), "the caption is off the screen")
	assert_lt(caption.get_global_rect().end.y, 40.0)
	main.get_node("Interface/Map").hide()
	await wait_process_frames(2)
	assert_gt(caption.get_global_rect().position.y, 200.0)


func _main_with_map() -> Node:
	var defs := ContentFixture.region()
	var drawings := {ContentFixture.NEAR: 0, ContentFixture.SIDE: 1, ContentFixture.FAR: 2, ContentFixture.GATE: 4}
	for def: Resource in defs:
		if def is MapNodeDef:
			(def as MapNodeDef).drawing = drawings.get((def as MapNodeDef).id, -1)
	_defs = defs
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	return await _main_open()


func _main_open() -> Node:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	await _open(main)
	return main


func _open(main: Node) -> void:
	main.get_node("Interface/Map").show()
	await wait_process_frames(3)


func _sheet(main: Node) -> MapSheet:
	return main.find_child("MapSheet", true, false) as MapSheet


func _ridden(main: Node) -> Array:
	return _sheet(main).paper.roads.map(func(road: Dictionary) -> bool: return road["ridden"])


func _left(main: Node) -> int:
	return _sheet(main).paper.roads.filter(func(road: Dictionary) -> bool: return road["left"]).size()


func _known(states: Array) -> Array[float]:
	var known: Array[float] = []
	known.assign(states)
	return known


func _within(node: Node3D, top: Node3D) -> Transform3D:
	var all := Transform3D.IDENTITY
	var at := node
	while at != top:
		all = at.transform * all
		at = at.get_parent() as Node3D
	return all


func test_the_icons_leave_room_for_names_crosses_and_the_moving_ring() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	for trip: int in 3:
		await _open(main)
		var expected := {"to_wreck": "finds", "to_people": "people"}
		if trip == 1:
			expected.merge({"turnoff_back": "early_return", "turnoff_fork": "dark", "fork_wheel": "calm"})
		_check_icons(_sheet(main).paper, expected)
		Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
		Game.state_changed.emit()


func test_a_rumor_does_not_give_away_a_hidden_road() -> void:
	var main := await _main_with_map()
	Game.content.road(ContentFixture.NEAR_FAR).kind = &"dark"
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.submit(HearRumor.new(ContentFixture.RUMOR_FAR))
	await _open(main)
	assert_eq(_icons(_sheet(main).paper), {})
	Ride.take(Game, ContentFixture.GATE_NEAR)
	await _open(main)
	assert_eq(_icons(_sheet(main).paper), {"near_far": "road_dark.png"})


func test_the_masks_wait_for_the_crowd_to_come_into_view() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	var main := await _main_open()
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	Game.submit(EnterRegion.new(FEIRA))
	assert_true(Ride.take(Game, &"road.feira.to_wreck"))
	assert_true(Ride.take(Game, &"road.feira.wreck_turnoff"))
	assert_true(Ride.take(Game, &"road.feira.turnoff_fork"))
	await _open(main)
	var paper := _sheet(main).paper
	assert_false(_icons(paper).has("fork_camp"))
	assert_true(Game.submit(TravelRoad.new(&"road.feira.fork_camp")))
	assert_true(Game.rules.siege_ahead())
	await _open(main)
	_check_icons(paper, {"to_wreck": "finds", "to_people": "people", "turnoff_back": "early_return",
		"turnoff_fork": "dark", "fork_wheel": "calm", "fork_camp": "siege"})
	Ride.arrive(Game)
	await _open(main)
	assert_eq(_icons(paper).get("fork_camp"), "road_siege.png")


func _icons(paper: MapPaper) -> Dictionary:
	var icons := {}
	for road: Dictionary in paper.roads:
		var icon := road.get("icon") as Texture2D
		if icon != null:
			icons[String(road["id"]).get_slice(".", 2)] = icon.resource_path.get_file()
	return icons


func _check_icons(paper: MapPaper, expected: Dictionary) -> void:
	var files := {}
	for key: String in expected:
		files[key] = "road_%s.png" % expected[key]
	assert_eq(_icons(paper), files)
	var used: Array[Rect2] = paper.names.duplicate()
	for road: Dictionary in paper.roads:
		if road.get("icon") == null:
			continue
		var box: Rect2 = road["icon_rect"]
		assert_true(Rect2(Vector2.ZERO, MapPaper.SHEET).encloses(box))
		for other: Rect2 in used:
			assert_false(box.intersects(other), "%s overlaps %s" % [road["id"], other])
		used.append(box)
		for path: Dictionary in paper.roads:
			for i: int in 41:
				var at := MapPaper.along(path["from"], path["bend"], path["to"], i / 40.0)
				if box.grow_individual(22, 15, 22, 15).has_point(at):
					fail_test("%s meets the ring on %s at %s" % [road["id"], path["id"], at])
					break
