# The posts of the cabin (card #88, game/carriage/posts.gd): which post the
# sight may take the player to, what the screen does when the core stands the
# player up on its own, the periscope that looks at the visitor from the roof,
# and the lantern carried in the hand.
# The stop's posts are in test_stop_scene.gd and the hatch's in
# test_hook_scene.gd; the walking and the eyes in test_cabin_walker.gd. The Game
# autoload is shared by every test file, so its catalog and run are put back.
# Left out on purpose: how the posts look, checked by eye in captures.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261218
const FRAME := 1.0 / 30.0
const KNOCKER := &"visitor.knocker"
const Portrait := preload("res://game/door/portrait.gd")
const NEXT := &"visitor.next"
const PERISCOPE := ContentFixture.PERISCOPE

var _main: Node
var _saved_content: ContentDB
var _saved_rules: RunRules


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
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false


func test_the_door_takes_the_player_only_while_someone_knocks() -> void:
	assert_eq(Game.rules.visitor_at_door(), KNOCKER)
	assert_true(_posts().usable(RunState.POST_DOOR))
	assert_false(_posts().usable(RunState.POST_WINDOW), "a window with no stop behind it")
	assert_false(_posts().usable(RunState.POST_HATCH), "a hook to throw with no stop")
	Game.submit(HoldDoor.new(KNOCKER))
	assert_false(_posts().usable(RunState.POST_DOOR), "a door with nobody at it")
	assert_false(_posts().enter(RunState.POST_DOOR))
	assert_eq(Game.rules.state.post, RunState.WALKING)


func test_a_post_locks_the_eyes_and_leave_post_frees_them() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	assert_eq(Game.rules.state.post, RunState.POST_DOOR)
	assert_false(_walker().walking)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE, "the cursor is caught at a post")
	assert_false(_posts().enter(RunState.POST_PERISCOPE), "two posts at once")
	assert_true(_posts().leave())
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_true(_walker().walking)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)
	assert_false(_door_plaque().visible, "the door's plaques stayed up behind a player walking")


# The real way in: the sight on the door and interact. Was the click on the
# door of #83 (test_carriage_scene.gd), which asked to go there once.
func test_interact_with_the_sight_on_the_door_stops_there() -> void:
	var walker := _walker()
	walker.global_position = Vector3(0.0, 0.0, -0.3)
	walker.angles = Vector2.ZERO
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	assert_eq(walker.aimed(), _carriage().get_node("%DoorPick"), "the sight does not find the door")
	assert_true(_posts().can_use(walker.aimed()))
	_posts()._unhandled_input(_interact())
	assert_eq(Game.rules.state.post, RunState.POST_DOOR)
	assert_true(_door_plaque().visible)
	_posts()._unhandled_input(_interact())
	assert_eq(Game.rules.state.post, RunState.POST_DOOR, "interact at the post got up or went elsewhere")


# The door's screen and the cabin move together: at the door's post the hand
# rises, and getting up lowers it (was test_the_main_scene_ties_the_door_screen
# _to_the_cabin, through the bench).
func test_the_door_s_post_raises_the_hand_and_leaving_lowers_it() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	assert_true(_carriage().get(&"_at_door"), "the hand stayed down at the door")
	assert_true(_posts().leave())
	assert_false(_carriage().get(&"_at_door"))


# A new run (and a new day, tests/core/test_time_rules.gd) begins with the player
# walking: the screen stands up too, or the eyes stay locked at a door the core
# no longer has them at.
func test_when_the_core_stands_the_player_up_the_screen_follows() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	ContentFixture.start_game_at_the_door(SEED + 1)
	Knocks.everyone(Game.rules)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	_posts()._process(FRAME)
	assert_true(_walker().walking, "the eyes stayed at the door")
	assert_false(_door_plaque().visible)
	assert_true(_posts().enter(RunState.POST_DOOR), "the old post kept the player from the new door")


# Card #88 (decided by Leonardo on 18/12): through the periscope during a knock
# the player looks down at the visitor from the roof. It is the periscope's
# investigation, paid once per encounter.
func test_the_periscope_looks_at_the_visitor_and_pays_once() -> void:
	assert_true(_posts().usable(RunState.POST_PERISCOPE))
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	var roof := _carriage().call(&"visitor_periscope") as Camera3D
	assert_true(roof.current)
	assert_true((_main.get_node("Interface/VisitorEyepiece") as Control).visible)
	assert_true(_main.get_node("Interface/VisitorEyepiece/Look").is_visible_in_tree(), "the eyepiece does not say how to look")
	assert_eq(_investigated(), 1)
	assert_true(_posts().leave())
	assert_true(_walker().eyes.current)
	assert_false((_main.get_node("Interface/VisitorEyepiece") as Control).visible)
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	assert_eq(_investigated(), 1, "looking again paid again")


# Card #175: the mouse aims the hook.
func test_the_hatch_keeps_the_cursor_caught() -> void:
	Game.rules.state.post = RunState.POST_HATCH
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)
	_posts().covered = true
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)


# Card #109: the mouse and W A S D look through the periscope, so its post keeps
# the cursor caught; the map has the cursor, and the lens under it stays put.
func test_the_periscope_looks_freely_and_stands_still_under_the_map() -> void:
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED, "the cursor is loose at the periscope")
	var roof := _carriage().call(&"visitor_periscope") as SeatedCamera
	var before := roof.angles
	_move_mouse(Vector2(-30.0, 0.0))
	assert_gt(roof.angles.y, before.y, "the mouse does not turn the roof's lens")
	before = roof.angles
	_posts().covered = true
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)
	_move_mouse(Vector2(30.0, 0.0))
	assert_eq(roof.angles, before, "the lens turned under the map")
	_posts().covered = false
	_move_mouse(Vector2(30.0, 0.0))
	assert_lt(roof.angles.y, before.y, "the lens stayed still after the map")


# The mouse's rate through a lens is worked out from the view on foot.
func test_the_lens_knows_the_view_on_foot() -> void:
	assert_almost_eq(_walker().eyes.fov, SeatedCamera.WALK_FOV, 0.001)


func _move_mouse(by: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.relative = by
	motion.screen_relative = by
	get_viewport().push_input(motion, true)


# REGRESSÃO — review of #137: the roof's camera sees only the visitor's layer, so
# the map opened there had names and no sheet. The eyes leave the lens for it.
func test_the_map_at_the_roof_s_periscope_is_seen_by_the_eyes() -> void:
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	var roof := _carriage().call(&"visitor_periscope") as Camera3D
	var eyepiece := _posts().eyepiece
	assert_true(roof.current)
	var turned: Vector2 = roof.get(&"angles") + Vector2(0.05, 0.05)
	roof.set(&"angles", turned)
	_main.get_node("Interface/Map").show()
	assert_true(_walker().eyes.current, "the map is open and the roof still shows")
	assert_false(eyepiece.visible, "the eyepiece is over the map")
	_main.get_node("Interface/Map").hide()
	assert_true(roof.current, "closing the map left the periscope")
	assert_eq(roof.get(&"angles"), turned, "closing the map turned the lens back")
	assert_true(eyepiece.visible)


func test_the_periscope_stands_the_player_up_when_the_visitor_goes() -> void:
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	Game.submit(HoldDoor.new(KNOCKER))
	# The door holds whoever it answered for a while (card #94).
	(_main.get_node("Interface/Door") as Control)._process(Portrait.departure_seconds(Game.rules, KNOCKER))
	for frame: int in 200:
		_posts()._process(FRAME)
		if Game.rules.state.post == RunState.WALKING:
			break
	assert_eq(Game.rules.state.post, RunState.WALKING, "the roof kept looking at nobody")
	assert_true(_walker().eyes.current)


# REGRESSÃO — review of #215: whoever goes in leaves the lens in the dark, seconds
# before the door is done with them, and the lens stayed on nobody.
func test_the_periscope_stands_the_player_up_once_the_visitor_is_in() -> void:
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	assert_true(Game.submit(OpenDoor.new(KNOCKER)))
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.POST_PERISCOPE, "got up before the dark")
	(_carriage().get_node("WayInDark") as WayInDark)._process(WayInDark.CLOSES)
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING, "the roof kept looking at nobody")
	assert_true(_walker().eyes.current)


# REGRESSÃO — review of #88: the door showed someone the whole time the next
# visitor took the first one's place, so the lens stayed on the new face,
# which the periscope never looked at.
func test_the_roof_s_lens_does_not_stay_on_the_next_visitor() -> void:
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	defs.append(ContentFixture.visitor(NEXT))
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	_posts()._process(FRAME)
	var first := Game.rules.visitor_at_door()
	assert_true(_posts().enter(RunState.POST_PERISCOPE))
	Game.submit(HoldDoor.new(first))
	assert_ne(Game.rules.visitor_at_door(), &"", "nobody knocked after the first")
	assert_ne(Game.rules.visitor_at_door(), first)
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING, "the lens stayed on the next visitor")
	assert_true(_walker().eyes.current)


# REGRESSÃO — review of #88: the core saves the post, and a run loaded at the
# door left the eyes free with the cursor loose and nothing of the door up.
func test_a_run_loaded_at_a_post_opens_there_or_walking() -> void:
	var state := RunSave.from_text(RunSave.to_text(Game.rules.state))
	state.post = RunState.POST_DOOR
	_swap_in(state)
	_posts()._process(FRAME)
	assert_false(_walker().walking, "loaded at the door, the eyes walk")
	assert_true(_door_plaque().visible)
	assert_true(_posts().leave())
	# At the window, but the carriage stands at the refuge: no use, so walking.
	state = RunSave.from_text(RunSave.to_text(Game.rules.state))
	state.post = RunState.POST_WINDOW
	_swap_in(state)
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_true(_walker().walking)


func test_the_lantern_is_taken_from_its_hook_and_hung_back() -> void:
	var lantern := _carriage().get_node("%LanternPick") as Area3D
	var hook := _carriage().get_node("%LanternHook") as Area3D
	assert_true(_posts().can_use(lantern))
	assert_false(_posts().can_use(hook), "hung on a hook with nothing in hand")
	assert_true(_posts().use(lantern))
	assert_true(_posts().lantern_in_hand())
	assert_true(_main.get_node("Interface/Door").get(&"lantern_in_hand"), "the door does not know it is in hand")
	assert_false(_posts().can_use(lantern))
	assert_true(_posts().use(hook))
	assert_false(_posts().lantern_in_hand())
	assert_false(_main.get_node("Interface/Door").get(&"lantern_in_hand"))


func test_under_the_map_the_sight_uses_nothing() -> void:
	_posts().covered = true
	assert_true(_walker().covered)
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)
	_posts()._unhandled_input(_interact())
	assert_eq(Game.rules.state.post, RunState.WALKING)
	_posts().covered = false
	assert_false(_walker().covered)


# Card #98, Matheus's design of 18/12: the patched cloth hangs rolled above the
# window; the sight finds the roll, interact lets it down, and the cloth then is
# what the sight finds, and interact rolls it back up. Through the sight, as
# played.
func test_the_rolled_cloth_comes_down_and_goes_back_up() -> void:
	await _play_with_the_cloth("Cabin/WindowCloth", func() -> bool: return Game.rules.window_covered())


# Card #127, asked by Leonardo: the left window has the same cloth, and each one
# moves alone: with a mesh shared between them, both would unroll together.
func test_the_left_cloth_comes_down_and_goes_back_up_alone() -> void:
	var left := _carriage().get_node("Cabin/LeftWindowCloth") as Node3D
	var right := _carriage().get_node("Cabin/WindowCloth") as Node3D
	Game.submit(CoverWindow.new(true))
	left.call(&"_process", 1.0)
	right.call(&"_process", 1.0)
	assert_false((right.get_node("Sheet") as MeshInstance3D).visible, "the right cloth followed the left one")
	assert_almost_eq(((right.get_node("Roll") as MeshInstance3D).mesh as CylinderMesh).top_radius, 0.04, 0.001, "the right roll thinned with the left one")
	Game.submit(UncoverWindow.new(true))
	left.call(&"_process", 1.0)
	await _play_with_the_cloth("Cabin/LeftWindowCloth", func() -> bool: return Game.rules.left_window_covered())
	assert_false(Game.rules.window_covered())


# A run loaded with the left cloth down opens with it down, at once, and a run
# swapped in rolls it to where that run has it.
func test_the_left_cloth_follows_a_run_loaded_or_swapped_in() -> void:
	Game.submit(CoverWindow.new(true))
	var carriage := (load("res://game/carriage/carriage.tscn") as PackedScene).instantiate()
	add_child_autofree(carriage)
	var left := carriage.get_node("Cabin/LeftWindowCloth") as Node3D
	assert_eq(left.get(&"shown"), 1.0, "the cloth of a loaded run is not down")
	assert_true((left.get_node("Sheet") as MeshInstance3D).visible)
	assert_eq(carriage.get_node("Cabin/WindowCloth").get(&"shown"), 0.0, "the right cloth is down too")
	ContentFixture.start_game_at_the_door(SEED)
	left.call(&"_process", 1.0)
	assert_eq(left.get(&"shown"), 0.0, "the cloth of the run before stayed down")


# Card #168: the sight, the verb, the key and the pull, on the real content. A second pull
# on the way does nothing.
func test_the_rope_by_each_window_takes_its_road() -> void:
	for left: bool in [true, false]:
		_main.queue_free()
		Game.content = _saved_content
		Game.start_run(SEED)
		Game.submit(EnterRegion.new(&"region.feira"))
		_main = (load(MAIN_SCENE) as PackedScene).instantiate()
		add_child_autofree(_main)
		_posts().drives_mouse = false
		watch_signals(_posts())
		var rope := _carriage().get_node("Cabin/LeftRope" if left else "Cabin/RightRope") as WindowRope
		_aim_at(rope.global_position + Vector3(0.0, -0.35, 0.0), 0.35 * signf(rope.position.x))
		await wait_physics_frames(2)
		assert_eq(_walker().aimed(), rope.get_node("Pick"), "the sight misses the rope")
		assert_true(_posts().can_use(_walker().aimed()))
		assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.turn_here")
		_posts()._unhandled_input(_interact())
		assert_eq(Game.rules.state.road, &"road.feira.to_wreck" if left else &"road.feira.to_people")
		assert_signal_emit_count(_posts(), "rope_pulled", 1)
		assert_false(_posts().can_use(rope.get_node("Pick")), "still to be pulled on the way")
		_posts()._unhandled_input(_interact())
		assert_signal_emit_count(_posts(), "rope_pulled", 1)
		Ride.arrive(Game)
		assert_eq(_posts().verb_of(rope.get_node("Pick")), "ui.use.move_on", "one way ahead")


# On the way there is nothing to pull for.
func test_the_ropes_do_nothing_on_the_road() -> void:
	Game.content = _saved_content
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.submit(TravelRoad.new(&"road.feira.to_wreck"))
	for path: String in ["Cabin/LeftRope/Pick", "Cabin/RightRope/Pick"]:
		assert_false(_posts().can_use(_carriage().get_node(path) as Area3D))


func _play_with_the_cloth(path: String, is_covered: Callable) -> void:
	var cloth := _carriage().get_node(path) as Node3D
	var sheet := cloth.get_node("Sheet") as MeshInstance3D
	assert_false(sheet.visible, "the cloth hangs down from the start")
	assert_true((cloth.get_node("Ties") as Node3D).visible, "the roll is not tied")
	# From the cloth's own side of the cabin: the sight reaches 1.1 m.
	var side := 0.2 * signf(cloth.position.x)
	_aim_at(cloth.global_position, side)
	await wait_physics_frames(2)
	assert_eq(_walker().aimed(), cloth.get_node("Pick"), "the sight misses the rolled cloth")
	assert_true(_posts().can_use(_walker().aimed()))
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.cover_window")
	_posts()._unhandled_input(_interact())
	assert_true(is_covered.call())
	cloth.call(&"_process", 1.0)
	assert_true(sheet.visible)
	assert_almost_eq((sheet.mesh as QuadMesh).size.y, 0.64, 0.001, "the cloth stopped short of the sill")
	assert_false((cloth.get_node("Ties") as Node3D).visible)
	_aim_at(cloth.global_position + Vector3(0.0, -0.3, 0.0), side)
	await wait_physics_frames(2)
	assert_eq(_walker().aimed(), cloth.get_node("Pick"), "the sight misses the cloth let down")
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.uncover_window")
	_posts()._unhandled_input(_interact())
	assert_false(is_covered.call())
	cloth.call(&"_process", 1.0)
	assert_false(sheet.visible)


# The window's post has a use while an ignored visitor looks in, even with no
# stop behind them, and none with the cloth down, which hides everything.
func test_the_window_shows_the_face_and_the_cloth_hides_it() -> void:
	var balance := Game.content.balance()
	balance.ignored_leave_weight = 0
	balance.ignored_window_weight = 1
	Game.content.visitor(KNOCKER).portrait = ContentFixture.portrait()
	# The door showed the knocker before they had a portrait: shown again, with it.
	_carriage().get_node("Portrait").call(&"_show", ContentFixture.portrait())
	var door_figure := _carriage().get_node("Portrait/Figure") as MeshInstance3D
	assert_true(door_figure.visible, "the knocker does not show at the door")
	var face := _carriage().get_node("WindowFace") as Node3D
	var figure := face.get_node("Figure") as MeshInstance3D
	assert_false(figure.visible, "a face at the window before anyone was ignored")
	_go_on_the_road()
	Game.submit(IgnoreVisitor.new(KNOCKER))
	assert_false(_posts().usable(RunState.POST_WINDOW))
	Game.submit(PassTime.new(Game.rules.state.ignored_due - Game.rules.state.time_of_day))
	assert_eq(Game.rules.face_at_window(), KNOCKER)
	assert_true(figure.visible, "the face does not show at the window")
	# The door's portrait first sees the ignored visitor go, then shows the door.
	_carriage().get_node("Portrait").call(&"_process", 60.0)
	assert_false(door_figure.visible, "the face shows at the door too")
	assert_false((face.get_node("Backdrop") as MeshInstance3D).visible, "the window shows a backdrop behind the face")
	assert_eq(_caption().text, "%s.held" % KNOCKER, "what the face says through the glass")
	assert_true(_posts().usable(RunState.POST_WINDOW))
	assert_true(_posts().enter(RunState.POST_WINDOW))
	# REGRESSÃO — review of #103: with no stop behind the face, the window's
	# "[R] Levantar" stood in the stop's plaque, hidden on the road.
	await wait_process_frames(2)
	var leave := _main.get_node("Interface/Stop/Leave") as Control
	assert_true(leave.is_visible_in_tree(), "the window on the road does not say how to get up")
	assert_true(_posts().leave())
	Game.submit(CoverWindow.new())
	assert_false(figure.visible, "the cloth left the face at the window")
	assert_false(_posts().usable(RunState.POST_WINDOW), "a window with the cloth down")


# REGRESSÃO — review of #98: the core takes the face's coming before a lightning
# of the same step so the flash lights it, but the window's portrait only knew of
# the face once the step ended, and let that flash go by.
func test_a_lightning_as_the_face_comes_lights_it() -> void:
	var balance := Game.content.balance()
	balance.ignored_leave_weight = 0
	balance.ignored_window_weight = 1
	Game.content.visitor(KNOCKER).portrait = ContentFixture.portrait()
	_go_on_the_road()
	Game.submit(IgnoreVisitor.new(KNOCKER))
	# Seated at the window as the face comes, the stop's searches aside.
	Game.rules.state.post = RunState.POST_WINDOW
	Game.rules.state.next_lightning = Game.rules.state.ignored_due
	Game.submit(PassTime.new(Game.rules.state.ignored_due - Game.rules.state.time_of_day))
	assert_eq(Game.rules.face_at_window(), KNOCKER)
	var face := _carriage().get_node("WindowFace")
	assert_gt(face.get(&"flash") as float, 0.0, "the flash went by the face")


# The roof's lens over the door sees only the visitor's layer: the face at the
# window must not join the door's visitor in it.
func test_the_roof_lens_never_sees_the_face_at_the_window() -> void:
	var face := _carriage().get_node("WindowFace") as Node3D
	for mesh: MeshInstance3D in face.find_children("*", "MeshInstance3D", true, false):
		assert_eq(mesh.layers & (1 << 4), 0, "%s is on the visitor's layer" % mesh.name)


# As a load does: a new RunRules on a saved state, wired to Game's signals.
func _swap_in(state: RunState) -> void:
	Game.rules.fact_recorded.disconnect(Game.fact_recorded.emit)
	Game.rules.state_changed.disconnect(Game.state_changed.emit)
	Game.rules = RunRules.new(Game.content, state)
	Game.rules.fact_recorded.connect(Game.fact_recorded.emit)
	Game.rules.state_changed.connect(Game.state_changed.emit)
	Game.state_changed.emit()


func _interact() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	return event


# REGRESSÃO — checklist of #88: the posts caught the mouse every frame and left
# it caught when the scene went away (the tests, later the flow controller).
func test_the_posts_give_the_mouse_back_when_they_leave() -> void:
	var before := Input.mouse_mode
	var posts := _posts()
	posts.drives_mouse = true
	posts._process(FRAME)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = before
		pending("this display server does not catch the mouse")
		return
	_main.remove_child(posts)
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE, "the mouse stayed caught")
	posts.free()
	Input.mouse_mode = before


func _investigated() -> int:
	return Game.rules.state.facts.count(FactTypes.INVESTIGATED, {"visitor": KNOCKER, "action": PERISCOPE})


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _walker() -> CabinWalker:
	return _carriage().get_node("Walker") as CabinWalker


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage") as Node3D


func _door_plaque() -> Control:
	return _main.get_node("Interface/Door/Plaque") as Control


func _caption() -> Label:
	return _main.get_node("Interface/JourneyCaption") as Label


# REGRESSÃO — review of #99: a stowaway is heard while the player talks at the
# door, and the caption fell on the visitor's lines.
func test_the_caption_keeps_clear_of_the_door_s_words() -> void:
	var previous := TranslationServer.get_locale()
	assert_true(_posts().enter(RunState.POST_DOOR))
	var caption := _caption() as JourneyCaption
	for language: String in ["pt_BR", "en"]:
		TranslationServer.set_locale(language)
		for noise: StringName in RunState.NOISES:
			Game.fact_recorded.emit(Fact.new(FactTypes.STOWAWAY_HEARD, 1, {"visitor": KNOCKER, "noise": noise}))
			await wait_process_frames(3)
			assert_true(caption.is_visible_in_tree())
			var box := caption.get_global_rect()
			assert_lte(caption.get_line_count() * caption.get_line_height(), roundi(box.size.y), "%s, %s: cut" % [language, noise])
			assert_true(Rect2(Vector2.ZERO, caption.get_parent_area_size()).encloses(box), "off the screen")
			for part: String in ["%Subtitle", "Choices", "%Leave", "%Reaction", "%Contest"]:
				var words := _door_plaque().get_node_or_null(part.trim_prefix("%")) as Control
				assert_not_null(words, part)
				if words != null:
					assert_false(words.get_global_rect().intersects(box), "%s, %s: over %s" % [language, noise, part])
			caption.wear(JourneyCaption.SHOWN_SECONDS + JourneyCaption.FADE_SECONDS + 0.1)
	TranslationServer.set_locale(previous)
	_posts().leave()
	await wait_process_frames(2)
	assert_eq(caption.offset_left, JourneyCaption.LOW.position.x, "it stayed beside the door")


# Stands the player in the middle of the cabin, looking at this point.
func _aim_at(point: Vector3, from_x := 0.2) -> void:
	var walker := _walker()
	walker.global_position = Vector3(from_x, 0.0, 0.2)
	var at := point - (walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	walker.place_eyes(1.0)


# At the camp (card #97) the logs are sat on as the bench is, the map knows the
# player is out, and its hint does not stand over the fire.
func test_at_the_camp_the_logs_are_seats_and_the_map_waits() -> void:
	Game.submit(HoldDoor.new(KNOCKER))
	Game.rules.state.visitors[KNOCKER].place = VisitorInstance.AWAY
	Game.state_changed.emit()
	# Still going, they alone would keep the line away.
	(_main.get_node("Interface/Door") as Control)._process(60.0)
	# Stuck in the cabin first: the line is on when they step out.
	var hint := _main.get_node("Interface/StuckHelp") as StuckHelp
	for step: float in StuckHelp.STEPS:
		hint.advance(step)
	assert_true(hint.visible, "nothing to compare with")
	var walker := _walker()
	var log_seat := _carriage().get_node("Camp").find_children("LogSeat*", "Area3D", true, false)[0] as Area3D
	var out := log_seat.global_basis.z
	walker.global_position = log_seat.global_position + out * 0.8 - Vector3(0.0, log_seat.global_position.y + 0.9, 0.0)
	walker.angles = Vector2(-0.9, atan2(out.x, out.z))
	walker.place_eyes(1.0)
	await wait_physics_frames(3)
	assert_true(walker.outside())
	assert_eq(walker.aimed(), log_seat, "the sight does not find the log")
	assert_true(_posts().can_use(log_seat))
	assert_eq(_posts().verb_of(log_seat), "ui.use.sit_log")
	hint.advance(0.0)
	assert_false(hint.visible, "the help's line over the camp")
	assert_true(_posts().use(log_seat))
	assert_true(walker.seated)


# On the road, with the knocker still at the door: at the refuge whoever is
# ignored only leaves (card #97).
func _go_on_the_road() -> void:
	Game.rules.state.region = &"region.somewhere"
	Game.state_changed.emit()
