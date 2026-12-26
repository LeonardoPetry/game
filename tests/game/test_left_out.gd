# Whoever was left at the door calls on the next road (card #204,
# game/scares/left_out.gd): who, when, how often, and that it tells nothing the player
# does not know. Time is driven by hand on the carriage alone; Game's catalog and run
# are put back.
# Left out on purpose: how it sounds, which Matheus judged in the trial stretch.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const SEED := 20261226
const A := &"visitor.gravedigger"
const B := &"visitor.masked_boy"
const STEP := 0.1

var _saved_content: ContentDB
var _saved_rules: RunRules
var _scares: Scares
var _calls: LeftOut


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
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	_quiet_outside()
	var carriage := (load(CARRIAGE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	_scares = carriage.get_node("Scares") as Scares
	_scares.set_process(false)
	_scares.nerves.set_process(false)
	_scares.advance(0.0)
	_calls = _scares.left_out


func test_whoever_was_left_calls_on_the_next_road_only() -> void:
	_ride()
	assert_eq(_scares._left_behind(), Scares.NONE, "nobody was left")
	_leave(A)
	assert_eq(_scares._left_behind(), Scares.NONE, "not on the road they were left on")
	_arrive()
	_ride()
	assert_eq(_scares._left_behind(), A)
	assert_true(_scares._possible().has(Scares.CALL))
	_arrive()
	_ride()
	assert_eq(_scares._left_behind(), Scares.NONE, "nor on the one after")
	assert_false(_scares._possible().has(Scares.CALL))


func test_the_last_one_left_is_who_calls() -> void:
	_leave(A)
	_leave(B)
	_ride()
	assert_eq(_scares._left_behind(), B)


# The player saw the Apresentador take them, and knows nothing of who is on the roof
# (docs/arquitetura.md, section 3): their silence would tell.
func test_whoever_he_took_does_not_call_and_whoever_hides_does() -> void:
	_leave(A)
	_ride()
	Game.rules.state.visitors[A].place = VisitorInstance.ON_ROOF
	assert_eq(_scares._left_behind(), A)
	for place: StringName in [VisitorInstance.LOST, VisitorInstance.INSIDE]:
		Game.rules.state.visitors[A].place = place
		assert_eq(_scares._left_behind(), Scares.NONE, place)


func test_they_call_from_another_side_each_time_and_not_for_ever() -> void:
	watch_signals(_scares)
	_begin_to_call()
	var places := {}
	var on := 0
	for step: int in roundi(120.0 / STEP):
		_calls.advance(STEP, true)
		if _calls.playing:
			on += 1
			places[_calls.position] = true
	assert_eq(_calls.calls, LeftOut.CALLS)
	assert_eq(places.size(), LeftOut.CALLS)
	assert_between(on * STEP, LeftOut.LASTS.x * LeftOut.CALLS - 1.0, LeftOut.LASTS.y * LeftOut.CALLS + 1.0)
	assert_signal_emit_count(_scares, "called", 1, "the caption says it once")
	assert_eq(_scares._last, Scares.CALL)
	assert_eq(_calls.stream, Game.content.visitor(A).voice.murmur, "their own voice")
	for place: Vector3 in places:
		assert_false(CabinWalker.CABIN.has_point(Vector2(place.x, place.z)), "outside")


func test_someone_at_the_door_hushes_them() -> void:
	_begin_to_call()
	_scares.advance(STEP)
	assert_true(_calls.playing)
	_scares.nerves.advance(STEP)
	Game.rules.state.next_knock = Game.rules.state.time_of_day + 1
	Game.submit(PassTime.new(2))
	assert_ne(Game.rules.visitor_at_door(), &"")
	_scares.advance(STEP)
	assert_false(_calls.playing)


func test_the_road_s_end_hushes_them() -> void:
	_begin_to_call()
	_scares.advance(STEP)
	_arrive()
	_scares.advance(STEP)
	assert_false(_calls.playing)
	assert_false(_calls.busy())


# Ignored, they knocked again and went off with oil (card #89): nobody was left.
func test_whoever_was_helped_after_all_neither_calls_nor_is_the_one_who_spies() -> void:
	_leave(B)
	_leave(A)
	Game.rules.state.facts.record(FactTypes.OIL_GIVEN, 0, {"visitor": A})
	_ride()
	assert_eq(_scares._left_behind(), B)
	assert_eq(_scares._someone_outside(), B)


# The crowd of a siege never got to the door, and is recorded after who did.
func test_the_crowd_left_at_a_stop_does_not_call() -> void:
	_leave(A)
	Game.rules.state.facts.record(FactTypes.VISITOR_ABANDONED, 0, {"visitor": B})
	_ride()
	assert_eq(_scares._left_behind(), A)
	assert_eq(_scares._someone_outside(), A)


func test_without_a_voice_nobody_calls() -> void:
	_leave(A)
	_ride()
	# The catalog is one for every test: it is put back.
	var voice := Game.content.visitor(A).voice
	Game.content.visitor(A).voice = VoiceDef.new()
	assert_eq(_scares._left_behind(), Scares.NONE, "one the catalog refuses")
	Game.content.visitor(A).voice = null
	assert_eq(_scares._left_behind(), Scares.NONE)
	Game.content.visitor(A).voice = voice
	assert_eq(_scares._left_behind(), A)


# A human and an impostor call the same: which of them comes back is not told here.
func test_the_nature_changes_nothing() -> void:
	_leave(A)
	_ride()
	for nature: StringName in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		Game.rules.state.visitors[A].nature = nature
		assert_eq(_scares._left_behind(), A)


# By the director, as in the game.
func _begin_to_call() -> void:
	_leave(A)
	_ride()
	_scares.advance(0.0)
	_scares.planned = Scares.CALL
	_scares._when = 0.0
	_scares.advance(0.0)
	assert_true(_calls.busy())


func _leave(visitor_id: StringName) -> void:
	Game.rules.state.facts.record(FactTypes.VISITOR_IGNORED, 0, {"visitor": visitor_id})


func _ride() -> void:
	for road_id: StringName in Game.rules.known_roads(&"region.feira"):
		if Game.submit(TravelRoad.new(road_id)):
			break
	assert_true(Game.rules.on_road())
	_quiet_outside()


func _arrive() -> void:
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_quiet_outside()


func _quiet_outside() -> void:
	Game.rules.state.next_knock = -1
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
