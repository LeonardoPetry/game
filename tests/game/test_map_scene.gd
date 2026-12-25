# The map scene of card #54: it shows only what the core answers (the points
# seen, the roads known, the carriage, the notes of the rumors heard) and turns
# a pick into a command. The catalog is the small region of ContentFixture, so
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


func test_the_map_opens_and_closes_with_its_action() -> void:
	assert_false(_map.visible)
	_map._unhandled_input(_action(&"map_toggle"))
	assert_true(_map.visible)
	_map._unhandled_input(_action(&"map_toggle"))
	assert_false(_map.visible)


func test_cancel_closes_the_open_map() -> void:
	await _open()
	_map._unhandled_input(_action(&"ui_cancel"))
	assert_false(_map.visible)


# The seated camera turns only while the window reports the world under the
# cursor (SeatedCamera.cursor_turns); a map that let the mouse through would
# turn the view while the player reads it.
func test_the_open_map_catches_the_cursor() -> void:
	assert_eq(_map.mouse_filter, Control.MOUSE_FILTER_STOP)


func test_at_the_refuge_it_shows_the_entry_and_offers_to_set_out() -> void:
	await _open()
	assert_eq(_label("RegionName").text, "region.test.name")
	assert_eq(_place_names(), ["map_node_test_gate"])
	assert_true(_place(ContentFixture.GATE).disabled, "no road leaves from the refuge")
	assert_true(_button("SetOutButton").visible)
	assert_false(_button("ReturnButton").visible)


# REGRESSÃO — review of #137: a place with no road to it looked like the ones
# that can be picked, and the mouse over one of these showed nothing.
func test_a_place_that_can_be_picked_looks_it_and_answers_the_mouse() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	var gate := _place(ContentFixture.GATE)
	var ink := gate.get_theme_color(&"font_color")
	var faded := gate.get_theme_color(&"font_disabled_color")
	assert_gt(faded.get_luminance() - ink.get_luminance(), 0.08, "a place out of reach is as dark")
	var side := _place(ContentFixture.SIDE)
	assert_false(side.has_focus())
	# A map rebuilt under a resting mouse must not take the controller's focus.
	side.mouse_entered.emit()
	side.gui_input.emit(InputEventMouseMotion.new())
	assert_false(side.has_focus(), "a mouse standing still took the focus")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3.0, 0.0)
	side.gui_input.emit(motion)
	assert_true(side.has_focus(), "the mouse over a place shows nothing")
	gate.gui_input.emit(motion)
	assert_true(side.has_focus(), "a place that cannot be picked took the focus")


func test_setting_out_enters_the_region_and_offers_the_roads_from_the_entry() -> void:
	await _open()
	_button("SetOutButton").pressed.emit()
	await _open()
	assert_eq(Game.rules.carriage_node(), ContentFixture.GATE)
	assert_eq(_place_names(), ["map_node_test_gate", "map_node_test_near", "map_node_test_side"])
	assert_true(_place(ContentFixture.GATE).disabled, "the carriage is already there")
	assert_false(_place(ContentFixture.NEAR).disabled)
	assert_false(_place(ContentFixture.SIDE).disabled)
	assert_false(_button("SetOutButton").visible)
	assert_false(_button("ReturnButton").disabled)


func test_picking_a_point_takes_the_road_and_lifts_the_fog_past_it() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	_place(ContentFixture.NEAR).pressed.emit()
	Ride.arrive(Game)
	await _open()
	assert_eq(Game.rules.carriage_node(), ContentFixture.NEAR)
	assert_has(_place_names(), "map_node_test_far")
	assert_false(_place(ContentFixture.FAR).disabled)
	assert_true(_button("ReturnButton").disabled, "the way back is from the entry")


# REGRESSÃO — card #48: the map stayed open over the ride the stage plays
# behind it. It closes each time the carriage moves: setting out, taking a road
# and going back.
func test_the_map_closes_when_the_carriage_moves() -> void:
	await _open()
	_button("SetOutButton").pressed.emit()
	assert_false(_map.visible, "setting out left the map open")
	await _open()
	_place(ContentFixture.NEAR).pressed.emit()
	assert_false(_map.visible, "taking a road left the map open")
	Ride.arrive(Game)
	await _open()
	_place(ContentFixture.GATE).pressed.emit()
	Ride.arrive(Game)
	await _open()
	_button("ReturnButton").pressed.emit()
	assert_false(_map.visible, "going back left the map open")
	assert_eq(Game.rules.current_region(), &"")


func test_a_heard_rumor_shows_its_point_and_its_note() -> void:
	Game.submit(HearRumor.new(ContentFixture.RUMOR_FAR))
	await _open()
	assert_has(_place_names(), "map_node_test_far")
	var note := _map.find_child("rumor_test_far", true, false) as Label
	assert_not_null(note, "the rumor has no note on the map")
	assert_eq(note.text, "%s.note" % ContentFixture.RUMOR_FAR)


func test_going_back_from_the_entry_leaves_the_region() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	_button("ReturnButton").pressed.emit()
	await _open()
	assert_eq(Game.rules.current_region(), &"")
	assert_true(_button("SetOutButton").visible)


func test_the_open_map_gives_the_focus_to_the_next_stretch() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	await get_tree().process_frame
	assert_eq(get_viewport().gui_get_focus_owner(), _place(ContentFixture.NEAR))


# REGRESSÃO — review of #83, findings 1 and 4: the plank theme gave every
# button dark ink and no focus frame, so the map's names, flat on the dark
# parchment, could not be read, and a controller saw no sign of the point it
# was about to travel to. Since card #137 the parchment is the light one.
func test_a_place_name_reads_on_the_parchment_and_shows_the_focus() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	for place: Button in [_place(ContentFixture.NEAR), _place(ContentFixture.GATE)]:
		var ink := place.get_theme_color(&"font_disabled_color" if place.disabled else &"font_color")
		assert_gt(Map.PARCHMENT.get_luminance() - ink.get_luminance(), 0.2, "%s fades into the parchment" % place.name)
	var focus := _place(ContentFixture.NEAR).get_theme_stylebox(&"focus")
	assert_false(focus is StyleBoxEmpty, "the focused point shows nothing")
	var pointers := _map.get_children().filter(func(child: Node) -> bool: return child is PlaquePointer)
	assert_eq(pointers.size(), 1, "the map's plank shows no focus")


# REGRESSÃO — review of #90: since a lightning tells the screens, the open map
# rebuilt its points on each one, and the focus went back to the first: a
# controller's A then sent the carriage down a road the player had not picked.
func test_a_rebuild_keeps_the_focus_on_the_same_point() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(Game, ContentFixture.GATE_NEAR)
	await _open()
	var open := _map.find_child("Places", true, false).get_children().filter(
		func(child: Node) -> bool: return child is Button and not (child as Button).disabled)
	assert_gt(open.size(), 1, "the test needs two points to pick")
	var picked := String((open[-1] as Button).name)
	(open[-1] as Button).grab_focus()
	Game.state_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	assert_eq(String(focused.name) if focused != null else "", picked)


# REGRESSÃO — checklist of #54, section 8: two presses of a point in one frame,
# before the map rebuilt, sent the carriage there and straight back.
func test_a_point_pressed_twice_before_the_map_rebuilds_is_taken_once() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	var near := _place(ContentFixture.NEAR)
	near.pressed.emit()
	near.pressed.emit()
	assert_eq(Game.rules.road_destination(), ContentFixture.NEAR)
	assert_eq(Game.rules.state.facts.count(FactTypes.ROAD_TAKEN), 1)


# Card #156: on a road the map opens and shows the way, and nothing on it can be
# picked until the carriage arrives.
func test_nothing_can_be_picked_while_the_carriage_rides() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	await _open()
	for place: StringName in [ContentFixture.GATE, ContentFixture.NEAR, ContentFixture.SIDE]:
		assert_true(_place(place).disabled, "%s can be picked on the road" % place)
	assert_true(_button("ReturnButton").disabled, "it can go back from the road")
	Ride.arrive(Game)
	await _open()
	assert_false(_place(ContentFixture.GATE).disabled, "the arrival leaves the map shut")


# REGRESSÃO — review of #54, block 3: a controller had no button that pressed a
# focused point; interact (E, or A on a controller) does.
func test_interact_takes_the_focused_point() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	await _open()
	await get_tree().process_frame
	_map._unhandled_input(_action(&"interact"))
	assert_eq(Game.rules.road_destination(), ContentFixture.NEAR)


# REGRESSÃO — review of #54, block 3: the focus stopped on points that cannot be
# picked and on a going back that was off.
func test_only_what_can_be_picked_takes_the_focus() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(Game, ContentFixture.GATE_NEAR)
	await _open()
	assert_eq(_place(ContentFixture.NEAR).focus_mode, Control.FOCUS_NONE, "the carriage is already there")
	assert_eq(_place(ContentFixture.FAR).focus_mode, Control.FOCUS_ALL)
	assert_eq(_button("ReturnButton").focus_mode, Control.FOCUS_NONE, "the way back is from the entry")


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


# REGRESSÃO — review of #103: the key of interact stood by the planks whatever
# had the focus, so with a road's point in focus "[E] Voltar ao refúgio" pressed
# the road. It shows only by the plank in focus.
func test_the_key_of_interact_shows_only_by_the_plank_in_focus() -> void:
	var map := (load(MAP_SCENE) as PackedScene).instantiate() as Control
	add_child_autofree(map)
	map.show()
	await wait_process_frames(2)
	var key := map.find_child("Planks", true, false).get_node("Key") as KeyCap
	var set_out := map.find_child("SetOutButton", true, false) as Button
	assert_true(set_out.has_focus(), "setting out does not have the focus at the refuge")
	assert_true(key.is_visible_in_tree(), "no key by the plank in focus")
	set_out.release_focus()
	await wait_process_frames(1)
	assert_false(key.is_visible_in_tree(), "the key stands by a plank out of focus")


# Since card #103 the way home is only on the map (docs/hud.md, section 3): the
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
		if child is Button:
			names.append(String(child.name))
	names.sort()
	return names


func _place(node_id: StringName) -> Button:
	return _map.find_child(String(node_id).replace(".", "_"), true, false) as Button


func _button(button_name: String) -> Button:
	return _map.find_child(button_name, true, false) as Button


func _label(label_name: String) -> Label:
	return _map.find_child(label_name, true, false) as Label


# Card #97: the carriage does not leave with the player down at the camp, nor
# after the run's last expedition, and the map says why.
func test_setting_out_waits_for_the_player_to_be_inside() -> void:
	_map.set(&"player_outside", true)
	await _open()
	assert_true(_button("SetOutButton").disabled)
	assert_eq(_label("SetOutWhy").text, "ui.map.go_inside")
	assert_true(_label("SetOutWhy").visible)
	_map.hide()
	_map.set(&"player_outside", false)
	await _open()
	assert_false(_button("SetOutButton").disabled)
	assert_false(_label("SetOutWhy").visible)


func test_after_the_last_expedition_the_map_does_not_set_out() -> void:
	var defs := ContentFixture.region()
	Game.content = ContentFixture.db(defs)
	Game.content.balance().expeditions = 1
	ContentFixture.start_game_at_the_door(SEED)
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Game.submit(ReturnToRefuge.new()))
	await _open()
	# The same plank spends the last night (card #50), with no reason beside it:
	# it pushed the closing key over a place's name.
	assert_false(_label("SetOutWhy").visible)
	assert_eq(_button("SetOutButton").text, "ui.map.last_night")
	assert_false(_button("SetOutButton").disabled)
	# One press never ends the run: the plank says what it does, and the second
	# press of it, not a double click, spends the night.
	_button("SetOutButton").pressed.emit()
	assert_eq(_button("SetOutButton").text, "ui.map.end_journey")
	_button("SetOutButton").pressed.emit()
	assert_false(Game.rules.run_ended(), "a double click")
	_map.hide()
	await _open()
	assert_eq(_button("SetOutButton").text, "ui.map.last_night", "closing the map forgets it")
	_button("SetOutButton").pressed.emit()
	await wait_seconds(0.5)
	_button("SetOutButton").pressed.emit()
	assert_true(Game.rules.run_ended())
	assert_eq(Game.rules.state.facts.count(FactTypes.REGION_ENTERED), 1)
	assert_false(_map.visible)
