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
	assert_eq(_spy.doing, Doing.SPYING)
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
		assert_eq(_scares.planned, Scares.kind_on(SEED, time + 1, Scares.NONE))
		assert_between(_scares._when, Scares.WHEN.x, Scares.WHEN.y)
		Game.submit(PassTime.new(Game.rules.state.road_left))
		_quiet_outside()
		_scares.advance(STEP)
		assert_eq(_scares.planned, Scares.NONE)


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
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.OUTSIDE
	_scares.nerves.advance(STEP)
	_scares.advance(STEP)
	assert_eq(_spy.doing, Doing.WAITING)
	assert_null(_spy._body)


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
	_scares.advance(1.1)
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
