# The map scene of card #54: it shows only what the core answers (the points
# seen, the roads known, the carriage, the notes of the rumors heard) and, since
# card #170, takes the carriage nowhere (test_map_on_nail.gd). The catalog is the small region of ContentFixture, so
# content added to the Feira does not break these tests. The Game autoload is
# shared by every test file, so its catalog and run are put back after this one.
# The sheet in the hands is in test_map_sheet.gd (card #137).
extends GutTest

const MAP_SCENE := "res://game/map/map.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261216
const DOOR_SCENE := "res://game/door/door.tscn"
const Map := preload("res://game/map/map.gd")

var _map: Control
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected: start_run cut the saved run from Game's signals, and a
# run that no longer speaks through them leaves every later scene unrefreshed
# (review of #54).
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.content = ContentFixture.db(ContentFixture.region())
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	_map = (load(MAP_SCENE) as PackedScene).instantiate()
	add_child_autofree(_map)


# The key that takes it from the nail hangs it back, and so does the one that leaves any
# post, and cancel.
func test_each_way_of_putting_it_away_closes_the_map() -> void:
	assert_false(_map.visible)
	_map._unhandled_input(_action(&"interact"))
	assert_false(_map.visible, "the map opened by itself")
	for action: StringName in [&"interact", &"leave_post", &"ui_cancel"]:
		await _open()
		_map._unhandled_input(_action(action))
		assert_false(_map.visible, action)


# A map that let the mouse through would click on the world under it.
func test_the_open_map_catches_the_cursor() -> void:
	assert_eq(_map.mouse_filter, Control.MOUSE_FILTER_STOP)


func test_at_the_refuge_it_shows_the_entry() -> void:
	await _open()
	assert_eq(_label("RegionName").text, "region.test.name")
	assert_eq(_place_names(), ["map_node_test_gate"])


func test_it_shows_more_as_the_carriage_goes() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	assert_eq(_place_names(), ["map_node_test_gate", "map_node_test_near", "map_node_test_side"])
	Ride.take(Game, ContentFixture.GATE_NEAR)
	await _open()
	assert_has(_place_names(), "map_node_test_far")


# Card #170: nothing on it is pressed, so no road is taken from it.
func test_nothing_on_the_map_can_be_pressed() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	assert_eq(_map.find_children("*", "Button", true, false), [])


# Card #170: it needs light. The names go with the flame, and it says why.
func test_in_the_dark_it_cannot_be_read() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	var places := _map.find_child("Places", true, false) as Control
	await _open()
	assert_true(places.visible)
	assert_false(_label("Note").visible)
	Game.submit(PutOutLantern.new())
	await wait_process_frames(2)
	assert_false(places.visible, "read with no flame")
	assert_eq(_label("Note").text, "ui.map.too_dark")
	assert_true(_label("Note").visible)
	Game.submit(LightLantern.new())
	await wait_process_frames(2)
	assert_true(places.visible)


func test_a_heard_rumor_shows_its_point_and_its_note() -> void:
	Game.submit(HearRumor.new(ContentFixture.RUMOR_FAR))
	await _open()
	assert_has(_place_names(), "map_node_test_far")
	var note := _map.find_child("rumor_test_far", true, false) as Label
	assert_not_null(note, "the rumor has no note on the map")
	assert_eq(note.text, "%s.note" % ContentFixture.RUMOR_FAR)


# REGRESSÃO — review of #83, finding 1: the plank theme gave the names an ink that could not
# be read on the parchment.
func test_a_place_name_reads_on_the_parchment() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	var ink := _place(ContentFixture.NEAR).get_theme_color(&"font_color")
	assert_gt(Map.PARCHMENT.get_luminance() - ink.get_luminance(), 0.2, "it fades into the parchment")


# REGRESSÃO — review of #54, block 3: under the open map the door kept its
# shortcuts (Space held the door, F opened it unseen), the look keys turned the
# view, and closing the map left no button with the focus.
func test_the_open_map_puts_the_door_and_the_view_to_rest_until_it_closes() -> void:
	# Someone knocks, so the player has a door to stand at (card #88): walking,
	# no door button holds the focus at all.
	var defs := ContentFixture.region()
	defs.append(ContentFixture.visitor(&"visitor.knocker"))
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var map: Control = main.get_node("Interface/Map")
	var door: Control = main.get_node("Interface/Door")
	var walker := main.get_node("WorldView/World/Carriage/Walker") as CabinWalker
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	assert_true((main.get_node("Posts") as CabinPosts).enter(RunState.POST_DOOR), "the player could not go to the door")
	map.show()
	await get_tree().process_frame
	assert_false(door.visible, "the door's shortcuts act under the map")
	assert_true(walker.covered, "the player walks and looks under the map")
	map.hide()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(door.visible)
	assert_false(walker.covered)
	var focused := get_viewport().gui_get_focus_owner()
	assert_true(focused != null and door.is_ancestor_of(focused), "no door button took the focus back")


func test_the_main_scene_draws_the_map_over_the_door() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var map := main.get_node_or_null("Interface/Map")
	assert_not_null(map, "main scene has no Interface/Map")
	assert_gt(map.get_index(), main.get_node("Interface/Door").get_index(), "the door would cover the map")


# The way home is the ropes' (card #170): the
# door offers none, from the entry or from the middle of the map.
func test_the_door_offers_no_way_back() -> void:
	var door: Control = (load(DOOR_SCENE) as PackedScene).instantiate()
	add_child_autofree(door)
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	assert_null(door.find_child("ReturnButton", true, false), "the door sends the carriage home")


# Until the refuge (#50), a run the main scene starts has every rumor heard.
func test_a_run_the_main_scene_starts_has_the_rumors_heard() -> void:
	Game.rules = null
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	assert_eq(Game.rules.heard_rumors(ContentFixture.REGION), [ContentFixture.RUMOR_FAR, ContentFixture.RUMOR_SIDE])


func _open() -> void:
	_map.show()
	await get_tree().process_frame


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _place_names() -> Array[String]:
	var names: Array[String] = []
	for child: Node in _map.find_child("Places", true, false).get_children():
		if String(child.name).begins_with("map_node"):
			names.append(String(child.name))
	names.sort()
	return names


func _place(node_id: StringName) -> Label:
	return _map.find_child(String(node_id).replace(".", "_"), true, false) as Label


func _label(label_name: String) -> Label:
	return _map.find_child(label_name, true, false) as Label
