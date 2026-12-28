# The carousel of the Feira on the screen (card #175), with the game's own
# catalog, since what turns is its model: it stands in the light with the mask
# behind, goes round in the dark, and the hook takes the mask as it comes by.
# The Game autoload is shared by every test file, so its catalog and run are put
# back.
# Left out on purpose: how it looks, checked by eye in captures; what the core
# decides (tests/core/test_carousel_rules.gd).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const FRAME := 1.0 / 30.0
const MASK := &"find.mask"
const Stage := preload("res://game/stage/stage.gd")

var _main: Node
var _stage: Node3D
var _view: StopView
var _hook: HookView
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
	Game.content = OldRing.content()
	Game.start_run(4)
	_open()
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.camp"
	_run_for(Stage.SET_OUT_SECONDS + 1.0)
	for road: StringName in [&"road.feira.gate_mask_theater", &"road.feira.mask_theater_carousel"]:
		Ride.take(Game, road)
		_quiet()
		_run_for(Stage.SET_OUT_SECONDS + 1.0)
	_quiet()


func test_it_stands_in_the_light_with_the_mask_behind_and_says_why() -> void:
	var at := _view.find_spot(MASK)
	_let_pass(3.0)
	assert_almost_eq(_view.find_spot(MASK), at, Vector3.ONE * 0.001)
	assert_false(_view.in_reach(MASK))
	assert_true(Game.submit(EnterPost.new(RunState.POST_WINDOW)))
	Game.state_changed.emit()
	assert_true(_note().visible)
	assert_eq(_note().text, "ui.stop.light_holds")
	Game.submit(PutOutLantern.new())
	assert_false(_note().visible, "the note stays in the dark")


func test_it_goes_round_in_the_dark_and_brings_the_mask_to_the_front() -> void:
	var behind := _view.find_spot(MASK)
	Game.submit(PutOutLantern.new())
	_let_pass(_half_turn())
	var front := _view.find_spot(MASK)
	assert_true(_view.in_reach(MASK))
	assert_gt(front.z, behind.z + 3.0, "it did not come nearer")
	_let_pass(_half_turn())
	assert_false(_view.in_reach(MASK))


func test_it_creaks_and_carries_its_lights_only_as_it_turns() -> void:
	var model: StopModel = _view.get(&"_here").get(&"model")
	var creak := model.find_child("Creak", true, false) as AudioStreamPlayer3D
	var lights: Array = model.get(&"_lights")
	var hung: Array = model.get(&"_hung")
	assert_eq(hung.size(), 2)
	var rests: Vector3 = lights[hung[0]].position
	assert_false(creak.playing)
	Game.submit(PutOutLantern.new())
	_turn_for(_half_turn())
	assert_true(creak.playing)
	assert_gt((lights[hung[0]].position as Vector3).distance_to(rests), 3.0)
	Game.submit(LightLantern.new())
	_let_pass(_half_turn() + 1.0)
	assert_false(creak.playing, "it creaks standing")


# Card #182: the tune is what times the hook in the dark, so it is one turn long and
# begins where the ring is.
func test_the_music_is_one_turn_long_and_goes_with_it() -> void:
	assert_almost_eq(CarouselMusic.ORGAN.get_length() * PassTime.STEPS_PER_SECOND, float(Game.rules.turn_length()), 0.01)
	var music := _view.find_child("Organ", true, false) as CarouselMusic
	_turn_for(1.0)
	assert_false(music.playing, "it plays in the light")
	Game.submit(PutOutLantern.new())
	_turn_for(1.5)
	assert_true(music.playing)
	assert_almost_eq(music.pitch_scale, 1.0, CarouselMusic.BEND + 0.001)
	_turn_for(_half_turn())
	assert_almost_eq(music.pitch_scale, 1.0, CarouselMusic.BEND + 0.001, "it does not hold its pace")


func test_with_the_light_the_music_ends_the_turn_dies_with_it_and_the_ring_is_heard_to_stop() -> void:
	var heard: Array[StringName] = []
	(_main.get_node("WorldView/World/Carriage/Sounds") as GameSounds).played.connect(func(sound: StringName) -> void: heard.append(sound))
	var music := _view.find_child("Organ", true, false) as CarouselMusic
	Game.submit(PutOutLantern.new())
	_turn_for(_half_turn())
	Game.submit(LightLantern.new())
	_turn_for(1.0)
	assert_true(music.playing, "it stops before the ring")
	assert_does_not_have(heard, GameSounds.CAROUSEL_STOPS)
	var slowed := false
	for step: int in 90:
		_turn_for(0.1)
		slowed = slowed or (music.playing and music.pitch_scale < 0.6)
	assert_true(slowed, "it was cut at full speed")
	assert_false(music.playing)
	assert_eq(heard.count(GameSounds.CAROUSEL_STOPS), 1)


# What lay fallen on the ground does not go round with the rest.
func test_the_fallen_horse_stays_where_it_lies() -> void:
	var fallen := _view.find_child("tripo_horse_pale_9", true, false) as Node3D
	var carrier := _view.find_child("tripo_horse_pale_2", true, false) as Node3D
	var lies := fallen.position
	var rode := carrier.position
	Game.submit(PutOutLantern.new())
	_let_pass(_half_turn())
	assert_eq(fallen.position, lies)
	assert_gt(carrier.position.distance_to(rode), 3.0)


func test_the_hook_takes_the_mask_as_it_comes_by() -> void:
	Game.submit(PutOutLantern.new())
	_let_pass(_half_turn())
	_aim()
	assert_true(_hook.ready_to_catch(), "the hook over the mask does not light up")
	_throw()
	assert_true(Game.rules.has_show_piece(&"mask") or Game.rules.held_by() != &"")


# The mask moves on while the hook flies, and a good throw still ends at it.
func test_the_hook_follows_the_mask_as_it_flies() -> void:
	Game.submit(PutOutLantern.new())
	_let_pass(_half_turn())
	_aim()
	_hook.pull()
	Game.submit(PassTime.new(3))
	for frame: int in 6:
		_step(FRAME)
	assert_eq(_hook.phase, HookView.Phase.FLY)
	assert_almost_eq(_hook.get(&"_landing") as Vector3, _view.find_spot(MASK), Vector3.ONE * 0.15)
	assert_gt((_hook.get(&"_landing") as Vector3).distance_to(_view.aimed_at(_hook.get(&"_lens") as Camera3D, _view.find_spot(MASK).z)), 0.2)


func test_the_hook_does_not_reach_the_mask_behind() -> void:
	Game.submit(PutOutLantern.new())
	_aim()
	assert_false(_hook.ready_to_catch())
	_throw()
	assert_false(Game.rules.has_show_piece(&"mask"))
	assert_eq(Game.rules.held_by(), &"")


# REGRESSÃO — review of #175: a miss went as deep as the mask behind the column, and
# the hook sank into the ground on its way there.
func test_a_miss_lands_on_the_plane_of_the_stop() -> void:
	Game.submit(PutOutLantern.new())
	_aim()
	var landing: Vector3 = _hook.get(&"_landing")
	var painting: Object = _view.get(&"_here")
	assert_almost_eq(landing.z, painting.call(&"plane") as float, 0.01)


# REGRESSÃO — review of #175: left in the dark, it froze halfway in full view and
# creaked on.
func test_left_in_the_dark_it_goes_on_turning_until_it_is_gone() -> void:
	Game.submit(PutOutLantern.new())
	var carrier := _view.find_child("tripo_horse_pale_2", true, false) as Node3D
	_turn_for(3.0)
	assert_true(Game.submit(TravelRoad.new(&"road.feira.carousel_ferris_wheel")))
	_step(FRAME)
	var was := carrier.position
	_run_for(1.0)
	assert_gt(carrier.position.distance_to(was), 0.5, "it froze as the carriage left")


# A run opened halfway round shows it there at once.
func test_a_run_loaded_halfway_round_stands_halfway_round() -> void:
	Game.submit(PutOutLantern.new())
	_let_pass(_half_turn())
	var at := _view.find_spot(MASK)
	var state := RunSave.from_text(RunSave.to_text(Game.rules.state))
	Game.rules = RunRules.new(Game.content, state)
	Game.rules.fact_recorded.connect(Game.fact_recorded.emit)
	Game.rules.state_changed.connect(Game.state_changed.emit)
	_open()
	_step(FRAME)
	assert_almost_eq(_view.find_spot(MASK), at, Vector3.ONE * 0.2)


func _open() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	window.add_child(_main)
	add_child_autofree(window)
	_stage = _main.get_node("WorldView/World/Carriage/Stage")
	_view = _main.get_node("WorldView/World/Carriage/StopView")
	_hook = _view.hook()
	_stop = _main.get_node("Interface/Stop")
	_posts().drives_mouse = false


func _half_turn() -> float:
	return Game.rules.turn_length() * 0.5 / PassTime.STEPS_PER_SECOND


# Nobody knocks, no lightning and no Ringmaster: only the carousel.
func _quiet() -> void:
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	Game.rules.state.pursuit = Pursuit.new()


func _aim() -> void:
	assert_true(Game.submit(EnterPost.new(RunState.POST_HATCH)))
	_step(FRAME)
	if not _hook.is_out():
		_hook.take_out()
	var lens := _hook.get(&"_lens") as SeatedCamera
	lens.sway = Vector2.ZERO
	lens.angles = _view.angles_to(_view.find_spot(MASK))
	lens._process(0.0)
	_hook.call(&"_measure")


func _throw() -> void:
	_hook.pull()
	_run_for(HookView.FLY_SECONDS)


# The game's clock and the screen together.
func _let_pass(seconds: float) -> void:
	_turn_for(seconds)
	_run_for(1.0)


func _turn_for(seconds: float) -> void:
	for step: int in roundi(seconds * PassTime.STEPS_PER_SECOND):
		Game.submit(PassTime.new(1))
		for frame: int in 3:
			_step(FRAME)


func _run_for(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME) + 1:
		_step(FRAME)


func _step(delta: float) -> void:
	_stage._process(delta)
	_view._process(delta)
	_hook._process(delta)
	_stop._process(delta)
	_posts()._process(delta)


func _note() -> Label:
	return _stop.get(&"_note") as Label


func _posts() -> Node:
	return _main.find_child("Posts", true, false)
