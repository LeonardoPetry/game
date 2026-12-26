# The scares of the run (cards #207 and #199, game/scares/): how they are spread, when
# someone may spy, what counts as seeing them, and that nothing stays behind. Time is
# driven by hand on the carriage alone; Game's catalog and run are put back.
# Left out on purpose: whether it frightens, which Matheus judged in the trial stretch
# (card #153) and only playing tells; and the numbers of the pace, a Proposta.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const Doing := WindowSpy.Doing
const SEED := 20261226
const REGION := &"region.feira"
const TURNED := &"visitor.bride"
const FACE := Vector3(1.42, 1.17, -0.02)
const STEP := 0.05

var _saved_content: ContentDB
var _saved_rules: RunRules
var _carriage: Node3D
var _scares: Scares
var _spy: WindowSpy
var _walker: CabinWalker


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
	Game.content = ContentDB.load_dir()
	Game.start_run(SEED)
	assert_true(Game.submit(EnterRegion.new(REGION)))
	_quiet_outside()
	_carriage = (load(CARRIAGE) as PackedScene).instantiate() as Node3D
	add_child_autofree(_carriage)
	_walker = _carriage.get_node("Walker") as CabinWalker
	_scares = _carriage.get_node("Scares") as Scares
	_scares.set_process(false)
	_scares.nerves.set_process(false)
	_walker.set_process(false)
	_scares.advance(0.0)
	_spy = _scares.window


func test_a_run_has_a_few_never_the_same_twice_running_and_never_on_the_first_road() -> void:
	var kinds: Array[StringName] = [&"a", &"b", &"c"]
	var came := 0
	var silent_runs := 0
	for run_seed: int in 200:
		var last := Scares.NONE
		var before := Scares.NONE
		assert_eq(Scares.kind_on(run_seed, 1, last, kinds), Scares.NONE)
		var in_a_row := 0
		for road: int in range(2, 13):
			var kind := Scares.kind_on(run_seed, road, last, kinds)
			assert_eq(Scares.kind_on(run_seed, road, last, kinds), kind, "the same run, the same road")
			if kind == Scares.NONE:
				in_a_row += 1
				silent_runs += 1
				continue
			assert_ne(kind, before, "not the last one that came")
			before = kind
			last = kind
			came += 1
	assert_between(came / 200.0, 4.0, 9.0, "a run of a dozen roads has a few")
	assert_gt(silent_runs, 200, "and whole roads of nothing")


func test_they_grow_more_frequent_as_the_run_goes_on() -> void:
	var early := 0
	var late := 0
	for run_seed: int in 600:
		early += int(Scares.kind_on(run_seed, 2, Scares.NONE) != Scares.NONE)
		late += int(Scares.kind_on(run_seed, 12, Scares.NONE) != Scares.NONE)
	assert_gt(late, early + 60)


func test_a_road_that_has_one_has_it_once_and_a_stop_ends_it() -> void:
	_ride()
	_scares.advance(0.0)
	_scares.planned = Scares.WINDOW
	_scares._when = 0.5
	_face(WindowSpy.OPENING)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.NOTHING, "not at once")
	_ride_to(0.5)
	_scares.advance(STEP)
	_scares.advance(Omen.WARNS)
	assert_eq(_spy.doing, Doing.SPYING, "after the carriage creaked")
	assert_eq(_scares.planned, Scares.NONE)
	Game.submit(PassTime.new(Game.rules.state.road_left))
	assert_false(Game.rules.on_road())
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.NOTHING, "nobody spies at the stop")
	assert_null(_spy._body)


func test_the_plan_is_made_as_a_road_begins() -> void:
	_scares._road = 0
	for time: int in 3:
		_ride()
		_scares.advance(STEP)
		assert_eq(_scares.planned, Scares.kind_on(SEED, time + 1, Scares.NONE, _scares._possible()))
		assert_between(_scares._when, Scares.WHEN.x, Scares.WHEN.y)
		Game.submit(PassTime.new(Game.rules.state.road_left))
		_quiet_outside()
		_scares.advance(STEP)
		assert_eq(_scares.planned, Scares.NONE)


# With the kinds the game has, not made-up ones: with only one, it came once a run. The
# stowaway leaves only the window.
func test_the_window_has_more_than_one_in_a_run() -> void:
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.ON_ROOF
	assert_eq(_scares._possible(), [Scares.WINDOW] as Array[StringName])
	var came: Array[int] = []
	for road: int in range(1, 15):
		_ride()
		_scares.advance(STEP)
		if _scares.planned == Scares.WINDOW:
			came.append(road)
			_spy.came.emit()
		Game.submit(PassTime.new(Game.rules.state.road_left))
		_quiet_outside()
		_scares.advance(STEP)
	assert_gt(came.size(), 1)
	for index: int in range(1, came.size()):
		assert_gt(came[index] - came[index - 1], 1, "a quiet road between two of the same")


# From near, a window past the angle may still have an edge on screen.
func test_nobody_comes_while_an_edge_of_the_window_is_on_screen() -> void:
	_ride()
	assert_true(Game.submit(CoverWindow.new()), "only the left one is open")
	_walker.global_position = Vector3(-0.62, 0.0, 0.175)
	_walker.place_eyes(0.0)
	var eyes := _walker.eyes.global_position
	_walker.angles = Vector2(0.0, PI * 0.5 - deg_to_rad(68.0))
	_walker.place_eyes(0.0)
	var edge := _scares.to_global(Vector3(-WindowSpy.OPENING.x, eyes.y, WindowSpy.OPENING.z - WindowSpy.OPENING_HALF.x))
	assert_gt(_spy._angle_to(WindowSpy._mirrored(WindowSpy.OPENING, true)), WindowSpy.UNSEEN_BEYOND)
	assert_true(_walker.eyes.is_position_in_frustum(edge))
	_spy.send(TURNED)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING)


# The bones it moves are named alike in every body.
func test_everyone_with_a_body_can_spy() -> void:
	_ride()
	_scares.advance(0.0)
	var bodies := 0
	for def: VisitorDef in Game.content.visitors():
		if BenchRiders.body_of(def.id) == null:
			continue
		bodies += 1
		_scares.planned = Scares.NONE
		_face(WindowSpy.OPENING)
		_spy.send(def.id)
		_scares.advance(STEP)
		assert_eq(_spy.doing, Doing.SPYING, def.id)
		_the_body_is_outside()
		_spy.quiet()
	assert_gt(bodies, 1)


func test_they_come_while_the_player_looks_away_and_slip_away_when_seen() -> void:
	watch_signals(_spy)
	_ride()
	_send()
	assert_true(_spy._left, "at the window the player does not look at")
	for step: int in 20:
		_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.SPYING, "unseen, they stay")
	_face(_spy.face_at())
	_scares.advance(0.05)
	assert_signal_not_emitted(_spy, "seen", "a glimpse is not a look")
	assert_false(_scares._breath.playing)
	_scares.advance(0.1)
	assert_eq(_spy.doing, Doing.LEAVING)
	assert_true(_scares._breath.playing, "the sound comes with the sight")
	assert_almost_eq(_scares.nerves.level, Nerves.STARTLED, 0.001)
	var angles := _walker.angles
	_the_body_is_outside()
	_scares.advance(WindowSpy.STAYS * 0.5)
	_the_body_is_outside()
	assert_eq(_spy.doing, Doing.LEAVING, "long enough to be a face")
	_scares.advance(WindowSpy.STAYS * 0.5 + WindowSpy.SLIPS_IN + STEP)
	assert_eq(_spy.doing, Doing.NOTHING)
	assert_null(_spy._body)
	assert_false(_spy._glow.visible)
	assert_false(_spy._night.visible, "the road is back in the window")
	assert_eq(_walker.angles, angles, "the sight stays the player's")


func test_someone_at_the_door_sends_them_off_until_later() -> void:
	_ride()
	_send()
	_scares.nerves.advance(STEP)
	Game.rules.state.next_knock = Game.rules.state.time_of_day + 1
	Game.submit(PassTime.new(2))
	var knocker := Game.rules.visitor_at_door()
	assert_ne(knocker, &"")
	_scares.nerves.advance(STEP)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING)
	assert_null(_spy._body)
	assert_true(Game.submit(IgnoreVisitor.new(knocker)))
	_quiet_outside()
	_scares.nerves.advance(STEP)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING, "whoever leaves is still in sight")
	_scares.nerves.advance(30.0)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.SPYING)


func test_nobody_comes_with_the_map_open() -> void:
	_ride()
	_walker.covered = true
	_spy.send(TURNED)
	_face(WindowSpy.OPENING)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING)


func test_a_covered_window_has_nobody() -> void:
	_ride()
	assert_true(Game.submit(CoverWindow.new(true)))
	_spy.send(TURNED)
	_face(WindowSpy.OPENING)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING)
	_face(Vector3(-1.225, 1.15, 0.175))
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.SPYING, "the other one is open")
	assert_false(_spy._left)
	assert_true(Game.submit(CoverWindow.new()))
	_scares.advance(STEP)
	assert_ne(_spy.doing, Doing.SPYING, "the cloth comes down on them")


func test_ignored_they_reach_in_for_the_lantern_and_put_it_out() -> void:
	watch_signals(_scares)
	_ignored_until_the_arm()
	assert_signal_emitted_with_parameters(_scares, "reached_in", [true])
	assert_true(Game.rules.lantern_burns())
	var way := _hand_to_lantern()
	for step: int in 20:
		_scares.advance(STEP)
	assert_lt(_hand_to_lantern(), way - 0.1, "the hand goes to it")
	for step: int in 400:
		if _spy.doing != Doing.SPYING:
			break
		_scares.advance(STEP)
	assert_false(Game.rules.lantern_burns())
	assert_true(_scares._breath.playing)
	assert_almost_eq(_scares.nerves.level, Nerves.STARTLED, 0.001)
	_scares.advance(WindowSpy.PULLED_IN + STEP)
	assert_false(_spy._body.gropes.is_finite(), "the arm is out before they go")
	_scares.advance(WindowSpy.STAYS + WindowSpy.SLIPS_IN)
	assert_eq(_spy.doing, Doing.NOTHING)


func test_the_look_drives_the_arm_out_too() -> void:
	_ignored_until_the_arm()
	# Deep in the cabin, away from the face: the hand alone is in sight.
	_spy._hand = _scares.to_local(_walker.eyes.global_position) + Vector3(0.6, -0.1, 0.6)
	_scares.lantern.global_position = _scares.to_global(_spy._hand + Vector3(0.0, 0.0, 0.8))
	_face(_spy._hand)
	_scares.advance(WindowSpy.SEEN_AFTER + 0.01)
	assert_eq(_spy.doing, Doing.LEAVING)
	assert_true(Game.rules.lantern_burns())


func test_the_cloth_drives_the_arm_out() -> void:
	_ignored_until_the_arm()
	assert_true(Game.submit(CoverWindow.new(true)))
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.LEAVING)
	assert_true(Game.rules.lantern_burns())
	assert_false(_scares._breath.playing, "the player did it")


# It may be in sight: it does not vanish with the stop, or with a knock.
func test_the_arm_is_pulled_out_when_the_road_ends_or_someone_knocks() -> void:
	_ignored_until_the_arm()
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_quiet_outside()
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.LEAVING)
	_scares.advance(WindowSpy.STAYS + WindowSpy.SLIPS_IN + STEP)
	assert_eq(_spy.doing, Doing.NOTHING)
	_ride()
	_ignored_until_the_arm()
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.OUTSIDE
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.LEAVING)


func test_in_the_dark_nobody_reaches_in() -> void:
	_ride()
	assert_true(Game.submit(PutOutLantern.new()))
	_send()
	for step: int in int((WindowSpy.REACHES_AFTER + 3.0) / STEP):
		_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.SPYING)
	assert_false(_spy._hand.is_finite())


# It would never be lit again: that is no scare's to take.
func test_the_last_drop_is_not_theirs() -> void:
	_ride()
	Game.rules.state.oil = 0
	Game.rules.state.last_drop = true
	assert_true(Game.rules.lantern_burns())
	_send()
	for step: int in int((WindowSpy.REACHES_AFTER + 3.0) / STEP):
		_scares.advance(STEP)
	assert_false(_spy._hand.is_finite())


func test_put_out_under_the_hand_the_light_sends_it_off() -> void:
	_ignored_until_the_arm()
	assert_true(Game.submit(PutOutLantern.new()))
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.LEAVING)
	assert_false(_scares._breath.playing)


func test_lit_again_the_lantern_does_not_bring_the_hand_at_once() -> void:
	_ride()
	_send()
	for step: int in int((WindowSpy.REACHES_AFTER - 1.0) / STEP):
		_scares.advance(STEP)
	assert_true(Game.submit(PutOutLantern.new()))
	_scares.advance(STEP)
	assert_true(Game.submit(LightLantern.new()))
	for step: int in int((WindowSpy.REACHES_AFTER - 1.0) / STEP):
		_scares.advance(STEP)
	assert_false(_spy._hand.is_finite())
	for step: int in int(2.0 / STEP):
		_scares.advance(STEP)
	assert_true(_spy._hand.is_finite())


func test_another_run_begins_with_no_arm_in() -> void:
	_ignored_until_the_arm()
	Game.start_run(SEED + 1)
	_scares.advance(STEP)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.NOTHING)
	assert_null(_spy._body)


func test_the_frame_does_not_sound_as_the_stowaway() -> void:
	watch_signals(_scares.sounds)
	_scares._on_reached_in(true, Vector3.ZERO)
	assert_signal_emitted_with_parameters(_scares.sounds, "played", [GameSounds.ROOF_LEAN])
	var player := _scares.sounds.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(one: AudioStreamPlayer3D) -> bool: return is_equal_approx(one.pitch_scale, Scares.ARM_PITCH))
	assert_eq(player.size(), 1)


func test_only_through_the_opening_are_they_seen() -> void:
	var inside := Vector3(0.0, 1.2, 0.3)
	assert_true(WindowSpy.through_the_opening(inside, FACE, false))
	assert_true(WindowSpy.through_the_opening(inside, WindowSpy._mirrored(FACE, true), true))
	assert_false(WindowSpy.through_the_opening(Vector3(1.0, 1.2, 3.5), FACE, false), "the wall is in the way")


func test_the_last_one_turned_away_is_who_spies_and_never_one_aboard_or_lost() -> void:
	var stranger := _scares._someone_outside()
	assert_eq(Game.rules.state.visitors[stranger].place, VisitorInstance.AWAY, "someone still out there")
	for id: StringName in [&"visitor.mother", TURNED]:
		Game.rules.state.facts.record(FactTypes.VISITOR_IGNORED, 0, {"visitor": id})
	assert_eq(_scares._someone_outside(), TURNED)
	Game.rules.state.visitors[TURNED].place = VisitorInstance.INSIDE
	assert_eq(_scares._someone_outside(), &"visitor.mother")
	for id: StringName in Game.rules.state.visitors:
		Game.rules.state.visitors[id].place = VisitorInstance.LOST
	assert_eq(_scares._someone_outside(), Scares.NONE)
	_spy.send(Scares.NONE)
	assert_eq(_spy.doing, Doing.NOTHING)


# The player does not know of whoever climbed onto the roof (docs/arquitetura.md,
# section 3): another face at the window would tell them.
func test_whoever_hides_on_the_roof_spies_as_if_they_did_not() -> void:
	for id: StringName in [&"visitor.mother", TURNED]:
		Game.rules.state.facts.record(FactTypes.VISITOR_IGNORED, 0, {"visitor": id})
	Game.rules.state.visitors[TURNED].place = VisitorInstance.ON_ROOF
	assert_eq(_scares._someone_outside(), TURNED)


# A human and an impostor must spy the same: nothing may ask who they are.
func test_the_nature_changes_nothing() -> void:
	var asked := {}
	for nature: StringName in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		for id: StringName in Game.rules.state.visitors:
			Game.rules.state.visitors[id].nature = nature
		asked[_scares._someone_outside()] = true
	assert_eq(asked.size(), 1)


func test_ignored_they_tap_and_the_caption_says_so_once() -> void:
	var told: Array[bool] = []
	_scares.tapped.connect(func(left: bool) -> void: told.append(left))
	var heard: Array[StringName] = []
	_scares.sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	_ride()
	_send()
	for step: int in int((WindowSpy.TAPS_AFTER + WindowSpy.TAPS_EVERY + 0.5) / STEP):
		_scares.advance(STEP)
	assert_eq(heard.count(GameSounds.SIEGE_HAND), 2)
	assert_eq(told, [true] as Array[bool])
	# Sent off by the cloth, they come at the other window: that is news.
	assert_true(Game.submit(CoverWindow.new(true)))
	_scares.advance(STEP)
	_face(Vector3(-1.225, 1.15, 0.175))
	for step: int in int((WindowSpy.TAPS_AFTER + 0.5) / STEP):
		_scares.advance(STEP)
	assert_eq(told, [true, false] as Array[bool])


func test_after_a_fright_the_next_waits() -> void:
	_ride()
	_ride_to(0.5)
	_scares.advance(0.0)
	_scares.frighten()
	_scares.planned = Scares.WINDOW
	_scares._when = 0.1
	_face(WindowSpy.OPENING)
	_scares.advance(Scares.REST - 1.0)
	assert_eq(_spy.doing, Doing.NOTHING)
	assert_false(_scares.omen.busy())
	_scares.advance(1.1)
	_scares.advance(Omen.WARNS)
	assert_eq(_spy.doing, Doing.SPYING)


func test_the_lens_has_a_face_once_a_run() -> void:
	_at_the_lens()
	_scares._road = _scares._lens_road - 1
	_scares.advance(STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING, "not on the first ones")
	_scares._road = _scares._lens_road
	_scares.rest = 1.0
	_scares.advance(STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING, "nor right after a fright")
	_scares.rest = 0.0
	_scares.advance(LensFace.CLEAR_FOR * 0.9)
	assert_eq(_scares.lens.doing, LensFace.Doing.CLEAR)
	assert_false(_scares._breath.playing, "nothing warns")
	_scares.advance(LensFace.CLEAR_FOR * 0.2)
	assert_eq(_scares.lens.doing, LensFace.Doing.FACE)
	assert_true(_scares._breath.playing)
	_scares.advance(LensFace.STAYS + LensFace.SLIPS_IN)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING)
	assert_null(_scares.lens._pane)
	_scares.rest = 0.0
	_scares.advance(STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING, "never again")


func test_the_lens_brought_down_before_the_face_keeps_it_for_later() -> void:
	_at_the_lens()
	_scares._road = _scares._lens_road
	_scares.advance(LensFace.CLEAR_FOR * 0.5)
	assert_eq(_scares.lens.doing, LensFace.Doing.CLEAR)
	_scares.view.lower_periscope()
	_scares.advance(STEP)
	assert_false(_scares._lens_spent, "the player saw nobody")


# Unlit, the eyepiece is all black (game/stop/stop.gd).
func test_a_dark_lens_has_nobody() -> void:
	assert_true(Game.submit(PutOutLantern.new()))
	# After it: the view, which stands at no stop here, brings it down on a new state.
	_at_the_lens()
	_scares._road = _scares._lens_road
	assert_false(Game.rules.search_sees(StopView.PERISCOPE))
	assert_true(_scares.view.periscope_up)
	assert_true(_scares._allowed())
	assert_eq(_scares.rest, 0.0)
	_scares.advance(LensFace.CLEAR_FOR + STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING)
	assert_false(_scares._breath.playing)


func test_the_night_behind_them_covers_the_marked_red() -> void:
	assert_true(_spy._night.has_node(^"AccentCover"))


func test_the_lens_coming_down_ends_it() -> void:
	_at_the_lens()
	_scares._road = _scares._lens_road
	_scares.advance(LensFace.CLEAR_FOR + STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.FACE)
	_scares.view.lower_periscope()
	_scares.advance(STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING)
	assert_null(_scares.lens._pane)


func test_the_fright_stays_in_the_body_for_some_seconds_and_passes() -> void:
	var nerves := _scares.nerves
	nerves.advance(STEP)
	assert_lt(nerves.level, 0.5)
	_scares.frighten()
	for second: int in 5:
		nerves.advance(1.0)
		assert_almost_eq(nerves.level, Nerves.STARTLED, 0.01)
	nerves.advance(Nerves.STARTLED_FOR)
	nerves.advance(3.0)
	assert_lt(nerves.level, Nerves.STARTLED - 0.1, "it passes")


# Matheus, 24/12: a face held still was a paper figure. The snaps begin with the look,
# not when the quiet one's wait is over.
func test_whoever_is_seen_thrashes_at_once() -> void:
	_ride()
	_send()
	_face(_spy.face_at())
	_scares.advance(WindowSpy.SEEN_AFTER + 0.01)
	_scares.advance(WindowSpy.FROZEN + STEP)
	var rolls := {}
	for step: int in 10:
		_scares.advance(STEP)
		rolls[_spy._body._roll] = true
	# The longest wait between two snaps still leaves two in this time.
	assert_gt(rolls.size(), 1, "the head goes from one wrong angle to another")


func test_another_run_starts_with_nothing_of_the_last() -> void:
	_ride()
	_send()
	_scares.rest = 9.0
	_scares._lens_spent = true
	Game.start_run(SEED + 1)
	_scares.advance(0.0)
	assert_eq(_spy.doing, Doing.NOTHING)
	assert_eq(_scares.rest, 0.0)
	assert_false(_scares._lens_spent)


func test_the_gasp_begins_with_the_sight_and_does_not_clip() -> void:
	assert_gt(_peak(Scares.GASP, 0.15), _peak(Scares.GASP, INF) * 0.3)
	assert_lt(_peak(Scares.GASP, INF), 1.0)


func test_the_game_reads_the_taps_out() -> void:
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	main.get_node("Posts").set(&"drives_mouse", false)
	add_child_autofree(main)
	var caption := main.get_node("Interface/JourneyCaption") as JourneyCaption
	(main.get_node("WorldView/World/Carriage/Scares") as Scares).tapped.emit(true)
	assert_true(caption.visible)
	assert_eq(caption.text, JourneyCaption.TAPS_LEFT_KEY)
	caption.visible = false
	(main.get_node("WorldView/World/Carriage/Scares") as Scares).called.emit()
	assert_eq(caption.text, JourneyCaption.CALL_KEY)
	caption.visible = false
	(main.get_node("WorldView/World/Carriage/Scares") as Scares).reached_in.emit(false)
	assert_eq(caption.text, JourneyCaption.ARM_RIGHT_KEY)


# Nobody knocks and no lightning falls while the time runs.
func _quiet_outside() -> void:
	Game.rules.state.next_knock = -1
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING


func _ride() -> void:
	for road_id: StringName in Game.rules.known_roads(REGION):
		if Game.submit(TravelRoad.new(road_id)):
			break
	assert_true(Game.rules.on_road())
	_quiet_outside()


func _ride_to(share: float) -> void:
	var state := Game.rules.state
	Game.submit(PassTime.new(maxi(state.road_left - roundi(state.road_steps * (1.0 - share)), 0)))


# The player looks at the right window: whoever comes takes the left one.
func _send() -> void:
	_scares.advance(0.0)
	_scares.planned = Scares.NONE
	_face(WindowSpy.OPENING)
	_spy.send(TURNED)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.SPYING)


func _at_the_lens() -> void:
	_scares.view.periscope_up = true


# The player looks at the other window, with the lantern behind them: carried, it would
# bring the hand into their sight.
func _ignored_until_the_arm() -> void:
	if not Game.rules.on_road():
		_ride()
	_scares.lantern.global_position = _scares.to_global(Vector3(-0.7, 1.4, 0.3))
	_send()
	for step: int in int((WindowSpy.REACHES_AFTER + 1.0) / STEP):
		_scares.advance(STEP)
		if _spy._hand.is_finite():
			break
	assert_true(_spy._hand.is_finite(), "an arm is in")


func _hand_to_lantern() -> float:
	return _spy._hand.distance_to(_spy.to_local(_scares.lantern.global_position))


# Matheus's picture of 24/12: bent as one piece, the legs came in through the wall.
func _the_body_is_outside() -> void:
	var bones := _spy._body._skeleton
	for name_: String in ["hips", "foot.L", "foot.R", "chest"]:
		var at := _spy.to_local(bones.global_transform * bones.get_bone_global_pose(bones.find_bone(name_)).origin)
		assert_gt(absf(at.x), WindowSpy.PANE, "%s is outside" % name_)
	for side: int in 2:
		var hand := _spy._pane.to_local(_spy._body.hand_at(side))
		assert_between(hand.z, 0.0, 0.1, "a hand at the outer edge of the wood")
		# There is no glass (Matheus, 24/12): the sill or a post, or just lifted off it.
		var off := minf(absf(hand.y + SpyFigure.WOOD.y), absf(absf(hand.x) - SpyFigure.WOOD.x))
		assert_lt(off, SpyFigure.PALM + 0.01 + 0.12 * _spy._body._lifted[side], "which holds the frame")


# From the file: the import packs the samples.
func _peak(stream: AudioStreamWAV, seconds: float) -> float:
	var data := FileAccess.get_file_as_bytes(stream.resource_path).slice(44)
	var most := 0.0
	for at: int in range(0, mini(data.size(), int(minf(seconds, 60.0) * stream.mix_rate) * 2) - 1, 2):
		most = maxf(most, absf(data.decode_s16(at) / 32768.0))
	return most


func _face(spot: Vector3) -> void:
	var eyes := _walker.eyes
	var way := _scares.to_global(spot) - eyes.global_position
	_walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	_walker.place_eyes(0.0)
