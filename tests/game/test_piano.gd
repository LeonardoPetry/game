# When the piano plays (card #186): phrases with long silences on the road, a
# whole piece at the refuge, and nothing with someone at the door.
# The tests cannot hear: they read what the piano says it began and its players.
# Driven through the Game autoload, whose catalog and run are put back.
# Left out on purpose: how loud and how good it sounds, chosen by ear.
extends GutTest

const Portrait := preload("res://game/door/portrait.gd")
const SEED := 20261222
const FRAME := 1.0 / 30.0
const A := &"visitor.a"

var _piano: Piano
var _begun: Array[AudioStream] = []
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
	defs.append(ContentFixture.visitor(A, 0.0))
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	_begun.clear()
	_piano = Piano.new()
	_piano.set_process(false)
	_piano.phrase_began.connect(func(phrase: AudioStream) -> void: _begun.append(phrase))
	add_child_autofree(_piano)


func test_the_piano_plays_on_the_music_bus_and_goes_on_under_the_pause() -> void:
	for player: AudioStreamPlayer in [_camp(), _road()]:
		assert_eq(player.bus, &"Music")
		assert_eq(player.process_mode, Node.PROCESS_MODE_ALWAYS)


func test_the_piece_repeats_and_the_phrases_end() -> void:
	assert_eq(Piano.CAMP.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_gt(Piano.PHRASES.size(), 1)
	for phrase: AudioStreamWAV in Piano.PHRASES:
		assert_eq(phrase.loop_mode, AudioStreamWAV.LOOP_DISABLED, phrase.resource_path)


func test_the_refuge_has_its_piece_and_no_phrase() -> void:
	_step(Piano.CAMP_FADE + 0.1)
	assert_true(_camp().playing)
	assert_almost_eq(_camp().volume_db, Piano.CAMP_DB, 0.01)
	_step(Piano.BETWEEN.y + 1.0)
	assert_eq(_begun, [] as Array[AudioStream])


func test_the_piece_rises_little_by_little_and_is_left_behind_on_the_road() -> void:
	_step(Piano.CAMP_FADE * 0.25)
	assert_lt(_camp().volume_db, Piano.CAMP_DB - 3.0)
	_step(Piano.CAMP_FADE)
	_set_out()
	_step(Piano.CAMP_FADE + 0.1)
	assert_false(_camp().playing)


func test_the_road_begins_in_silence_and_then_a_phrase_comes() -> void:
	_set_out()
	_step(Piano.AFTER.x - 0.5)
	assert_eq(_begun, [] as Array[AudioStream])
	_step(Piano.AFTER.y - Piano.AFTER.x + 1.0)
	assert_eq(_begun.size(), 1)
	assert_true(_road().playing)
	assert_almost_eq(_road().volume_db, Piano.ROAD_DB, 0.01)


func test_a_long_silence_and_another_phrase_follow() -> void:
	_reach_a_phrase()
	for turn: int in 8:
		_road().stop()
		_step(Piano.BETWEEN.x - 0.5)
		assert_eq(_begun.size(), turn + 1, "the silence was cut short")
		_step(Piano.BETWEEN.y - Piano.BETWEEN.x + 1.0)
		assert_eq(_begun.size(), turn + 2)
		assert_ne(_begun[-1], _begun[-2], "the same phrase twice in a row")


func test_a_knock_takes_the_phrase_away_little_by_little() -> void:
	_reach_a_phrase()
	Knocks.first(Game.rules)
	_step(Piano.HUSH * 0.5)
	assert_true(_road().playing, "the piano was cut dry")
	assert_lt(_road().volume_db, Piano.ROAD_DB - 3.0)
	_step(Piano.HUSH * 0.5 + 0.1)
	assert_false(_road().playing)


func test_nothing_plays_with_someone_at_the_door_and_it_waits_after_they_go() -> void:
	_set_out()
	Knocks.first(Game.rules)
	_step(Piano.BETWEEN.y + 1.0)
	assert_eq(_begun, [] as Array[AudioStream])
	var goodbye := _send_away()
	_step(goodbye + Piano.AFTER.x - 0.5)
	assert_eq(_begun, [] as Array[AudioStream], "the piano came back on their heels")
	_step(Piano.AFTER.y - Piano.AFTER.x + 1.0)
	assert_eq(_begun.size(), 1)


func test_the_siege_takes_the_piano_away() -> void:
	Game.content = ContentFixture.db(ContentFixture.region_with_stop())
	Game.start_run(SEED)
	_reach_a_phrase()
	Game.rules.state.map_node = ContentFixture.NEAR
	Game.rules.state.facts.record(FactTypes.SIEGE_BEGAN, 1)
	assert_true(Game.rules.siege_active())
	_step(Piano.HUSH + 0.1)
	assert_false(_road().playing)


# A visit shorter than the hush: the phrase does not swell back over the door.
# Card #182: the carousel's own music is there to be timed.
func test_the_piano_gives_way_to_the_carousel() -> void:
	Game.content = OldRing.content()
	Game.start_run(4)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.camp"
	for road: StringName in [&"road.feira.gate_mask_theater", &"road.feira.mask_theater_carousel"]:
		Ride.take(Game, road)
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	Game.rules.state.pursuit = Pursuit.new()
	_step(Piano.AFTER.y + 0.5)
	assert_true(_road().playing)
	Game.submit(PutOutLantern.new())
	Game.submit(PassTime.new(20))
	_step(Piano.HUSH + 0.1)
	assert_false(_road().playing)


func test_a_phrase_that_began_to_go_does_not_come_back() -> void:
	_reach_a_phrase()
	Knocks.first(Game.rules)
	_step(Piano.HUSH * 0.5)
	_send_away()
	_step(Piano.HUSH * 0.5 + 0.1)
	assert_false(_road().playing)


# The core lets a visitor go at once, but the door holds them while what they say
# is read (Portrait.departure_seconds).
func test_the_piano_waits_for_the_goodbye_to_be_read() -> void:
	_set_out()
	Knocks.first(Game.rules)
	_step(1.0)
	assert_true(Game.submit(IgnoreVisitor.new(A)))
	var goodbye := Portrait.departure_seconds(Game.rules, A)
	assert_gt(goodbye, 0.0, "nothing is said, so this proves nothing")
	_step(goodbye + Piano.AFTER.x - 0.2)
	assert_eq(_begun, [] as Array[AudioStream], "the piano played over the goodbye")
	_step(Piano.AFTER.y - Piano.AFTER.x + 0.5)
	assert_eq(_begun.size(), 1)


# A phrase in its last seconds when someone knocks, or left alone to its end by the
# pause: that is not one that ended by itself, and the long silence is not its due.
func test_a_phrase_that_ends_while_it_leaves_does_not_ask_for_the_long_silence() -> void:
	_reach_a_phrase()
	Knocks.first(Game.rules)
	_step(Piano.HUSH * 0.5)
	_road().stop()
	_step(1.0)
	_step(_send_away() + Piano.AFTER.y + 0.5)
	assert_eq(_begun.size(), 2)


# The door is free again before the phrase has gone, and it ends on its own there.
func test_a_phrase_that_ends_leaving_after_a_short_visit_keeps_the_short_silence() -> void:
	_reach_a_phrase()
	Knocks.first(Game.rules)
	_step(Piano.HUSH * 0.25)
	var goodbye := _send_away()
	_step(Piano.HUSH * 0.25)
	_road().stop()
	_step(goodbye + Piano.AFTER.y + 0.5)
	assert_eq(_begun.size(), 2)


# The rule of the card: the piano is the same whoever knocks.
func test_the_piano_is_the_same_for_a_human_and_an_impostor() -> void:
	var volumes: Array[float] = []
	for nature: StringName in VisitorInstance.NATURES:
		_piano.free()
		before_each()
		_reach_a_phrase()
		Knocks.first(Game.rules)
		var visitor: VisitorInstance = Game.rules.state.visitors[A]
		visitor.nature = nature
		_step(Piano.HUSH * 0.5)
		volumes.append(_road().volume_db)
	assert_almost_eq(volumes[0], volumes[1], 0.001)


func test_without_a_run_nothing_plays() -> void:
	Game.rules = null
	_step(Piano.BETWEEN.y + 1.0)
	assert_eq(_begun, [] as Array[AudioStream])
	assert_false(_camp().playing)


func test_the_carriage_has_the_piano() -> void:
	var scene := (load("res://game/carriage/carriage.tscn") as PackedScene).get_state()
	var found := range(scene.get_node_count()).any(func(i: int) -> bool: return scene.get_node_name(i) == &"Piano")
	assert_true(found, "nothing in the game plays the piano")


func _set_out() -> void:
	Game.rules.state.region = ContentFixture.REGION
	_step(FRAME)


func _reach_a_phrase() -> void:
	_set_out()
	_step(Piano.AFTER.y + 0.5)
	assert_eq(_begun.size(), 1)


## Answers how long the door still shows them.
func _send_away() -> float:
	var visitor: VisitorInstance = Game.rules.state.visitors[A]
	visitor.place = VisitorInstance.AWAY
	assert_eq(Game.rules.visitor_at_door(), &"")
	return Portrait.departure_seconds(Game.rules, A)


# Frames of a tenth are enough: nothing here turns on less.
func _step(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		_piano.advance(minf(left, 0.1))
		left -= 0.1


func _camp() -> AudioStreamPlayer:
	return _piano.get_node("Camp")


func _road() -> AudioStreamPlayer:
	return _piano.get_node("Road")


# REGRESSÃO — review of #185: the way was clear from the moment he was given someone,
# and a phrase began in the middle of the scene that takes them.
func test_no_phrase_begins_while_he_takes_someone() -> void:
	_set_out()
	Game.rules.state.pursuit.reach(80, 920)
	_step(1.0)
	Game.rules.state.pursuit.rest(300, 920)
	_step(TakenScene.END + Piano.AFTER.x - 0.5)
	assert_eq(_begun, [] as Array[AudioStream])
	_step(Piano.AFTER.y - Piano.AFTER.x + 1.0)
	assert_eq(_begun.size(), 1)
