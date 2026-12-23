# The trial stretch with the Apresentador (card #153) from the road to each of its
# ends, with the real catalog and scenes, played fast.
# Left out on purpose: how it looks and sounds, and whether it frightens, which is
# what card #155 asks of people.
extends GutTest

const TRIAL := "res://game/trial/trial.tscn"
const TrialScene := preload("res://game/trial/trial.gd")
const Part := TrialScene.Part
const FAST := 10.0
const WAIT := 30.0

var _saved_content: ContentDB
var _saved_rules: RunRules
var _trial: TrialScene


func before_each() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	Game.content = ContentDB.load_dir()
	_trial = (load(TRIAL) as PackedScene).instantiate() as TrialScene
	_trial.tuning = _trial.tuning.duplicate() as PursuitTuning
	_trial.tuning.road_seconds = 6.0
	_trial.tuning.knock_after = 1000.0
	Engine.time_scale = FAST
	add_child(_trial)
	_trial._posts.drives_mouse = false


func after_each() -> void:
	Engine.time_scale = 1.0
	_trial.free()
	Game.content = _saved_content
	Game.rules = _saved_rules


func test_he_takes_the_passenger_first_and_then_the_player() -> void:
	assert_eq(_trial._riders.shown(), [TrialScene.PASSENGER])
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._taking), "the scene of the one taken plays")
	assert_true(await _until(func() -> bool: return not _trial._taking))
	assert_eq(_trial._riders.shown(), [], "the bench is empty")
	assert_eq(_trial.part, Part.STOP if _trial._view.halted() else Part.ROAD_IN)
	assert_true(_trial._posts.is_processing(), "the player has the cabin back")
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial.part == Part.TAKEN))
	assert_false(_trial._goal.visible, "nothing to read over him")
	assert_true(await _until(func() -> bool: return _trial.part == Part.OVER))
	assert_eq(_trial._end_text.text, "ui.trial.end_taken")


func test_whoever_knocks_goes_before_whoever_is_inside() -> void:
	await _to_the_stop()
	_trial._at_stop = 2000.0
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == TrialScene.KNOCKER))
	assert_false(_trial.can_peek(), "whoever knocks hides the road")
	assert_true(_trial._posts.enter(RunState.POST_DOOR))
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == &""))
	assert_eq(_trial._riders.shown(), [TrialScene.PASSENGER])
	assert_true(await _until(func() -> bool: return _trial._posts.post() == RunState.WALKING), "the door lets the player go")
	assert_gt(_trial.pursuer.distance, 1.0)


func test_a_knock_shuts_the_gap_the_player_watches_by() -> void:
	await _to_the_stop()
	_trial.peek()
	assert_true(await _until(func() -> bool: return _trial.pursuer.bowing()), "he bows at a look")
	_trial._at_stop = 2000.0
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() != &""))
	await wait_process_frames(2)
	assert_false(_trial.peeking)
	assert_eq(_trial._carriage.call(&"door_swing"), 0.0, "nobody is seen for free")


func test_the_mask_is_in_the_hooks_reach_only_in_the_dark() -> void:
	await _to_the_stop()
	assert_false(Game.rules.finds_to_hook().has(TrialScene.MASK))
	assert_true(Game.submit(PutOutLantern.new()))
	assert_true(Game.rules.finds_to_hook().has(TrialScene.MASK))
	assert_true(_trial._posts.usable(RunState.POST_HATCH))
	assert_true(await _until(func() -> bool: return _trial._view.find_spot(TrialScene.MASK) == StopView.OUT_OF_REACH), "it goes behind")
	assert_true(await _until(func() -> bool: return _trial._view.find_spot(TrialScene.MASK) != StopView.OUT_OF_REACH), "and comes round")


func test_the_mask_rides_the_white_horse_and_a_throw_near_it_is_ready() -> void:
	await _to_the_stop()
	assert_true(Game.submit(PutOutLantern.new()))
	assert_true(_trial._posts.enter(RunState.POST_HATCH))
	var hook := _trial._view.hook()
	assert_true(await _until(func() -> bool: return hook.phase == HookView.Phase.AIM))
	assert_true(await _until(func() -> bool: return _trial._view.find_spot(TrialScene.MASK) != StopView.OUT_OF_REACH))
	var spot := _trial._view.find_spot(TrialScene.MASK)
	var here := _trial._view._here
	if here.model != null and here.model.visible:
		var carrier := here.model.find_child(TrialCarousel.CARRIER, true, false) as Node3D
		var over := here.root.global_transform * spot - carrier.global_position
		assert_lt(Vector2(over.x, over.z).length(), 0.15, "on that horse's pole")
		assert_false(here.rides._horses[0].visible, "no painted horse over the model")
	else:
		var white: MeshInstance3D = here.rides._horses[0]
		assert_almost_eq(spot.x, (here.rides.position + white.position).x, 0.05)
	hook._lens.angles = _trial._view.angles_to(spot) + Vector2(0.04, 0.0)
	assert_true(await _until(func() -> bool: return hook.ready_to_catch()))
	hook.pull()
	assert_true(await _until(func() -> bool: return hook.phase == HookView.Phase.WIND))
	assert_eq(Game.rules.state.facts.count(FactTypes.FIND_COLLECTED), 0, "not before it is wound in")
	_trial._winch.progress = 0.98
	Input.action_press(&"hook_pull")
	assert_true(await _until(func() -> bool: return Game.rules.state.facts.count(FactTypes.FIND_COLLECTED) == 1))
	Input.action_release(&"hook_pull")
	assert_true(_trial.pursuer.angry, "the mask was his")
	assert_true(await _until(func() -> bool: return _trial._said.has("ui.trial.says_mask")))


func test_the_mask_is_tied_to_the_pole_and_turns_with_the_carousel() -> void:
	await _to_the_stop()
	assert_true(Game.submit(PutOutLantern.new()))
	await wait_process_frames(2)
	var here := _trial._view._here
	var mask := here._finds[TrialScene.MASK]
	_trial._view.set_process(false)
	for step: int in 12:
		here.turned = wrapf(TAU * step / 12.0 + 0.1, -PI, PI)
		here.rides.turn(here.turned, 0.0)
		_trial._view._process(0.0)
		var solid := here.model != null and here.model.visible
		var pole := here.rides.position + here.rides._poles[0].position
		if solid:
			var carrier := here.model.find_child(TrialCarousel.CARRIER, true, false) as Node3D
			pole = here.root.global_transform.affine_inverse() * carrier.global_position
		assert_almost_eq(mask.position.x, pole.x, 0.12 if solid else 0.001, "on the pole")
		assert_almost_eq(mask.position.z, pole.z, 0.12 if solid else 0.001, "on the pole")
		assert_almost_eq(mask.position, here.rides.position + here.rides._straps.position, Vector3.ONE * 0.001, "in its straps")
		assert_gt(Vector2(mask.basis.z.x, mask.basis.z.z / (1.0 if solid else TrialCarousel.PRESSED)).normalized().dot(Vector2(sin(here.turned), cos(here.turned))), 0.99, "facing out")
		if solid:
			var middle := here.model.position + (here.rides._ring as Node3D).position
			var out := Vector2(mask.position.x - middle.x, mask.position.z - middle.z).normalized()
			assert_gt(out.dot(Vector2(sin(here.turned), cos(here.turned))), 0.97, "the horse is where the turn says")
			continue
		# Pressed as it is, no part of it goes through the painting.
		var box := mask.transform * mask.get_aabb()
		var plane := here.rides.position.z
		assert_true(box.position.z > plane or box.end.z < plane, "at %.1f it crosses the painting" % here.turned)


func test_with_the_mask_taken_its_straps_go_and_the_knots_stay() -> void:
	await _to_the_stop()
	assert_true(Game.submit(PutOutLantern.new()))
	await wait_process_frames(2)
	var rides := _trial._view._here.rides
	assert_true(rides._straps.visible)
	_trial._view.find_on_hook(TrialScene.MASK)
	await wait_process_frames(2)
	assert_false(rides._straps.visible)
	assert_true(rides._knots.visible)


func test_letting_the_rope_go_leaves_the_mask_where_it_was() -> void:
	await _to_the_stop()
	assert_true(Game.submit(PutOutLantern.new()))
	assert_true(_trial._posts.enter(RunState.POST_HATCH))
	var hook := _trial._view.hook()
	assert_true(await _until(func() -> bool: return hook.phase == HookView.Phase.AIM))
	hook._target = TrialScene.MASK
	hook._quality = 1.0
	hook._land()
	assert_eq(hook.phase, HookView.Phase.WIND)
	assert_true(hook.can_stop())
	hook.stop()
	assert_eq(hook.phase, HookView.Phase.BACK)
	assert_true(Game.rules.finds_to_hook().has(TrialScene.MASK))
	assert_eq(_trial._winch.speed, 0.0)


func test_the_rope_pulled_back_brings_him_nearer_but_not_to_the_door() -> void:
	_trial.pursuer.distance = 30.0
	_trial._winch.yanked.emit()
	assert_almost_eq(_trial.pursuer.distance, 30.0 - _trial.tuning.yank_seconds, 0.001)
	_trial.pursuer.distance = 2.0
	_trial._winch.yanked.emit()
	assert_almost_eq(_trial.pursuer.distance, 1.0, 0.001)


func test_the_passenger_tells_to_look_only_on_the_first_road() -> void:
	await _to_the_stop()
	_trial._time = _trial.tuning.claps_after + TrialScene.INSISTS_AFTER + 1.0
	_trial._said.erase("ui.trial.says_look")
	_trial.part = TrialScene.Part.ROAD_OUT
	_trial.pursuer.left_behind()
	_trial._passenger_speaks(false)
	assert_false(_trial._said.has("ui.trial.says_look"), "leaving gives the bows back, and is not a player who never looked")


func test_leaving_with_the_mask_ends_the_stretch() -> void:
	await _to_the_stop()
	_take_the_mask()
	_trial.pursuer.distance = 20.0
	_leave_the_carousel()
	assert_eq(_trial.part, Part.ROAD_OUT)
	assert_almost_eq(_trial.pursuer.distance, 20.0 + _trial.tuning.lead_on_leaving, 1.0, "leaving gains some road on him")
	assert_true(await _until(func() -> bool: return _trial.part == Part.OVER))
	assert_eq(_trial._end_text.text, "ui.trial.end_with_mask")


# REGRESSÃO — Leonardo's game on 22/12: he took the lamplighter 0.3 s before the road ran out, and
# the words of the end came over the scene.
func test_the_end_of_the_road_waits_for_the_one_being_taken() -> void:
	await _to_the_stop()
	_leave_the_carousel()
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._taking))
	_end_the_road()
	var cut := [false]
	assert_true(await _until(func() -> bool:
		cut[0] = cut[0] or (_trial.part == Part.OVER and _trial._taken_scene.playing())
		return _trial.part == Part.OVER))
	assert_false(cut[0], "the scene plays to its end")
	assert_eq(_trial._end_text.text, "ui.trial.end_without_mask", "and then the stretch ends")


# REGRESSÃO — review of #153's fixes, down to the blink of dark: the end covered the words,
# or never came, and the light went the wrong way.
func test_what_became_of_the_one_taken_can_be_read_before_the_end() -> void:
	await _to_the_stop()
	_leave_the_carousel()
	_someone_on_the_step()
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._dim_left > 0.0))
	_end_the_road()
	assert_true(await _until(func() -> bool: return _trial._said.has("ui.trial.says_taken")))
	var said_at := _trial._time
	assert_true(await _until(func() -> bool: return _trial.part == Part.OVER))
	assert_gt(_trial._time - said_at, 2.5, "the passenger's line has time")


func test_after_the_scene_the_words_say_who_was_taken_before_the_end() -> void:
	await _to_the_stop()
	_leave_the_carousel()
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._taking))
	_end_the_road()
	assert_true(await _until(func() -> bool: return not _trial._taking))
	var back_at := _trial._time
	assert_string_contains(_trial.goal(), tr("visitor.lamplighter.name"))
	assert_true(await _until(func() -> bool: return _trial.part == Part.OVER))
	assert_gt(_trial._time - back_at, 2.0)


func test_nobody_is_taken_once_the_stretch_is_over() -> void:
	await _to_the_stop()
	_leave_the_carousel()
	_trial.pursuer.distance = 0.01
	_end_the_road()
	assert_true(await _until(func() -> bool: return _trial.part == Part.OVER))
	assert_false(_trial._taken_scene.playing(), "not in the frame the end came either")


func test_a_wait_for_the_scene_ends_when_he_takes_someone_else() -> void:
	await _to_the_stop()
	_trial._clear_the_screen()
	_trial._waited = 1.0
	_someone_on_the_step()
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._dim_left > 0.0))
	assert_eq(_trial._waited, 0.0, "or the road would never end")
	assert_true(_trial._posts.is_processing(), "the player has the cabin back")


func test_with_the_lantern_lit_the_cabin_does_not_brighten_as_he_takes_someone() -> void:
	var ambient: Environment = _trial._carriage.get(&"_ambient")
	await wait_process_frames(2)
	var lit := ambient.ambient_light_energy
	_trial._dim_the_light()
	await wait_process_frames(2)
	assert_lte(ambient.ambient_light_energy, lit)


func test_whoever_is_at_the_door_goes_in_a_blink_of_dark() -> void:
	var ambient: Environment = _trial._carriage.get(&"_ambient")
	await _to_the_stop()
	_trial._at_stop = 2000.0
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == TrialScene.KNOCKER))
	# On foot: the gap and the periscope show them as well as the door's post.
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == &""))
	assert_true(_trial._carriage.get(&"blackout"), "nobody sees them vanish")
	assert_eq(ambient.ambient_light_energy, 0.0, "dark in the very frame they go")
	assert_true(await _until(func() -> bool: return not _trial._carriage.get(&"blackout")))
	assert_true(_trial._carriage.get(&"dimmed"), "a blink, and then the gloom")


# Matheus's game on 22/12: he took the mask and left before the knock, and played the
# stretch without its door.
func test_whoever_is_quick_with_the_mask_still_hears_the_knock() -> void:
	await _to_the_stop()
	_take_the_mask()
	var taken := _trial._at_stop
	assert_eq(Game.rules.visitor_at_door(), &"", "not in the same instant")
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == TrialScene.KNOCKER))
	assert_between(_trial._at_stop - taken, 1.0, 4.0)
	assert_true(Game.submit(TravelRoad.new(&"road.feira.carousel_ferris_wheel")), "leaving them there is a choice")


func test_the_goal_goes_from_the_look_to_the_way_out() -> void:
	assert_eq(_trial.goal(), "", "nothing to do before the first clap")
	_trial._time = _trial.tuning.claps_after
	assert_eq(_trial.goal(), tr("ui.trial.goal_look"))
	_trial.pursuer.bows_given = 1
	assert_eq(_trial.goal(), tr("ui.trial.goal_road"))
	await _to_the_stop()
	assert_eq(_trial.goal(), tr("ui.trial.goal_put_out").format({"key": _trial._lantern_key.key_name()}))
	assert_true(_trial._posts.shows_lantern_key(), "the key it tells works at once")
	_press(&"lantern")
	assert_eq(_trial.goal(), tr("ui.trial.goal_fish"))


# REGRESSÃO — Leonardo's game on 22/12: with the lantern out, the bride was taken in a picture all
# black, as at the player's own end, and he thought he had died.
func test_whoever_is_outside_is_taken_in_the_gloom_and_not_in_the_black() -> void:
	assert_true(Game.submit(PutOutLantern.new()))
	var ambient: Environment = _trial._carriage.get(&"_ambient")
	assert_true(await _until(func() -> bool: return ambient.ambient_light_energy > 1.0), "the eyes are used to the dark")
	_trial._dim_the_light()
	await wait_process_frames(2)
	assert_false(_trial._carriage.get(&"blackout"), "a gloom, not the black he took for his own end")
	assert_between(ambient.ambient_light_energy, 0.7, 0.95, "darker than with the lantern out, and still a cabin")
	assert_true(await _until(func() -> bool: return ambient.ambient_light_energy > 1.0), "the light comes back")


func test_the_passenger_says_it_was_not_us_once_the_light_is_back() -> void:
	await _to_the_stop()
	_trial._at_stop = 2000.0
	assert_true(await _until(func() -> bool: return Game.rules.visitor_at_door() == TrialScene.KNOCKER))
	_trial.pursuer.distance = 0.01
	assert_true(await _until(func() -> bool: return _trial._carriage.get(&"dimmed")))
	assert_false(_trial._said.has("ui.trial.says_taken"), "not over the scream")
	assert_true(await _until(func() -> bool: return _trial._said.has("ui.trial.says_taken")))
	assert_false(_trial._carriage.get(&"dimmed"))
	assert_string_contains(_trial.goal(), tr("visitor.bride.name"))
	assert_eq(_trial.part, Part.STOP, "the game goes on")


func test_the_map_is_shut_on_the_road_and_open_at_the_stop() -> void:
	_press(&"map_toggle")
	assert_false(_trial._map.visible)
	await _to_the_stop()
	_press(&"map_toggle")
	assert_true(_trial._map.visible)
	var roads := Game.rules.known_roads(TrialScene.REGION)
	assert_true(roads.has(&"road.feira.carousel_ferris_wheel"), "there is a road on: %s" % [roads])


func test_it_gives_back_what_it_borrowed() -> void:
	assert_eq(TrialScene.Stage.ride_seconds, 6.0)
	_trial._exit_tree()
	assert_eq(TrialScene.Stage.ride_seconds, TrialScene.Stage.RIDE_SECONDS)
	var stop := Game.content.stop(TrialScene.CAROUSEL)
	assert_false(stop.finds.any(func(entry: StopFindDef) -> bool: return entry.turns_in_the_dark))


func _to_the_stop() -> void:
	assert_true(await _until(func() -> bool: return _trial.part == Part.STOP), "the carriage reaches the carousel")


# In by the door, as in any run, and then out on the step.
func _someone_on_the_step() -> void:
	var knocker: VisitorInstance = Game.rules.state.visitors[TrialScene.KNOCKER]
	knocker.knock_again()
	assert_true(Game.submit(OpenDoor.new(TrialScene.KNOCKER)))
	knocker.place = VisitorInstance.ON_STEP


func _leave_the_carousel() -> void:
	assert_true(Game.submit(TravelRoad.new(&"road.feira.carousel_ferris_wheel")))


func _end_the_road() -> void:
	_trial._stage._ride_elapsed = TrialScene.Stage.ride_seconds


func _take_the_mask() -> void:
	assert_true(Game.submit(PutOutLantern.new()))
	while Game.rules.state.facts.count(FactTypes.FIND_COLLECTED) == 0 and Game.rules.has_hook():
		assert_true(Game.submit(PullHook.new(TrialScene.MASK, 1.0)))
		if Game.rules.held_by() != &"":
			assert_true(Game.submit(InsistHook.new(1.0)))


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_trial.get_viewport().push_input(event)


# Up to WAIT seconds of the game, not of the clock.
func _until(done: Callable) -> bool:
	var left := WAIT
	while not done.call():
		await get_tree().process_frame
		left -= get_process_delta_time()
		if left <= 0.0:
			return false
	return true


# Matheus's first game on 22/12: opened as he opens it, the run was laid before the
# catalog was loaded, and the tests, which open it late, saw nothing.
func test_it_opens_straight_from_the_command_line() -> void:
	var said: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--quit-after", "20", TRIAL], said, true)
	var text := "".join(said)
	# Up to the accent: Windows reads the output in another encoding.
	assert_string_contains(text, "0.0  come")
	assert_false(text.contains("SCRIPT ERROR"), text)
