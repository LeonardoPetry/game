# The player's nerves (card #187): what frightens them, in which order it shows,
# and what it may never tell. The rules it reads are in tests/core/test_pursuit_rules.gd.
# The tests cannot hear: they read the level and the players.
# Driven through the Game autoload, whose catalog and run are put back.
# Left out on purpose: how it sounds and feels, approved by both on 22/12 in the
# trial stretch (card #153).
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261225
const FRAME := 1.0 / 30.0
const KNOCKER := &"visitor.knocker"
const START := 920

var _nerves: Nerves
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
	Nerves.trembles = true
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = 92.0
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_nerves = Nerves.new()
	_nerves.set_process(false)
	add_child_autofree(_nerves)
	# Most of these are about the fear of whoever looks at him.
	Game.rules.state.pursuit.watched = true


func after_each() -> void:
	Nerves.trembles = true


func test_with_nobody_behind_the_road_is_calm_even_in_the_dark() -> void:
	Game.submit(PutOutLantern.new())
	assert_false(Game.rules.lantern_burns())
	assert_eq(_nerves.fear(), 0.0)


func test_fear_grows_as_he_nears() -> void:
	Game.rules.state.pursuit.come(START)
	var far := _nerves.fear()
	Game.rules.state.pursuit.come(START / 4)
	assert_almost_eq(far, Nerves.HEARD.x, 0.0001)
	assert_gt(_nerves.fear(), far + 0.4)


# Asked by Matheus on 25/12: all the way through the pursuit it tired.
func test_far_behind_he_frightens_only_who_looks_out() -> void:
	Game.rules.state.pursuit.come(START * 3 / 4)
	var seen := _nerves.fear()
	assert_gt(seen, Nerves.HEARD.x)
	Game.rules.state.pursuit.watched = false
	assert_eq(_nerves.fear(), 0.0)
	Game.submit(PutOutLantern.new())
	assert_eq(_nerves.fear(), 0.0, "the dark alone brings it back")
	Game.submit(LightLantern.new())
	Game.rules.state.post = RunState.POST_WINDOW
	assert_eq(_nerves.fear(), seen, "the window is a look out as the door is")


func test_the_fear_lasts_some_seconds_after_the_look() -> void:
	Game.rules.state.pursuit.come(START * 3 / 4)
	_run(10.0)
	var seen := _nerves.level
	assert_gt(seen, Nerves.BREATH_FROM)
	Game.rules.state.pursuit.watched = false
	_run(Nerves.LINGER - 0.5)
	assert_almost_eq(_nerves.level, seen, 0.0001)
	_run(6.0)
	assert_lt(_nerves.level, Nerves.BREATH_FROM)
	assert_false(_low().playing or _high().playing)


func test_near_he_frightens_who_does_not_look_too_but_lower() -> void:
	Game.rules.state.pursuit.come(START / 10)
	_run(20.0)
	var seen := _loudest_breath()
	Game.rules.state.pursuit.watched = false
	_run(20.0)
	assert_true(_low().playing)
	assert_between(seen - _loudest_breath(), 4.0, 12.0)
	assert_eq(_nerves.tremble(_nerves.level), Vector3.ZERO)


# What was seen in one run is not remembered in the next.
func test_a_look_does_not_last_into_another_run() -> void:
	Game.rules.state.pursuit.come(START * 3 / 4)
	_run(1.0)
	Game.start_run(SEED + 1)
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	Game.rules.state.pursuit.come(START * 3 / 4)
	_run(1.0)
	assert_eq(_nerves.level, 0.0)


func test_the_dark_makes_him_worse() -> void:
	Game.rules.state.pursuit.come(START / 2)
	assert_true(Game.rules.lantern_burns())
	var lit := _nerves.fear()
	Game.submit(PutOutLantern.new())
	Game.rules.state.pursuit.watched = true
	assert_almost_eq(_nerves.fear() - lit, Nerves.DARK, 0.0001)


# He is as near as he was: seen stopped he frightens a little less, and not as if
# he had gone (his applause, which stops, would say that).
func test_seen_bowing_he_frightens_a_little_less_and_not_as_if_he_were_gone() -> void:
	Game.rules.state.pursuit.come(START / 4)
	var walking := _nerves.fear()
	Game.rules.state.pursuit.bow(140)
	assert_almost_eq(_nerves.fear() - walking, Nerves.HELD, 0.0001)


func test_waiting_for_whom_he_takes_is_the_worst() -> void:
	Game.rules.state.pursuit.reach(80, START)
	assert_true(Game.rules.ringmaster_waits())
	assert_eq(_nerves.fear(), 1.0)


func test_the_siege_frightens_though_he_waits_it_out() -> void:
	Game.rules.state.pursuit.come(START / 4)
	Game.rules.state.map_node = ContentFixture.NEAR
	Game.rules.state.facts.record(FactTypes.SIEGE_BEGAN, 1, {"stop": Game.rules.current_stop()})
	assert_true(Game.rules.siege_active())
	assert_almost_eq(_nerves.fear(), Nerves.SIEGE, 0.0001)


# A heart that quickened for an impostor would tell on them.
func test_a_knock_frightens_no_more_for_an_impostor_than_for_a_human() -> void:
	Knocks.everyone(Game.rules)
	assert_eq(Game.rules.visitor_at_door(), KNOCKER)
	assert_eq(_nerves.fear(), 0.0)
	Game.rules.state.pursuit.come(START / 2)
	var fears: Array[float] = []
	for nature: StringName in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		Game.rules.state.visitors[KNOCKER].nature = nature
		fears.append(_nerves.fear())
	assert_eq(fears[0], fears[1])


func test_first_the_breath_then_the_heart_then_the_tremble() -> void:
	assert_lt(Nerves.BREATH_FROM, Nerves.HEART_FROM)
	assert_lt(Nerves.HEART_FROM, Nerves.TREMBLE_FROM)
	assert_eq(_nerves.tremble(Nerves.TREMBLE_FROM), Vector3.ZERO)


func test_the_tremble_stays_small() -> void:
	var widest := 0.0
	for i: int in 600:
		_nerves.follow(1.0, false, 1.0 / 60.0)
		widest = maxf(widest, _nerves.tremble(1.0).length())
	assert_between(rad_to_deg(widest), 0.3, 1.6)


func test_it_calms_slower_than_it_frightens() -> void:
	_nerves.follow(1.0, false, 1.0)
	var up := _nerves.level
	_nerves.follow(0.0, false, 1.0)
	assert_gt(up, 0.0)
	assert_between(up - _nerves.level, 0.001, up / 2.0)


# Whether the visitor breathes is a clue, and the player listens for it.
func test_the_breath_is_held_in_with_someone_at_the_door() -> void:
	Game.rules.state.pursuit.come(START / 2)
	_run(30.0)
	var alone := _low().volume_db
	Knocks.everyone(Game.rules)
	Game.rules.state.pursuit.come(START / 2)
	_run(3.0)
	assert_almost_eq(_low().volume_db - alone, Nerves.AT_DOOR_DB, 0.1)


func test_the_refuge_calms_until_nothing_is_heard() -> void:
	Game.rules.state.pursuit.come(1)
	_run(6.0)
	assert_gt(_nerves.level, Nerves.TREMBLE_FROM)
	assert_true(_high().playing)
	Game.submit(ReturnToRefuge.new())
	_run(1.0 / Nerves.FALL + 1.0)
	assert_eq(_nerves.level, 0.0)
	assert_false(_low().playing or _high().playing)


func test_another_run_begins_calm_at_once() -> void:
	Game.rules.state.pursuit.come(1)
	_run(6.0)
	Game.start_run(SEED + 1)
	_nerves.advance(FRAME)
	assert_eq(_nerves.level, 0.0)
	assert_false(_low().playing or _high().playing)


func test_the_breaths_repeat_and_the_heart_beats_once_on_the_cabins_bus() -> void:
	assert_eq(Nerves.BREATH_LOW.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(Nerves.BREATH_HIGH.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(Nerves.HEART.loop_mode, AudioStreamWAV.LOOP_DISABLED)
	for player: AudioStreamPlayer in [_low(), _high(), _nerves.get_node("Heart")]:
		assert_eq(player.bus, &"Interior")


# In the game: over where the walker has just put the eyes, never adding up, and
# before the cabin puts the lantern in hand on them.
func test_the_sight_trembles_in_the_cabin_and_comes_back_when_turned_off() -> void:
	var main := _main()
	var walker := main.get_node("WorldView/World/Carriage/Walker") as CabinWalker
	var nerves := main.get_node("WorldView/World/Carriage/Nerves") as Nerves
	Game.rules.state.pursuit.come(1)
	# It meets the run in its first frame, and begins it calm.
	nerves.advance(0.0)
	nerves.level = 1.0
	# Sample between heartbeats so the kick alone cannot pass for a tremble.
	nerves.advance(FRAME)
	nerves.advance(0.25)
	# Keep the scene's processing order but hold the wave at the same phase.
	var speed := Engine.time_scale
	Engine.time_scale = 0.0
	await wait_process_frames(5)
	var turn := (walker.head().basis.inverse() * walker.eyes.global_basis).get_rotation_quaternion()
	# The scalar part can round to 1 for a small turn. Its vector still measures it.
	var off := 2.0 * atan2(Vector3(turn.x, turn.y, turn.z).length(), absf(turn.w))
	assert_between(rad_to_deg(off), 0.01, 1.6)
	Nerves.trembles = false
	await wait_process_frames(2)
	Engine.time_scale = speed
	assert_true(walker.eyes.global_basis.is_equal_approx(walker.head().basis))
	assert_gt(nerves.level, 0.9, "only the tremble goes, not the fear")


func test_the_hook_and_the_periscope_do_not_tremble() -> void:
	var main := _main()
	var nerves := main.get_node("WorldView/World/Carriage/Nerves") as Nerves
	var lens := Camera3D.new()
	nerves.eyes.get_parent().add_child(lens)
	Game.rules.state.pursuit.come(1)
	await wait_process_frames(2)
	nerves.level = 1.0
	lens.make_current()
	await wait_process_frames(3)
	assert_gt(nerves.level, 0.9)
	assert_true(lens.global_basis.is_equal_approx((lens.get_parent() as Node3D).global_basis))
	var walker := main.get_node("WorldView/World/Carriage/Walker") as CabinWalker
	assert_true(walker.eyes.global_basis.is_equal_approx(walker.head().basis))


# Whoever comes to the siege already frightened has faces to pick from too.
func test_the_sight_stands_still_in_the_siege_however_frightened() -> void:
	var main := _main()
	var walker := main.get_node("WorldView/World/Carriage/Walker") as CabinWalker
	var nerves := main.get_node("WorldView/World/Carriage/Nerves") as Nerves
	await wait_process_frames(2)
	Game.rules.state.map_node = ContentFixture.NEAR
	Game.rules.state.facts.record(FactTypes.SIEGE_BEGAN, 1, {"stop": Game.rules.current_stop()})
	nerves.level = 1.0
	await wait_process_frames(3)
	assert_gt(nerves.level, 0.9)
	assert_true(walker.eyes.global_basis.is_equal_approx(walker.head().basis))


# Gone for the core, they are still at the door for the player.
func test_the_breath_stays_held_in_while_the_visitor_leaves() -> void:
	Game.rules.state.pursuit.come(START / 2)
	Knocks.everyone(Game.rules)
	Game.rules.state.pursuit.come(START / 2)
	_run(30.0)
	var held := _low().volume_db
	assert_true(Game.submit(IgnoreVisitor.new(KNOCKER)))
	assert_eq(Game.rules.visitor_at_door(), &"")
	Game.rules.state.pursuit.come(START / 2)
	Game.rules.state.pursuit.watched = true
	_run(0.5)
	assert_almost_eq(_low().volume_db, held, 0.1)
	_run(20.0)
	assert_almost_eq(_low().volume_db - held, -Nerves.AT_DOOR_DB, 0.1)


# The heart comes after the breath, and races with the fear.
func test_the_heart_beats_once_afraid_and_faster_the_worse_it_is() -> void:
	assert_eq(_beats(Nerves.HEART_FROM - 0.05), 0)
	var some := _beats(0.5)
	var worst := _beats(1.0)
	assert_between(some, 12, 16)
	assert_between(worst, 23, 25)


func test_the_strained_rope_frightens() -> void:
	var main := _main()
	var nerves := main.get_node("WorldView/World/Carriage/Nerves") as Nerves
	var calm := nerves.fear()
	var hook := nerves.view.hook()
	hook.phase = HookView.Phase.HELD
	assert_almost_eq(nerves.fear(), calm, 0.0001, "a slack rope frightens")
	hook._winch.strain = 0.5
	assert_almost_eq(nerves.fear() - calm, Nerves.ROPE * 0.5, 0.0001)
	hook.phase = HookView.Phase.AIM
	assert_almost_eq(nerves.fear(), calm, 0.0001, "the rope is in, and still frightens")


func _main() -> Node:
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	# Time is the tests' to pass.
	(main.get_node("Clock") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	return main


func _run(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_nerves.advance(FRAME)


# In ten seconds with the fear held there, by the kick each beat gives.
func _beats(at: float) -> int:
	_nerves.quiet()
	_nerves.level = at
	var beats := 0
	var last := 0.0
	for frame: int in ceili(10.0 / FRAME):
		_nerves.follow(at, false, FRAME)
		var kick: float = _nerves.get(&"_kick")
		if kick > last:
			beats += 1
		last = kick
	return beats


func _loudest_breath() -> float:
	return maxf(_low().volume_db, _high().volume_db)


func _low() -> AudioStreamPlayer:
	return _nerves.get_node("BreathLow")


func _high() -> AudioStreamPlayer:
	return _nerves.get_node("BreathHigh")
