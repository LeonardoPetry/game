# The Feira's siege on the screen (card #49; docs/brainstorm.md, "A Feira: o
# cerco"): at the besieged stop the painting shows the crowd, dark figures with
# the named visitors among them; the window and the periscope look at it though
# nothing there can be searched, and the player calls the one they aim at to the
# door. Hands bang on the door, faces press on the window's glass, and the
# caption says the crowd closed in. Riding off, the crowd stays behind with the
# painting.
# Driven through the main scene, as test_stop_scene.gd; its catalog and run are
# put back after.
# Left out on purpose: the rules of the siege (tests/core/test_siege_rules.gd).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261219
const FRAME := 1.0 / 30.0
const Stage := preload("res://game/stage/stage.gd")
const StopScreen := preload("res://game/stop/stop.gd")
const KNOCKER := &"visitor.knocker"
const SECOND := &"visitor.second"

var _window: SubViewport
var _main: Node
var _stage: Node3D
var _view: StopView
var _stop: Control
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


func before_each() -> void:
	_start(false)


func _start(in_3d: bool) -> void:
	if is_instance_valid(_window):
		_window.free()
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.REGION) as RegionDef).mechanic = SiegeDef.new()
	for id: StringName in [KNOCKER, SECOND]:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.portrait = ContentFixture.portrait(StringName("portrait.%s" % id))
		defs.append_array([visitor, visitor.portrait])
	if in_3d:
		ContentFixture.stand_in_3d(defs)
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Game.submit(IgnoreVisitor.new(KNOCKER))
	Game.rules.state.ignored_plan = &""
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_stage = _main.get_node("WorldView/World/Carriage/Stage")
	_view = _main.get_node("WorldView/World/Carriage/StopView")
	_stop = _main.get_node("Interface/Stop")
	_periscope().follows_cursor = false
	_posts().drives_mouse = false


func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD


func test_the_besieged_stop_shows_the_crowd_with_the_named_among_it() -> void:
	_go_to_siege()
	var crowd := _view.crowd()
	assert_not_null(crowd)
	if crowd == null:
		return
	assert_eq(_named_in(crowd), [KNOCKER, SECOND])
	assert_gt(crowd.find_children("Dark*", "MeshInstance3D", false, false).size(), 0)


# Card #156: it stands there from afar, or it would come out of nowhere at the
# halt; the siege itself waits for the arrival.
func test_the_crowd_is_seen_on_the_road_to_it() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR))
	assert_false(Game.rules.siege_active())
	var crowd := _view.crowd()
	assert_not_null(crowd)
	if crowd == null:
		return
	assert_eq(_named_in(crowd), [KNOCKER, SECOND])
	Ride.arrive(Game)
	assert_true(Game.rules.siege_active())
	assert_eq(_view.crowd(), crowd, "another crowd took its place")


func test_no_crowd_stands_at_a_stop_without_a_siege() -> void:
	_go_to_siege()
	Ride.take(Game, ContentFixture.NEAR_FAR)
	_ride_out()
	Ride.take(Game, ContentFixture.NEAR_FAR)
	_ride_out()
	assert_null(_view.crowd())


func test_the_one_called_leaves_the_crowd() -> void:
	_go_to_siege()
	_enter(RunState.POST_WINDOW)
	Game.submit(CallFromCrowd.new(SECOND))
	assert_eq(_named_in(_view.crowd()), [KNOCKER])


# The stop can be looked at, not searched: the window and the periscope have a
# use, the hatch has none, and the periscope goes up with no search.
func test_the_window_and_the_periscope_look_at_the_crowd() -> void:
	_go_to_siege()
	assert_true(_posts().usable(RunState.POST_WINDOW))
	assert_true(_posts().usable(RunState.POST_PERISCOPE))
	assert_false(_posts().usable(RunState.POST_HATCH))
	_enter(RunState.POST_PERISCOPE)
	assert_true(_view.periscope_up)
	_step(FRAME)
	assert_true(_view.periscope_up, "the periscope came down at once")
	assert_eq(Game.rules.state.facts.count(FactTypes.STOP_SEARCHED), 0)


func test_the_window_offers_no_search_in_the_siege() -> void:
	_go_to_siege()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_true(_plaque().visible, "the window does not name the place")
	assert_false((_stop.get_node("%Searches") as Control).visible)


# Seen in the game on 19/12: standing at the painting's foot, the crowd was
# below the periscope's eyepiece. The periscope turns
# since card #109, but its first look still holds every named visitor.
func test_the_periscope_sees_every_named_visitor_at_once(in_3d: bool = use_parameters([false, true])) -> void:
	_start(in_3d)
	_go_to_siege()
	assert_eq(_view.crowd().tall() > 0.0, in_3d, "not the crowd to look at")
	_enter(RunState.POST_PERISCOPE)
	_periscope()._process(0.0)
	_step(FRAME)
	for id: StringName in [KNOCKER, SECOND]:
		var share := _share_of(id)
		assert_true(Rect2(0.1, 0.1, 0.8, 0.8).has_point(share), "%s stands at %s of the view" % [id, share])


# Aiming at a named face shows how to call them, and interact calls them.
func test_aiming_at_a_named_face_calls_them_to_the_door() -> void:
	_go_to_siege()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	var share := _share_of(SECOND)
	assert_eq(_stop.call(&"call_target_at", share), SECOND)
	_move_mouse(share)
	_step(FRAME)
	assert_true((_stop.get_node("%Call") as Control).is_visible_in_tree(), "no hint to call them")
	_press_key(KEY_E)
	assert_eq(Game.rules.visitor_at_door(), SECOND)


# Card #109: with the mouse on the lens there is no cursor, so the middle of the
# view aims, wherever the cursor was left; and the lens reaches each of them.
func test_the_middle_of_the_periscope_aims_at_each_named_face(in_3d: bool = use_parameters([false, true])) -> void:
	_start(in_3d)
	_go_to_siege()
	_enter(RunState.POST_PERISCOPE)
	_move_mouse(Vector2(0.02, 0.02))
	for id: StringName in [KNOCKER, SECOND]:
		var figure := _view.crowd().get_node(String(id).replace(".", "_")) as Node3D
		var angles := _view.angles_to(figure.position)
		assert_true(_periscope().limits.has_point(angles), "%s is out of the lens's reach" % id)
		_periscope().angles = angles
		_periscope()._process(0.0)
		_step(FRAME)
		assert_true((_stop.get_node("%Call") as Control).is_visible_in_tree(), "no hint to call %s" % id)
		assert_eq(_stop.get(&"_target"), id)
	_press_key(KEY_E)
	assert_eq(Game.rules.visitor_at_door(), SECOND)


func test_aiming_at_the_dark_calls_nobody() -> void:
	_go_to_siege()
	_enter(RunState.POST_WINDOW)
	_step(FRAME)
	assert_eq(_stop.call(&"call_target_at", Vector2(0.02, 0.02)), &"")
	_move_mouse(Vector2(0.02, 0.02))
	_step(FRAME)
	assert_false((_stop.get_node("%Call") as Control).is_visible_in_tree())
	_press_key(KEY_E)
	assert_eq(Game.rules.visitor_at_door(), &"")


func test_the_periscope_aimed_at_the_dark_calls_nobody() -> void:
	_go_to_siege()
	_enter(RunState.POST_PERISCOPE)
	_periscope().angles = _periscope().limits.end
	_periscope()._process(0.0)
	# The cursor left on a named face does not aim.
	_move_mouse(_share_of(SECOND).clamp(Vector2.ZERO, Vector2.ONE))
	_periscope().angles = _periscope().limits.end
	_periscope()._process(0.0)
	_step(FRAME)
	assert_false((_stop.get_node("%Call") as Control).is_visible_in_tree())
	_press_key(KEY_E)
	assert_eq(Game.rules.visitor_at_door(), &"")


func test_the_caption_says_the_crowd_closed_in() -> void:
	var caption := _main.find_children("*", "JourneyCaption", true, false)[0] as JourneyCaption
	_go_to_siege()
	assert_true(caption.visible)
	assert_eq(caption.text, JourneyCaption.SIEGE_KEY)


func test_hands_bang_on_the_door_with_nobody_at_it() -> void:
	var carriage := _main.get_node("WorldView/World/Carriage")
	_go_to_siege()
	var banged := false
	for frame: int in roundi(2.0 / FRAME):
		carriage._process(FRAME)
		banged = banged or carriage.call(&"knock_shaking")
	assert_true(banged)


# The carriage rocks with the crowd: each bang jolts the cabin around the
# player, and it is back in its place once the siege is left behind.
func test_the_cabin_jolts_with_each_bang_of_the_siege() -> void:
	var carriage := _main.get_node("WorldView/World/Carriage")
	var cabin := carriage.get_node("Cabin") as Node3D
	var rest := cabin.position
	_go_to_siege()
	var jolted := false
	for frame: int in roundi(2.0 / FRAME):
		carriage._process(FRAME)
		jolted = jolted or not cabin.position.is_equal_approx(rest)
	assert_true(jolted)
	Ride.take(Game, ContentFixture.NEAR_FAR)
	for frame: int in roundi(2.0 / FRAME):
		carriage._process(FRAME)
	assert_true(cabin.position.is_equal_approx(rest))


func test_faces_press_on_the_window_only_in_the_siege() -> void:
	var faces := _main.find_children("*", "WindowCrowd", true, false)[0] as WindowCrowd
	assert_false(faces.visible)
	_go_to_siege()
	assert_true(faces.visible)
	assert_gt(faces.get_child_count(), 0)
	Ride.take(Game, ContentFixture.NEAR_FAR)
	assert_false(faces.visible)


# Card #138: the hands beat on the walls, and the crowd is heard until the
# carriage leaves it behind.
func test_the_crowd_is_heard_only_in_the_siege() -> void:
	var sounds := _main.get_node("WorldView/World/Carriage/Sounds") as GameSounds
	var crowd := sounds.get_node("Crowd") as AudioStreamPlayer
	var heard: Array[StringName] = []
	sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	sounds.advance(3.0)
	assert_false(crowd.playing)
	assert_does_not_have(heard, GameSounds.SIEGE_HAND)
	_go_to_siege()
	for second: int in 10:
		sounds.advance(1.0)
	assert_true(crowd.playing)
	assert_gt(heard.count(GameSounds.SIEGE_HAND), 4)
	Game.start_run(SEED)
	sounds.advance(3.0)
	assert_false(crowd.playing, "the crowd came along")


# Where a named figure stands on the current camera's view, as a share of it.
func _share_of(visitor_id: StringName) -> Vector2:
	var camera := _view.get_viewport().get_camera_3d()
	var figure := _view.crowd().get_node(String(visitor_id).replace(".", "_")) as Node3D
	var point := camera.unproject_position(figure.global_position)
	return point / camera.get_viewport().get_visible_rect().size


# The named visitors standing in the crowd, in the order they stand, by the names
# of their figures.
func _named_in(crowd: Crowd) -> Array:
	var named := []
	for figure: Node in crowd.get_children():
		if not figure.name.begins_with("Dark"):
			named.append(StringName(String(figure.name).replace("_", ".")))
	return named


func _go_to_siege() -> void:
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()
	assert_true(Game.rules.siege_active())


func _ride_out() -> void:
	for frame: int in roundi((Stage.SET_OUT_SECONDS + 1.0) / FRAME):
		_step(FRAME)


func _step(delta: float) -> void:
	_stage._process(delta)
	_view._process(delta)
	_stop._process(delta)
	_posts()._process(delta)


func _enter(post: StringName) -> void:
	assert_true(_posts().enter(post), "could not stop at the %s" % post)


func _move_mouse(share: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = share * Vector2(_window.size)
	motion.global_position = motion.position
	_window.push_input(motion, true)


func _press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = pressed
		_window.push_input(event, true)


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _periscope() -> SeatedCamera:
	return _view.get_node("Mount/Periscope") as SeatedCamera


func _plaque() -> Control:
	return _stop.get_node("%Plaque") as Control
