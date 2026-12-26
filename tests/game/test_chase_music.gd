# The music of the pursuit (card #185): with the Apresentador on the road and nobody
# else to listen to, nearer is louder and faster, and it is gone before he takes
# anyone. The tests cannot hear: they read the player. Game's catalog and run are
# put back.
# Left out on purpose: how it sounds against the claps, measured in
# som/musica/LEIAME.md and to be heard by the two.
extends GutTest

const SEED := 20261228
const FRAME := 1.0 / 30.0
const A := &"visitor.a"
const START := 920

var _music: ChaseMusic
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
	defs.append(ContentFixture.visitor(A, 0.0))
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = START / 10.0
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	# Past the first expedition, where he comes no nearer than a while.
	for time: int in 2:
		Game.submit(ReturnToRefuge.new())
		Game.submit(EnterRegion.new(ContentFixture.REGION))
	_music = ChaseMusic.new()
	_music.set_process(false)
	add_child_autofree(_music)


func test_it_plays_on_the_music_bus_over_and_over_and_under_the_pause() -> void:
	assert_eq(ChaseMusic.CHASE.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_gt(ChaseMusic.CHASE.loop_begin, 0, "the quiet beginning would come back")
	assert_eq(_player().bus, Piano.MUSIC)
	assert_eq(_player().process_mode, Node.PROCESS_MODE_ALWAYS)


func test_with_nobody_on_the_road_there_is_none() -> void:
	_step(3.0)
	assert_false(_player().playing)
	Game.rules.state.pursuit.expect(50, START)
	_step(3.0)
	assert_false(_player().playing, "it told of one still to come")


func test_it_comes_from_almost_nothing_and_grows_and_quickens_as_he_nears() -> void:
	Game.rules.state.pursuit.come(START * 2)
	_step(FRAME)
	assert_true(_player().playing)
	assert_lt(_player().volume_db, ChaseMusic.SILENT_DB + 2.0)
	var last := [-100.0, 0.0]
	for distance: int in [START, 600, 300, 10]:
		Game.rules.state.pursuit.come(distance)
		_step(5.0)
		assert_gt(_player().volume_db, last[0], "%d steps away" % distance)
		assert_gt(_player().pitch_scale, last[1], "%d steps away" % distance)
		last = [_player().volume_db, _player().pitch_scale]
	assert_lte(_player().volume_db, ChaseMusic.DB.y)


func test_it_falls_back_while_he_bows_and_returns_as_he_walks() -> void:
	Game.rules.state.pursuit.come(300)
	_step(5.0)
	var walking := _player().volume_db
	Game.rules.state.pursuit.bow(100)
	_step(3.0)
	assert_almost_eq(_player().volume_db, walking + ChaseMusic.BOW_DB, 0.01)
	assert_true(_player().playing)
	Game.rules.state.pursuit.come(300)
	_step(3.0)
	assert_almost_eq(_player().volume_db, walking, 0.01)


# REGRESSÃO — checklist of #185: a run loaded with him bowing at the door played as if
# he were at his farthest, until he walked again.
func test_a_run_loaded_while_he_bows_plays_as_near_as_he_is() -> void:
	Game.rules.state.pursuit.come(90)
	Game.rules.state.pursuit.bow(300)
	_step(8.0)
	var nearness := 1.0 - 90.0 / START
	assert_almost_eq(_player().volume_db, lerpf(ChaseMusic.DB.x, ChaseMusic.DB.y, nearness) + ChaseMusic.BOW_DB, 0.01)
	assert_almost_eq(_player().pitch_scale, lerpf(ChaseMusic.SPEED.x, ChaseMusic.SPEED.y, nearness), 0.001)


# In the very instant the core says so, with no frame of the screen between.
func test_it_is_cut_as_he_reaches_the_carriage() -> void:
	Game.rules.state.visitors[A].place = VisitorInstance.INSIDE
	Game.rules.state.facts.record(FactTypes.TRAVELLER_CHOSEN, 1, {"visitor": A, "place": VisitorInstance.INSIDE})
	Game.rules.state.pursuit.come(1)
	_step(1.0)
	assert_true(_player().playing)
	Game.submit(PassTime.new(1))
	assert_true(Game.rules.ringmaster_waits())
	assert_false(_player().playing)
	_step(3.0)
	assert_false(_player().playing, "it came back while he waits")
	Game.submit(PointOut.new(A))
	_step(3.0)
	assert_false(_player().playing, "it went on while he rests")


# The refuge, a new run and the run's end: nothing is left of it.
func test_it_ends_with_the_pursuit() -> void:
	Game.rules.state.pursuit.come(300)
	_step(2.0)
	Game.submit(ReturnToRefuge.new())
	_step(FRAME)
	assert_false(_player().playing)


func test_it_leaves_for_whoever_knocks_and_until_they_are_gone() -> void:
	Game.rules.state.pursuit.come(300)
	_step(5.0)
	Game.rules.state.visitors[A].knock_again()
	_step(0.5)
	assert_true(_player().playing, "it was cut instead of leaving")
	_step(2.5)
	assert_false(_player().playing, "it covers the voice at the door")
	Game.submit(IgnoreVisitor.new(A))
	var gone := preload("res://game/door/portrait.gd").departure_seconds(Game.rules, A)
	_step(gone * 0.5)
	assert_false(_player().playing, "it came back with them still in sight")
	_step(gone + 1.0)
	assert_true(_player().playing)


func test_it_gives_way_to_a_word_of_the_bench_and_to_the_roof() -> void:
	Game.rules.state.pursuit.come(300)
	for type: StringName in ChaseMusic.LISTENED:
		_step(5.0)
		var whole := _player().volume_db
		Game.fact_recorded.emit(Fact.new(type, 1, {"visitor": A}))
		_step(1.0)
		assert_almost_eq(_player().volume_db, whole + ChaseMusic.LISTEN_DB, 0.01, type)
		_step(ChaseMusic.LISTEN_SECONDS + 1.0)
		assert_almost_eq(_player().volume_db, whole, 0.01, type)


func test_the_piano_leaves_the_road_to_it() -> void:
	var piano := Piano.new()
	piano.set_process(false)
	add_child_autofree(piano)
	var begun := []
	piano.phrase_began.connect(func(phrase: AudioStream) -> void: begun.append(phrase))
	Game.rules.state.pursuit.come(300)
	for step: int in 300:
		piano.advance(0.1)
	assert_eq(begun, [])
	Game.rules.state.pursuit.rest(300, START)
	for step: int in 60:
		piano.advance(0.1)
	assert_eq(begun.size(), 1)


func test_the_carriage_has_it() -> void:
	var scene := (load("res://game/carriage/carriage.tscn") as PackedScene).get_state()
	assert_true(range(scene.get_node_count()).any(func(i: int) -> bool: return scene.get_node_name(i) == &"ChaseMusic"))


func _player() -> AudioStreamPlayer:
	return _music.get_node("Chase") as AudioStreamPlayer


func _step(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		_music.advance(minf(left, FRAME))
		left -= FRAME
