# Watching the road through the door with nobody there (card #158), and what the
# Apresentador's applause does to the door (card #159): the way in and out by the
# real input, when the look reaches the core, and what a knock may not show.
# The rules of the look are in tests/core/test_pursuit_rules.gd and his figure in
# test_ringmaster_figure.gd. The Game autoload is shared by every test file, so its
# catalog and run are put back.
# Left out on purpose: how the road looks (tools/captura/perseguicao.gd).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261225
const FRAME := 1.0 / 30.0
const KNOCKER := &"visitor.knocker"

var _main: Node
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
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = 92.0
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.rules.state.pursuit.come(600)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false
	# Time is the tests' to pass.
	(_main.get_node("Clock") as Node).process_mode = Node.PROCESS_MODE_DISABLED


func test_interact_on_the_door_opens_it_to_the_road_and_again_shuts_it() -> void:
	await _aim_at_the_door()
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.watch_road")
	_press(&"interact")
	assert_eq(Game.rules.state.post, RunState.POST_DOOR)
	assert_true(_posts().watching_road())
	assert_false((_main.get_node("Interface/Door/Plaque") as Control).visible, "the plaques came up for nobody")
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)
	_run(1.0)
	assert_gt(_door_angle(), 0.9, "the door did not open")
	_press(&"interact")
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_false(Game.rules.watches_road())
	_run(1.5)
	assert_almost_eq(_door_angle(), 0.0, 0.03)


func test_leave_post_shuts_the_door_and_the_corner_says_so() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	var hint := _main.get_node("Interface/StandUpHint") as KeyPrompt
	hint._process(FRAME)
	assert_true(hint.visible)
	assert_eq(hint.verb_key, "ui.prompt.shut_door")
	_press(&"leave_post")
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_true(_walker().walking)
	hint._process(FRAME)
	assert_false(hint.visible)
	# On the seat the same corner says how to get up.
	_walker().crouched = true
	hint._process(FRAME)
	assert_eq(hint.verb_key, "ui.prompt.stand_up")


func test_the_look_reaches_the_core_once_the_door_is_open() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	_posts()._process(FRAME)
	assert_false(Game.rules.watches_road(), "he bows before the player can see him walk")
	_posts()._process(CabinPosts.LOOK_AFTER)
	assert_true(Game.rules.ringmaster_bows())
	_posts()._process(1.0)
	assert_eq(Game.rules.state.pursuit.bows, 1, "one look held is one bow")


func test_the_map_stops_the_look_and_closing_it_looks_again() -> void:
	_watch()
	var map := _main.get_node("Interface/Map") as Control
	map.show()
	_posts()._process(FRAME)
	assert_false(Game.rules.watches_road())
	assert_eq(_carriage().call(&"door_swing"), 0.0, "the door stays open with nobody holding it")
	assert_eq(_posts().mouse_mode_wanted(), Input.MOUSE_MODE_VISIBLE)
	map.hide()
	_posts()._process(FRAME)
	assert_false(Game.rules.watches_road())
	_posts()._process(CabinPosts.LOOK_AFTER)
	assert_true(Game.rules.watches_road())


# The gap is an investigation, paid in patience: a door already open must not show
# whoever comes to it.
func test_a_knock_shuts_the_door_at_once_and_gives_nothing_of_the_visitor() -> void:
	_watch()
	_run(1.0)
	assert_gt(_door_angle(), 0.9)
	Knocks.everyone(Game.rules)
	Game.state_changed.emit()
	assert_eq(Game.rules.visitor_at_door(), KNOCKER)
	assert_eq(_door_angle(), 0.0, "the door was still open with the visitor at it")
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_false(Game.rules.watches_road())
	assert_eq(_carriage().call(&"door_swing"), 0.0)
	assert_true(Game.rules.seen_tells(KNOCKER).is_empty())
	assert_false(Game.rules.investigated_this_encounter(KNOCKER, RunRules.DOOR_GAP))
	assert_eq(Game.rules.state.visitors[KNOCKER].patience_spent, 0)
	assert_true(_posts().enter(RunState.POST_DOOR), "the door does not take the player to the visitor")
	assert_false(_posts().watching_road())


# REGRESSÃO — review of #158: left at the door under the map, whoever knocked wore
# their patience as if answered, and could go before the player ever saw them.
func test_a_knock_under_the_map_stands_the_player_up_too() -> void:
	_watch()
	(_main.get_node("Interface/Map") as Control).show()
	_posts()._process(FRAME)
	Knocks.everyone(Game.rules)
	Game.state_changed.emit()
	_posts()._process(FRAME)
	assert_eq(Game.rules.visitor_at_door(), KNOCKER)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	Game.submit(PassTime.new(100000))
	assert_eq(Game.rules.visitor_at_door(), KNOCKER, "gone with nobody at the door")


func test_the_road_is_not_there_to_watch_from_the_refuge() -> void:
	_watch()
	Game.submit(ReturnToRefuge.new())
	_posts()._process(FRAME)
	assert_eq(Game.rules.state.post, RunState.WALKING)
	assert_false(_posts().usable(RunState.POST_DOOR))


func test_a_run_loaded_watching_opens_the_door_again() -> void:
	_watch()
	var state := RunSave.from_text(RunSave.to_text(Game.rules.state))
	assert_not_null(state)
	Game.rules.state_changed.disconnect(Game.state_changed.emit)
	Game.rules.fact_recorded.disconnect(Game.fact_recorded.emit)
	Game.rules = RunRules.new(Game.content, state)
	Game.rules.state_changed.connect(Game.state_changed.emit)
	Game.rules.fact_recorded.connect(Game.fact_recorded.emit)
	Game.state_changed.emit()
	_main.queue_free()
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false
	_posts()._process(FRAME)
	assert_true(_posts().watching_road())
	assert_eq(Game.rules.state.pursuit.bows, 1, "loading made him bow anew")


func test_a_screen_that_goes_stops_the_look() -> void:
	_watch()
	_main.remove_child(_posts())
	assert_false(Game.rules.watches_road())


# The map's key shows while nothing leads on (card #102): the road to watch,
# there whenever nobody knocks, would hide it for good.
func test_the_road_to_watch_does_not_count_as_something_to_do() -> void:
	assert_true(_posts().usable(RunState.POST_DOOR))
	assert_false(_posts().any_post_usable())
	Knocks.everyone(Game.rules)
	Game.state_changed.emit()
	assert_true(_posts().any_post_usable())


func test_the_lantern_in_hand_goes_down_out_of_the_way_of_the_road() -> void:
	_posts().use(_carriage().get_node("%LanternPick") as Area3D)
	_run(0.5)
	var held := (_carriage().get_node("%Lantern") as Node3D).global_position.y
	_watch()
	_run(1.0)
	assert_lt((_carriage().get_node("%Lantern") as Node3D).global_position.y, held - 0.2)


# Without sound, the dust and the shake are how near he is.
func test_each_clap_shakes_the_shut_door_more_the_nearer_he_is() -> void:
	var far := _clap(0.0)
	var near := _clap(1.0)
	assert_gt(near.x, far.x, "no more dust")
	assert_gt(near.y, far.y * 2.0, "no harder shake")
	assert_gt(far.y, 0.0)


func test_the_claps_close_together_never_cut_the_dust_that_falls() -> void:
	var carriage := _carriage()
	var sounds := carriage.get_node("Sounds") as GameSounds
	var dust := carriage.get_node("Cabin/ClapDust0") as CPUParticles3D
	var turns: int = carriage.get_script().get_script_constant_map()["CLAP_DUSTS"]
	assert_gt(turns * GameSounds.seconds_between_claps(1.0), dust.lifetime)
	for index: int in turns:
		assert_false((carriage.get_node("Cabin/ClapDust%d" % index) as CPUParticles3D).emitting)
		sounds.clapped.emit(1.0)
		assert_true((carriage.get_node("Cabin/ClapDust%d" % index) as CPUParticles3D).emitting)


func test_with_the_door_open_to_the_road_no_dust_falls_before_it() -> void:
	_watch()
	(_carriage().get_node("Sounds") as GameSounds).clapped.emit(1.0)
	var dust := _carriage().get_node("Cabin/ClapDust0") as CPUParticles3D
	assert_false(dust.emitting)
	assert_false(dust.visible)
	_posts().leave()
	assert_true(dust.visible)


# One pulse: the sound says each clap, once, and nothing while he bows.
func test_the_sounds_tell_each_clap_and_fall_silent_in_the_bow() -> void:
	var sounds := _carriage().get_node("Sounds") as GameSounds
	watch_signals(sounds)
	sounds._process(FRAME)
	assert_signal_emit_count(sounds, "clapped", 1)
	assert_almost_eq(get_signal_parameters(sounds, "clapped")[0] as float, Game.rules.ringmaster_proximity(), 0.001)
	_watch()
	for frame: int in 200:
		sounds._process(FRAME)
	assert_signal_emit_count(sounds, "clapped", 1)


# The most grains of one clap and the widest the door swings under it.
func _clap(near: float) -> Vector2:
	(_carriage().get_node("Sounds") as GameSounds).clapped.emit(near)
	var grains := 0
	for index: int in 4:
		var dust := _carriage().get_node("Cabin/ClapDust%d" % index) as CPUParticles3D
		if dust.emitting:
			grains = maxi(grains, dust.amount)
	var widest := 0.0
	for frame: int in 40:
		_carriage()._process(1.0 / 120.0)
		widest = maxf(widest, absf(_door_angle()))
	return Vector2(grains, widest)


func _watch() -> void:
	assert_true(_posts().enter(RunState.POST_DOOR))
	_posts()._process(FRAME)
	_posts()._process(CabinPosts.LOOK_AFTER)
	assert_true(Game.rules.watches_road())


func _run(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_posts()._process(FRAME)
		_walker()._process(FRAME)
		_carriage()._process(FRAME)


func _aim_at_the_door() -> void:
	_walker().global_position = Vector3(0.0, 0.0, -0.3)
	_walker().angles = Vector2.ZERO
	_walker().place_eyes(1.0)
	await wait_physics_frames(2)
	assert_eq(_walker().aimed(), _carriage().get_node("%DoorPick"))


# Through the window, as the player's own.
func _press(action: StringName) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event.duplicate() as InputEventKey
			key.pressed = true
			get_viewport().push_input(key, true)
			return


func _door_angle() -> float:
	return (_carriage().get_node("%DoorHinge") as Node3D).rotation.y


func _posts() -> CabinPosts:
	return _main.get_node("Posts")


func _carriage() -> Node3D:
	return _main.get_node("WorldView/World/Carriage")


func _walker() -> CabinWalker:
	return _carriage().get_node("Walker")
