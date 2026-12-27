# What the cabin sounds like when something happens (card #138): what the
# core tells and what moves in the carriage bring their sounds, from where they are.
# The tests cannot hear: they read the names GameSounds says it played.
# Driven through the Game autoload, whose catalog and run are put back.
# Left out on purpose: how loud and how good it sounds, chosen by ear.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Portrait := preload("res://game/door/portrait.gd")
const SEED := 20261222
const FRAME := 1.0 / 30.0
const A := &"visitor.a"
const GAP := &"investigation.door_gap"

var _carriage: Node3D
var _sounds: GameSounds
var _heard: Array[StringName] = []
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
	var defs := ContentFixture.region()
	var visitor := ContentFixture.visitor(A, 0.0)
	visitor.knock = load("res://assets/audio/door/knock_mother.wav")
	defs.append_array([visitor, ContentFixture.investigation(GAP)])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	_open_carriage()


func test_every_sound_has_takes_and_a_bus_that_exists() -> void:
	for sound: StringName in GameSounds.SOUNDS:
		var entry: Dictionary = GameSounds.SOUNDS[sound]
		assert_ne(AudioServer.get_bus_index(entry["bus"]), -1, "%s: no bus %s" % [sound, entry["bus"]])
		var takes: Array = entry["takes"]
		assert_gt(takes.size(), 0, "%s has no take" % sound)
		for take: AudioStreamWAV in takes:
			assert_eq(take.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s would never end" % sound)


func test_what_a_scene_holds_repeats_on_a_bus_that_exists() -> void:
	for sound: StringName in GameSounds.LOOPS:
		var entry: Dictionary = GameSounds.LOOPS[sound]
		assert_ne(AudioServer.get_bus_index(entry["bus"]), -1, "%s: no bus" % sound)
		assert_eq((entry["stream"] as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD, sound)


# Card #182: for the theatre, whose scene says how much and how fast.
func test_a_held_loop_follows_its_share_and_goes_silent_with_a_new_run() -> void:
	var few := _sounds.hold(GameSounds.APPLAUSE_FEW, 0.5)
	assert_true(few.playing)
	var half := few.volume_db
	assert_eq(_sounds.hold(GameSounds.APPLAUSE_FEW, 1.0, 1.1), few, "a second player for the same loop")
	assert_almost_eq(few.volume_db, float(GameSounds.LOOPS[GameSounds.APPLAUSE_FEW]["db"]), 0.01)
	assert_gt(few.volume_db, half)
	assert_almost_eq(few.pitch_scale, 1.1, 0.001)
	_sounds.hold(GameSounds.APPLAUSE_FEW, 0.0)
	assert_false(few.playing)
	_sounds.hold(GameSounds.APPLAUSE_FEW, 1.0)
	Game.start_run(SEED)
	assert_false(few.playing, "the last run's house claps on")


# Card #182. What is paid is heard; that it is owed is not, before the floor opens.
func test_the_carriage_eats_where_its_mouth_is() -> void:
	_tell(FactTypes.HUNGER_DUE, {"expedition": "1", "keepsake": "x", "owner": "", "place": "door"})
	assert_eq(_heard, [] as Array[StringName], "the hunger sounds with nothing to see")
	_tell(FactTypes.CARRIAGE_ATE, {"expedition": "1", "item": "x", "visitor": "", "origin": "", "owner": ""})
	assert_eq(_heard, [GameSounds.EATS] as Array[StringName])
	assert_eq((_last_player() as Node3D).position, HungryMouth.AT)


func test_a_graft_is_heard_growing_where_it_is_and_none_is_silent() -> void:
	for told: Array in [[ChooseGraft.LAMP, CabinGrafts.EYE_AT], [ChooseGraft.GLOVE, CabinGrafts.ARM_AT]]:
		_heard.clear()
		_tell(FactTypes.GRAFT_CHOSEN, {"token": String(told[0])})
		assert_eq(_heard, [GameSounds.GRAFT_GROWS] as Array[StringName])
		assert_eq((_last_player() as Node3D).position, told[1])
	_heard.clear()
	_tell(FactTypes.GRAFT_CHOSEN, {"token": String(ChooseGraft.NONE)})
	assert_eq(_heard, [] as Array[StringName])


func test_the_loops_repeat() -> void:
	for stream: AudioStreamWAV in [GameSounds.WHEELS, GameSounds.CROWD, preload("res://assets/audio/refuge/fire.wav")]:
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, stream.resource_path)


func test_the_knock_is_the_visitors_own_and_comes_from_the_door() -> void:
	_step(FRAME)
	assert_eq(_heard, [GameSounds.KNOCK] as Array[StringName])
	var player := _last_player() as AudioStreamPlayer3D
	assert_not_null(player, "the knock has no place")
	assert_eq(player.stream, Game.content.visitor(A).knock)
	assert_almost_eq(player.global_position, (_carriage.get_node("%DoorPick") as Node3D).global_position, Vector3.ONE * 0.01)


# Card #211: from the side of the window, and near enough to be heard.
func test_the_paper_the_wind_drags_in_is_heard_from_its_side() -> void:
	(_carriage.get_node("StopView") as StopView).find_blew_in.emit(_carriage.to_global(Vector3(6.0, 0.2, -5.0)))
	assert_eq(_heard.back(), GameSounds.PAPER)
	var at := (_last_player() as AudioStreamPlayer3D).position
	assert_almost_eq(at.length(), GameSounds.STOP_REACH, 0.01)
	assert_gt(at.x, 1.0)


func test_a_knocker_at_the_limit_knocks_louder() -> void:
	_step(FRAME)
	var calm := (_last_player() as AudioStreamPlayer3D).volume_db
	_carriage.emit_signal(&"knocked", A, 2.2)
	assert_gt((_last_player() as AudioStreamPlayer3D).volume_db, calm + 3.0)


# REGRESSÃO — card #138: near the door both knocks rose to the engine's ceiling
# and sounded alike, so the mood was lost where the player stands.
func test_a_placed_sound_never_passes_its_own_volume() -> void:
	_step(FRAME)
	var calm := _last_player() as AudioStreamPlayer3D
	assert_almost_eq(calm.max_db, calm.volume_db, 0.01)
	_carriage.emit_signal(&"knocked", A, 1.3)
	var harder := _last_player() as AudioStreamPlayer3D
	assert_gt(harder.max_db, calm.max_db + 2.0)


# Card #198: the gravedigger's shovel against the foot of the door, once nothing
# more is left of her patience, and only then.
func test_at_the_limit_a_visitor_may_knock_another_way_and_lower() -> void:
	var last: AudioStream = load("res://assets/audio/door/knock_boy.wav")
	Game.content.visitor(A).last_knock = last
	_step(FRAME)
	var calm := _last_player() as AudioStreamPlayer3D
	assert_eq(calm.stream, Game.content.visitor(A).knock, "still calm")
	Game.rules.state.visitors[A].patience_spent = Game.content.visitor(A).patience
	assert_eq(Game.rules.visitor_mood(A), RunRules.MOOD_AT_LIMIT)
	_carriage.emit_signal(&"knocked", A, 2.2)
	var hit := _last_player() as AudioStreamPlayer3D
	assert_eq(hit.stream, last)
	assert_lt(hit.position.y, 0.2, "not at the foot of the door")
	assert_eq(Vector2(hit.position.x, hit.position.z), Vector2(calm.position.x, calm.position.z))
	Game.content.visitor(A).last_knock = null
	_carriage.emit_signal(&"knocked", A, 2.2)
	assert_eq((_last_player() as AudioStreamPlayer3D).stream, Game.content.visitor(A).knock, "without one, the same knock")


func test_a_visitor_without_a_knock_is_silent() -> void:
	Game.content.visitor(A).knock = null
	_step(FRAME)
	assert_eq(_heard, [] as Array[StringName])


func test_a_shove_against_the_held_door_is_heard() -> void:
	_carriage.call(&"push_against_door", true)
	_step(FRAME)
	assert_has(_heard, GameSounds.DOOR_SHOVE)
	assert_does_not_have(_heard, GameSounds.KNOCK)


# On the road: at the refuge the door stands open with nobody at it (card #97).
func test_the_door_creaks_open_and_shuts() -> void:
	Game.rules.state.region = ContentFixture.REGION
	Game.state_changed.emit()
	_step(FRAME)
	assert_does_not_have(_heard, GameSounds.DOOR_OPEN, "the door as the scene found it made a sound")
	assert_true(Game.submit(Investigate.new(A, GAP)))
	_step(FRAME)
	assert_eq(_heard.count(GameSounds.DOOR_OPEN), 1)
	_step(1.0)
	assert_eq(_heard.count(GameSounds.DOOR_OPEN), 1, "it creaks again while it stands open")
	Game.submit(HoldDoor.new(A))
	_step(Portrait.departure_seconds(Game.rules, A) + 0.2)
	assert_eq(_heard.count(GameSounds.DOOR_CLOSE), 1)


# REGRESSÃO — review of #215: whoever goes in has the door shut again in a
# quarter of a second, and it went on creaking open for three more.
func test_the_door_stops_creaking_open_once_it_is_shut() -> void:
	# On the road: at the refuge it stays open on the camp.
	Game.rules.state.region = ContentFixture.REGION
	_step(FRAME)
	assert_true(Game.submit(OpenDoor.new(A)))
	_step(FRAME)
	assert_has(_heard, GameSounds.DOOR_OPEN)
	(_carriage.get_node("WayInDark") as WayInDark)._process(WayInDark.CLOSES)
	_step(FRAME)
	assert_has(_heard, GameSounds.DOOR_CLOSE)
	await wait_seconds(GameSounds.CREAK_STOPS + 0.1)
	var creak: AudioStream = GameSounds.SOUNDS[GameSounds.DOOR_OPEN]["takes"][0]
	for player: Node in _sounds.get_children():
		assert_ne(player.get(&"stream"), creak, "still creaking open")


func test_a_forced_door_breaks_instead_of_creaking() -> void:
	_step(FRAME)
	_tell(FactTypes.DOOR_FORCED, {"visitor": A})
	_carriage.set(&"_door_open", true)
	_step(FRAME)
	assert_has(_heard, GameSounds.DOOR_FORCED)
	assert_does_not_have(_heard, GameSounds.DOOR_OPEN)


func test_each_noise_of_the_stowaway_has_its_sound() -> void:
	for noise: StringName in RunState.NOISES:
		_heard.clear()
		_tell(FactTypes.STOWAWAY_HEARD, {"visitor": A, "noise": noise})
		assert_eq(_heard, [GameSounds.NOISES[noise]] as Array[StringName])


# Noticing the silence is the clue (cards #96 and #99): a sound here would give
# away what no screen may show.
func test_what_the_player_is_not_told_makes_no_sound() -> void:
	for type: StringName in [FactTypes.VISITOR_FLED, FactTypes.STOWAWAY_CLIMBED, FactTypes.VISITOR_COPIED, FactTypes.IMPOSTOR_UNAWARE, FactTypes.OIL_TAKEN]:
		_tell(type, {"visitor": A})
	assert_eq(_heard, [] as Array[StringName])


func test_the_thunder_comes_after_the_flash() -> void:
	_tell(FactTypes.LIGHTNING_STRUCK, {"post": "", "stop": "", "visitor": ""})
	assert_eq(_heard, [] as Array[StringName], "the thunder came with the flash")
	_sounds.advance(GameSounds.THUNDER_LATEST + 0.1)
	assert_eq(_heard.size(), 1)
	assert_true(_heard[0] in [GameSounds.THUNDER_NEAR, GameSounds.THUNDER_FAR], str(_heard))


func test_the_rope_creaks_while_it_is_out_and_no_longer() -> void:
	var hook := (_carriage.get_node("StopView") as StopView).hook()
	hook.phase = HookView.Phase.HELD
	hook.changed.emit()
	hook.changed.emit()
	assert_eq(_heard, [GameSounds.ROPE] as Array[StringName])
	var rope := _last_player()
	hook.phase = HookView.Phase.BACK
	hook.changed.emit()
	assert_true(rope.is_queued_for_deletion(), "the rope creaks on with nothing on it")


# REGRESSÃO — card #138: the recording lasts 4 s and the winding can last longer.
func test_the_rope_creaks_on_while_it_is_still_out() -> void:
	var hook := (_carriage.get_node("StopView") as StopView).hook()
	hook.phase = HookView.Phase.HELD
	hook.changed.emit()
	var rope := _last_player() as AudioStreamPlayer3D
	rope.stop()
	rope.finished.emit()
	assert_false(rope.is_queued_for_deletion(), "the rope went silent in the middle of the winding")
	assert_true(rope.playing)


# REGRESSÃO — card #138: the run starts at the refuge with the door open, and
# the carriage opens it after the sounds met the run.
func test_the_door_a_run_starts_with_open_makes_no_sound() -> void:
	Game.start_run(SEED)
	assert_eq(Game.rules.visitor_at_door(), &"", "the run starts with nobody at the door")
	_step(1.0)
	assert_does_not_have(_heard, GameSounds.DOOR_OPEN)
	_open_carriage()
	_step(1.0)
	assert_does_not_have(_heard, GameSounds.DOOR_OPEN, "in a carriage just loaded")


# The first catalog's rumors are all told as the run begins (game/main.gd).
func test_the_rumors_told_as_the_run_begins_are_not_written_aloud() -> void:
	Game.start_run(SEED)
	_tell(FactTypes.RUMOR_HEARD, {"rumor": "rumor.a"})
	assert_does_not_have(_heard, GameSounds.PENCIL)
	await wait_process_frames(2)
	_tell(FactTypes.RUMOR_HEARD, {"rumor": "rumor.a"})
	assert_has(_heard, GameSounds.PENCIL)


func test_steps_come_with_the_way_walked() -> void:
	_sounds.halted()
	_sounds.walked(0.05, false)
	assert_eq(_heard, [] as Array[StringName])
	_sounds.walked(GameSounds.STRIDE * 3.0, false)
	assert_eq(_heard.count(GameSounds.STEP_WOOD), 3)
	_sounds.walked(GameSounds.STRIDE_OUTSIDE * 2.0, true)
	assert_eq(_heard.count(GameSounds.STEP_DIRT), 2)


# REGRESSÃO — card #138: a walk took up the way left from the last one, so its
# first step came at any moment.
func test_every_walk_starts_with_the_same_rhythm() -> void:
	for walked_before: float in [0.0, 0.2, 0.4]:
		_sounds.walked(walked_before, true)
		_sounds.halted()
		_heard.clear()
		_sounds.walked(GameSounds.STRIDE_OUTSIDE * 0.45, true)
		assert_eq(_heard.size(), 0)
		_sounds.walked(GameSounds.STRIDE_OUTSIDE * 0.1, true)
		assert_eq(_heard.size(), 1)


func test_no_take_comes_twice_in_a_row() -> void:
	var last: AudioStream
	for i: int in 40:
		_sounds.play(GameSounds.STEP_WOOD)
		var stream: AudioStream = _last_player().get("stream")
		assert_ne(stream, last)
		last = stream


func test_the_cloth_and_the_lantern_going_out_are_heard() -> void:
	_step(FRAME)
	Game.rules.state.window_covered = not Game.rules.state.window_covered
	_step(FRAME)
	assert_eq(_heard.count(GameSounds.CLOTH), 1)
	Game.rules.state.lantern_lit = false
	_step(FRAME)
	assert_eq(_heard.count(GameSounds.LANTERN_OUT), 1)


func test_the_lantern_sounds_taken_and_hung_back() -> void:
	_step(FRAME)
	for in_hand: bool in [true, false]:
		_carriage.set(&"lantern_in_hand", in_hand)
		_step(1.0)
	assert_eq(_heard.count(GameSounds.LANTERN_TAKEN), 2)


func test_the_map_sounds_as_it_opens_only() -> void:
	_step(FRAME)
	_carriage.set(&"hands_on_map", true)
	_step(1.0)
	_carriage.set(&"hands_on_map", false)
	_step(1.0)
	assert_eq(_heard.count(GameSounds.MAP), 1)


func test_who_falls_from_the_step_screams_behind_the_carriage() -> void:
	_tell(FactTypes.VISITOR_FELL, {"visitor": A})
	assert_eq(_heard, [GameSounds.SCREAM] as Array[StringName])
	assert_lt((_last_player() as Node3D).position.z, (_carriage.get_node("%DoorPick") as Node3D).position.z)


func test_the_hook_flies_and_its_rope_snaps() -> void:
	var hook := (_carriage.get_node("StopView") as StopView).hook()
	hook.phase = HookView.Phase.FLY
	hook.changed.emit()
	assert_eq(_heard, [GameSounds.THROW] as Array[StringName])
	_tell(FactTypes.HOOK_YANKED, {"stop": "stop.a", "find": "find.a"})
	_tell(FactTypes.HOOK_LOST, {"stop": "stop.a"})
	assert_eq(_heard, [GameSounds.THROW, GameSounds.SNAP] as Array[StringName])


# Card #214: what is loud on the winch is heard on the road.
func test_the_ratchet_is_louder_the_faster_the_crank() -> void:
	var hook := (_carriage.get_node("StopView") as StopView).hook()
	hook.clicked.emit(0.1)
	var slow := (_last_player() as AudioStreamPlayer3D).volume_db
	hook.clicked.emit(1.0)
	assert_eq(_heard, [GameSounds.RATCHET, GameSounds.RATCHET] as Array[StringName])
	assert_gt((_last_player() as AudioStreamPlayer3D).volume_db, slow + 10.0)


func test_the_step_and_the_catch_are_heard_where_they_are() -> void:
	for told: Array in [
		[FactTypes.VISITOR_CLIMBED, {"visitor": A}, GameSounds.STEP_CLIMB, "%DoorPick"],
		[FactTypes.HOOK_HELD, {"stop": "stop.a", "find": "find.a", "by": A}, GameSounds.CATCH, "%HatchSpot"],
		[FactTypes.FIND_COLLECTED, {"stop": "stop.a", "find": "find.a"}, GameSounds.CATCH, "%HatchSpot"],
	]:
		_heard.clear()
		_tell(told[0], told[1])
		assert_eq(_heard, [told[2]] as Array[StringName], told[0])
		var player := _last_player() as Node3D
		assert_almost_eq(player.global_position, (_carriage.get_node(NodePath(told[3] as String)) as Node3D).global_position, Vector3.ONE * 0.01)


func test_a_crouched_player_steps_more_quietly() -> void:
	var walker: CabinWalker = _carriage.get_node("Walker")
	_sounds.walked(GameSounds.STRIDE, false)
	var standing := (_last_player() as AudioStreamPlayer).volume_db
	walker.crouched = true
	_sounds.walked(GameSounds.STRIDE, false)
	assert_almost_eq((_last_player() as AudioStreamPlayer).volume_db, standing + GameSounds.CROUCHED_DB, 0.01)


func test_the_wheels_turn_only_on_the_road() -> void:
	_step(FRAME)
	assert_false(_wheels().playing)
	assert_true(Game.submit(IgnoreVisitor.new(A)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	_step(2.5)
	assert_true(_wheels().playing)
	_step(10.0)
	assert_false(_wheels().playing)


func test_the_fire_of_the_camp_burns_aloud_where_it_is() -> void:
	var camp := _carriage.get_node("Camp") as Node3D
	var fire := camp.get_node_or_null("FireSound") as AudioStreamPlayer3D
	assert_not_null(fire)
	if fire == null:
		return
	assert_eq(fire.bus, &"Exterior")
	assert_true(fire.autoplay)
	assert_almost_eq(Vector2(fire.position.x, fire.position.z), Vector2(0.5, -5.5), Vector2.ONE * 0.01)
	assert_true(fire.can_process(), "the camp's fire is silent at the refuge")
	assert_true(Game.submit(IgnoreVisitor.new(A)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_false(fire.can_process(), "it burns on while the carriage is away")


# Card #154: the applause is the player's only measure of how far the Apresentador
# is, by three things at once, so one lost in the rain leaves the others.
func test_the_applause_tells_how_near_he_is() -> void:
	var was: AudioStreamPlayer3D = null
	var pause := INF
	for near: float in [0.0, 0.5, 1.0]:
		var clap := _sounds.clap(near) as AudioStreamPlayer3D
		assert_lt(GameSounds.seconds_between_claps(near), pause, "no quicker at %s" % near)
		pause = GameSounds.seconds_between_claps(near)
		if was != null:
			assert_gt(clap.volume_db, was.volume_db, "no louder at %s" % near)
			assert_gt(clap.attenuation_filter_cutoff_hz, was.attenuation_filter_cutoff_hz, "no clearer at %s" % near)
		was = clap


func test_the_applause_comes_from_the_road_through_the_door() -> void:
	var clap := _sounds.clap(1.0) as AudioStreamPlayer3D
	assert_eq(clap.bus, &"Door")
	assert_lt(clap.position.z, (_carriage.get_node("%DoorPick") as Node3D).position.z)
	assert_eq(_heard.back(), GameSounds.CLAP)


# REGRESSÃO — card #154: the far clap was lost in the rain behind the shut door:
# too low, and dulled under the little that the door lets through.
func test_the_far_applause_passes_the_shut_door() -> void:
	var clap := _sounds.clap(0.0) as AudioStreamPlayer3D
	assert_gt(clap.volume_db, -6.0)
	assert_gt(clap.attenuation_filter_cutoff_hz, _carriage.get_script().get_script_constant_map()["MUFFLE_SHUT_HZ"])


# Where the player stands in the cabin must not pass for his distance.
func test_the_applause_is_as_loud_from_the_bench_as_from_the_door() -> void:
	var clap := _sounds.clap(0.0) as AudioStreamPlayer3D
	var bench := Vector3(0.0, 1.2, 3.5)
	assert_gt(clap.unit_size, clap.position.distance_to(bench))
	assert_eq(clap.max_db, clap.volume_db)


func _open_carriage() -> void:
	_heard.clear()
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_carriage)
	_sounds = _carriage.get_node("Sounds")
	_sounds.played.connect(func(sound: StringName) -> void: _heard.append(sound))


func _step(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_carriage.call(&"_process", FRAME)
		(_carriage.get_node("Stage") as Node3D).call(&"_process", FRAME)
		_sounds.advance(FRAME)


func _tell(type: StringName, args: Dictionary) -> void:
	Game.fact_recorded.emit(Fact.new(type, 1, args))


func _wheels() -> AudioStreamPlayer:
	return _sounds.get_node("Wheels")


func _last_player() -> Node:
	return _sounds.get_child(_sounds.get_child_count() - 1)
