# The map held in the hands (card #137): what the screen of the map draws on the
# sheet, and the sheet itself. How it looks is checked by eye in captures; here,
# what a change could break unseen.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261222
const FEIRA := &"region.feira"

var _saved_content: ContentDB
var _saved_rules: RunRules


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


func test_a_road_is_dashed_until_the_carriage_rides_it() -> void:
	var main := await _main_with_map()
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open(main)
	assert_eq(_ridden(main).count(true), 0)
	assert_gt(_ridden(main).size(), 0)
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	await _open(main)
	assert_eq(_ridden(main).count(true), 1)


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
	Game.submit(EnterRegion.new(FEIRA))
	await _open(main)
	var paper := _sheet(main).paper
	assert_eq(paper.roads.size(), 2)
	for road: Dictionary in paper.roads:
		var seen := 0
		for i: int in 41:
			if not paper._under_name(MapPaper.along(road["from"], road["bend"], road["to"], i / 40.0)):
				seen += 1
		assert_gt(seen, 30, "%s goes along under a name" % road)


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
