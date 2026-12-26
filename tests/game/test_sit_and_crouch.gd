# Sitting on the bench and crouching (card #125, game/carriage/cabin_walker.gd,
# sit_motion.gd and posts.gd): the way of the eyes down to the seat and back up,
# without a cut; what the player can and cannot do seated and crouched; and the
# keys, handed to the game by the engine, on the keyboard and the controller.
# The lantern in hand down there is in test_lantern_low.gd. The Game autoload is
# shared by every test file, so its catalog and run are put back.
# Left out on purpose: how the motion feels, checked by playing.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261221
const FRAME := 1.0 / 60.0
const KNOCKER := &"visitor.knocker"
## The farthest the eyes go in one frame of 1/60 s, in metres, and the most they
## turn, in radians: a cut would jump far past both.
const EYES_LEAP := 0.06
const EYES_TURN := 0.12
## The bench of tools/blender/bench.py: the top of the seat, where the back's
## leather begins, and the inner sides.
const SEAT_TOP := 0.45
const BACK_FRONT := 3.58
const BENCH_SIDE := 0.76

var _main: Node
var _saved_content: ContentDB
var _saved_rules: RunRules
var _locale := TranslationServer.get_locale()


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected, as in test_map_scene.gd.
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false


func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	TranslationServer.set_locale(_locale)


# --- The motion on its own ---


func test_the_motion_begins_and_ends_where_it_should() -> void:
	var from := Vector3(0.0, 1.2, 0.25)
	var to := Vector3(0.5, 0.95, 0.62)
	assert_almost_eq(SitMotion.eyes_down(from, to, 0.0), from, Vector3.ONE * 0.0001)
	assert_almost_eq(SitMotion.eyes_down(from, to, 1.0), to, Vector3.ONE * 0.0001)
	assert_almost_eq(SitMotion.eyes_up(to, from, 0.0), to, Vector3.ONE * 0.0001)
	assert_almost_eq(SitMotion.eyes_up(to, from, 1.0), from, Vector3.ONE * 0.0001)


# The body turns its back to the bench before it goes down, sinks into the
# leather and comes back up a little; getting up, it leans forward first.
func test_the_body_turns_first_sinks_in_the_seat_and_leans_to_get_up() -> void:
	var from := Vector3(0.0, 1.2, 0.25)
	var to := Vector3(0.0, 0.95, 0.62)
	assert_gt(SitMotion.turned(0.4), 0.5, "half the way there it still faces the bench")
	assert_gt(SitMotion.eyes_down(from, to, 0.3).y, 1.15, "went down before turning")
	var lowest := INF
	for step: int in 101:
		lowest = minf(lowest, SitMotion.eyes_down(from, to, step / 100.0).y)
	assert_between(to.y - lowest, 0.005, 0.04, "the seat does not give under the body")
	var rising := SitMotion.eyes_up(to, from, 0.35)
	assert_gt((to.z - rising.z) / (to.z - from.z), (rising.y - to.y) / (from.y - to.y), "rose without leaning forward")


# --- Sitting ---


func test_the_player_sits_without_a_cut_and_looks_out_from_the_seat() -> void:
	var walker := _walker()
	_stand_before_the_bench()
	walker.sit_on(_seat("Middle"))
	assert_true(walker.seated)
	assert_true(_moves_smoothly(3.0), "the eyes jumped on the way down")
	var spot := _seat("Middle").get_node("Spot") as Node3D
	assert_almost_eq(walker.eyes.global_position, spot.global_position, Vector3.ONE * 0.001)
	assert_almost_eq(walker.angles, Vector2.ZERO, Vector2.ONE * 0.001, "the player does not face the door")
	walker.get_up()
	assert_true(_moves_smoothly(3.0), "the eyes jumped on the way up")
	assert_false(walker.seated)
	assert_almost_eq(walker.eyes.global_position.y, CabinWalker.EYE_HEIGHT, 0.001)


# The three seats are the player's and the two visitors' who ride inside.
func test_each_seat_is_on_the_bench_and_leaves_room_to_stand_up() -> void:
	for side: String in ["Left", "Middle", "Right"]:
		var walker := _walker()
		walker.sit_on(_seat(side))
		walker.place_eyes(10.0)
		var eyes := walker.eyes.global_position
		assert_between(eyes.y - SEAT_TOP, 0.4, 0.6, "%s: not a seated height" % side)
		assert_lt(eyes.z, BACK_FRONT - 0.1, "%s: the head is in the bench's back" % side)
		assert_lt(absf(eyes.x), BENCH_SIDE - 0.1, "%s: the head is over the bench's side" % side)
		walker.get_up()
		walker.place_eyes(10.0)
		await wait_physics_frames(2)
		assert_false(walker.test_move(walker.global_transform, Vector3.ZERO), "%s: stood up inside something" % side)
		assert_almost_eq(walker.global_position.x, eyes.x, 0.01, "%s: stood up somewhere else" % side)


func test_seated_the_player_looks_around_but_not_through_the_bench() -> void:
	var walker := _walker()
	walker.sit_on(_seat("Middle"))
	walker.place_eyes(0.5)
	assert_eq(walker.turned(Vector2(300.0, 100.0), CabinWalker.MOUSE_TURN), walker.angles, "the mouse fought the way down")
	walker.place_eyes(10.0)
	assert_almost_eq(walker.angles, Vector2.ZERO, Vector2.ONE * 0.001)
	var down := walker.turned(Vector2(0.0, 100000.0), CabinWalker.MOUSE_TURN)
	assert_almost_eq(down.x, -CabinWalker.SEAT_DOWN, 0.001, "looked down into their own lap")
	var up := walker.turned(Vector2(0.0, -100000.0), CabinWalker.MOUSE_TURN)
	assert_almost_eq(up.x, CabinWalker.PITCH_LIMIT, 0.001, "cannot look up from the seat")
	walker.angles = walker.turned(Vector2(200.0, 0.0), CabinWalker.MOUSE_TURN)
	assert_almost_eq(walker.angles.y, -0.5, 0.001, "seated the head does not turn")
	for way: float in [1.0, -1.0]:
		for i: int in 40:
			walker.angles = walker.turned(Vector2(500.0 * way, 0.0), CabinWalker.MOUSE_TURN)
		assert_almost_eq(walker.angles.y, -way * CabinWalker.SEAT_YAW, 0.001, "the head turned round to the bench's back")


func test_seated_the_keys_walk_nowhere() -> void:
	var walker := _walker()
	walker.sit_on(_seat("Middle"))
	walker.place_eyes(10.0)
	var before := walker.global_position
	Input.action_press(&"move_forward")
	await wait_physics_frames(10)
	Input.action_release(&"move_forward")
	assert_almost_eq(walker.global_position, before, Vector3.ONE * 0.0001)


# The real way in and out: the sight on the seat and interact, then leave_post.
func test_the_sight_on_the_bench_sits_and_leave_post_gets_up() -> void:
	var walker := _walker()
	for side: String in ["Left", "Right"]:
		_stand_before_the_bench()
		var pick := _seat(side)
		_look_at(Vector3(pick.global_position.x, SEAT_TOP, 3.4))
		await wait_physics_frames(2)
		assert_eq(walker.aimed(), pick, "%s: the sight misses the seat" % side)
		_posts()._process(FRAME)
		assert_eq(_crosshair().verb_key, "ui.use.sit")
		_press_key(KEY_E)
		assert_true(walker.seated, "%s: E did not sit" % side)
		walker.place_eyes(10.0)
		assert_almost_eq(walker.eyes.global_position.x, pick.global_position.x, 0.001)
		assert_eq(Game.rules.state.post, RunState.WALKING, "the bench is no post of the core")
		_press_key(KEY_R)
		assert_false(walker.seated, "%s: R did not get up" % side)
		walker.place_eyes(10.0)


# Seated, the hands may use what is no post, but a post asks to get up first, as
# from any other. Whether the sight reaches it is the walker's (REACH).
func test_seated_no_post_takes_the_player() -> void:
	var walker := _walker()
	var door := _carriage().get_node("%DoorPick") as Area3D
	assert_true(_posts().can_use(door))
	walker.sit_on(_seat("Right"))
	assert_false(_posts().can_use(_carriage().get_node("%LanternPick") as Area3D), "used something on the way down")
	walker.place_eyes(10.0)
	assert_false(_posts().can_use(door))
	assert_false(_posts().can_use(_seat("Middle")), "sat down again")
	assert_true(_posts().can_use(_carriage().get_node("%LanternPick") as Area3D))
	walker.get_up()
	walker.place_eyes(10.0)
	assert_true(_posts().can_use(door))


# A run loaded at a post, or something on the rope, takes the player there from
# the bench too: they leave it standing.
func test_a_post_that_takes_the_player_from_the_bench_leaves_them_standing() -> void:
	var walker := _walker()
	walker.sit_on(_seat("Middle"))
	walker.place_eyes(10.0)
	assert_true(_posts().enter(RunState.POST_DOOR))
	assert_false(walker.seated)
	assert_true(_posts().leave())
	walker.place_eyes(10.0)
	assert_almost_eq(walker.eyes.global_position.y, CabinWalker.EYE_HEIGHT, 0.001)
	assert_true(walker.walking)


# --- Crouching ---


func test_crouching_lowers_the_eyes_and_walks_slower() -> void:
	var walker := _walker()
	walker.place_eyes(0.0)
	walker.toggle_crouch()
	assert_true(_moves_smoothly(1.0), "the eyes jumped down")
	assert_almost_eq(walker.eyes.global_position.y, CabinWalker.CROUCHED_EYE_HEIGHT, 0.001)
	assert_lt(walker.speed(), CabinWalker.SPEED)
	assert_gt(walker.speed(), 0.0)
	var before := walker.global_position
	Input.action_press(&"move_forward")
	await wait_physics_frames(10)
	Input.action_release(&"move_forward")
	assert_lt(walker.global_position.z, before.z - 0.03, "crouched the player does not walk")
	walker.toggle_crouch()
	assert_true(_moves_smoothly(1.0), "the eyes jumped up")
	assert_almost_eq(walker.eyes.global_position.y, CabinWalker.EYE_HEIGHT, 0.001)


# By real events: the keyboard and the controller crouch and stand up, and the
# key that gets up from a post gets up from here too.
func test_the_keys_crouch_and_stand_up() -> void:
	var walker := _walker()
	_press_key(KEY_CTRL)
	assert_true(walker.crouched, "Ctrl did not crouch")
	_press_key(KEY_CTRL)
	assert_false(walker.crouched, "Ctrl did not stand up")
	_press_button(JOY_BUTTON_DPAD_DOWN)
	assert_true(walker.crouched, "the d-pad did not crouch")
	_press_button(JOY_BUTTON_B)
	assert_false(walker.crouched, "B did not stand up")


func test_the_player_stands_up_at_a_post_and_sits_from_crouching() -> void:
	var walker := _walker()
	walker.toggle_crouch()
	walker.place_eyes(1.0)
	assert_true(_posts().enter(RunState.POST_DOOR))
	assert_false(walker.crouched, "crouched at the door")
	_press_key(KEY_CTRL)
	assert_false(walker.crouched, "Ctrl crouched at a post")
	assert_true(_posts().leave())
	walker.place_eyes(10.0)
	_stand_before_the_bench()
	walker.toggle_crouch()
	walker.place_eyes(1.0)
	walker.sit_on(_seat("Middle"))
	assert_true(_moves_smoothly(3.0), "the eyes jumped from crouching to the seat")
	assert_false(walker.crouched)
	_press_key(KEY_CTRL)
	assert_false(walker.crouched, "Ctrl crouched on the bench")
	assert_true(walker.seated)


# --- Under the map, and the hints ---


func test_under_the_map_nobody_gets_up_nor_crouches() -> void:
	var walker := _walker()
	walker.sit_on(_seat("Middle"))
	walker.place_eyes(10.0)
	_posts().covered = true
	_press_key(KEY_R)
	assert_true(walker.seated, "R got up under the map")
	_posts().covered = false
	walker.get_up()
	walker.place_eyes(10.0)
	_posts().covered = true
	_press_key(KEY_CTRL)
	assert_false(walker.crouched, "Ctrl crouched under the map")


func test_the_corner_says_how_to_get_up_and_makes_room_for_the_lantern() -> void:
	var hint := _main.get_node("Interface/StandUpHint") as Control
	var lantern := _main.get_node("Interface/LanternHint") as Control
	_posts().use(_carriage().get_node("%LanternPick") as Area3D)
	await wait_process_frames(2)
	assert_false(hint.visible, "standing, the corner says to get up")
	var alone := lantern.get_global_rect()
	for low: Callable in [func() -> void: _walker().toggle_crouch(), func() -> void: _walker().sit_on(_seat("Middle"))]:
		low.call()
		_walker().place_eyes(10.0)
		await wait_process_frames(2)
		assert_true(hint.is_visible_in_tree(), "nothing says how to get up")
		assert_true(lantern.is_visible_in_tree())
		assert_false(hint.get_global_rect().intersects(lantern.get_global_rect()), "one hint over the other")
	_walker().get_up()
	_walker().place_eyes(10.0)
	await wait_process_frames(2)
	assert_false(hint.visible)
	assert_eq(lantern.get_global_rect(), alone, "the lantern's hint did not go back to the corner")


# REGRESSÃO — review of #125: raised a line, the lantern's hint stood on the
# journey caption's row and over the end of a long one.
func test_the_hints_of_the_corner_stay_off_the_journey_caption() -> void:
	var caption := _main.get_node("Interface/JourneyCaption") as Control
	_posts().use(_carriage().get_node("%LanternPick") as Area3D)
	_walker().toggle_crouch()
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		await wait_process_frames(3)
		for verb: String in StuckHelp.VERBS.values() + [StuckHelp.MOVE_ON_KEY, StuckHelp.RETURN_KEY]:
			var help := _main.get_node("Interface/StuckHelp") as StuckHelp
			help.set_process(false)
			help.verb_key = verb
			help.show()
			await wait_process_frames(1)
			assert_false(help.get_global_rect().intersects(caption.get_global_rect()), "%s, %s: over the caption" % [language, verb])
			assert_false(help.get_global_rect().intersects((_main.get_node("Interface/StandUpHint") as Control).get_global_rect()), "%s, %s: over how to get up" % [language, verb])
		for hint: String in ["StandUpHint", "LanternHint"]:
			var box := (_main.get_node("Interface/%s" % hint) as Control).get_global_rect()
			assert_false(box.intersects(caption.get_global_rect()), "%s, %s: over the caption" % [language, hint])


# On the road nothing at a post has a use, and the help's line is in its corner:
# the bench is for that time above all, and must say it can be sat on.
func test_with_nobody_at_the_door_the_sight_still_offers_the_bench() -> void:
	Game.submit(HoldDoor.new(KNOCKER))
	(_main.get_node("Interface/Door") as Control)._process(60.0)
	var help := _main.get_node("Interface/StuckHelp") as StuckHelp
	for step: float in StuckHelp.STEPS:
		help.advance(step)
	_stand_before_the_bench()
	_walker().angles = Vector2.ZERO
	await wait_process_frames(4)
	assert_true(help.visible, "the help's line does not show with nothing to do")
	_look_at(Vector3(0.0, SEAT_TOP, 3.4))
	await wait_physics_frames(2)
	await wait_process_frames(4)
	assert_false(help.get_global_rect().intersects((_crosshair().get_node("Use") as Control).get_global_rect()), "the help's line covers the bench's")
	assert_true((_crosshair().get_node("Use") as Control).is_visible_in_tree(), "nothing says the bench can be sat on")


# --- Helpers ---


# Runs the eyes this many seconds, frame by frame, and answers whether they
# never jumped nor spun.
func _moves_smoothly(seconds: float) -> bool:
	var eyes := _walker().eyes
	for frame: int in ceili(seconds / FRAME):
		var before := eyes.global_transform
		_walker().place_eyes(FRAME)
		if eyes.global_position.distance_to(before.origin) > EYES_LEAP:
			return false
		if eyes.global_basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion()) > EYES_TURN:
			return false
	return true


func _stand_before_the_bench() -> void:
	var walker := _walker()
	walker.global_position = Vector3(0.0, 0.0, 3.0)
	walker.angles = Vector2(-0.7, PI)
	walker.place_eyes(10.0)


func _look_at(at: Vector3) -> void:
	var to := (at - _walker().head().origin).normalized()
	_walker().angles = Vector2(asin(to.y), atan2(-to.x, -to.z))
	_walker().place_eyes(0.0)


func _press_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.pressed = pressed
		key.ctrl_pressed = pressed and code == KEY_CTRL
		get_viewport().push_input(key, true)


func _press_button(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var button := InputEventJoypadButton.new()
		button.button_index = index
		button.pressed = pressed
		get_viewport().push_input(button, true)


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _crosshair() -> Crosshair:
	return _main.get_node("Interface/Crosshair") as Crosshair


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage") as Node3D


func _walker() -> CabinWalker:
	return _carriage().get_node("Walker") as CabinWalker


func _seat(side: String) -> Area3D:
	return _carriage().get_node("Cabin/Seats/%s" % side) as Area3D
