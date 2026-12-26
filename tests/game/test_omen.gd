# The carriage creaks before what comes (card #203, game/scares/omen.gd): before a face
# at the window and before a knock, seen as well as heard, and the same whoever it is.
# Time is driven by hand on the carriage alone; Game's catalog and run are put back.
# Left out on purpose: how it sounds, which Matheus judged in the trial stretch.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const SEED := 20261226
const STEP := 0.1

var _saved_content: ContentDB
var _saved_rules: RunRules
var _scares: Scares
var _omen: Omen
var _carriage: Node3D
var _heard: Array[StringName] = []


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
	_carriage = (load(CARRIAGE) as PackedScene).instantiate() as Node3D
	add_child_autofree(_carriage)
	_scares = _carriage.get_node("Scares") as Scares
	_scares.set_process(false)
	_scares.nerves.set_process(false)
	_scares.nerves.advance(0.0)
	_scares.advance(0.0)
	_omen = _scares.omen
	_heard = []
	_scares.sounds.played.connect(func(sound: StringName) -> void: _heard.append(sound))


func test_whoever_spies_is_felt_some_seconds_before() -> void:
	_plan_the_window()
	assert_eq(_scares.window.doing, WindowSpy.Doing.NOTHING)
	_live(Omen.WARNS - STEP * 2.0)
	assert_eq(_heard.count(GameSounds.ROOF_LEAN), Omen.CREAKS.size())
	assert_eq(_scares.window.doing, WindowSpy.Doing.NOTHING, "not yet")
	_live(STEP * 3.0)
	assert_ne(_scares.window.doing, WindowSpy.Doing.NOTHING)
	assert_false(_omen.busy())


# For who plays without sound (docs/arquitetura.md, section 12).
func test_a_creak_is_seen_too() -> void:
	var dust := _carriage.get(&"_dust") as CPUParticles3D
	dust.emitting = false
	assert_false(_carriage.call(&"knock_shaking"))
	_omen.of()
	_omen.advance(0.0)
	assert_eq(_heard, [GameSounds.ROOF_LEAN] as Array[StringName])
	assert_true(_carriage.call(&"knock_shaking"))
	assert_true(dust.emitting)
	assert_eq((_carriage.get(&"_flicker") as FlameFlicker).get(&"_gust_age"), 0.0, "the flame shrinks")


func test_a_harder_knock_goes_on_over_the_creak() -> void:
	_carriage.set(&"_shaking", 0.3)
	_carriage.set(&"_knock_strength", 1.0)
	_omen.of()
	_omen.advance(0.0)
	assert_eq(_carriage.get(&"_knock_strength"), 1.0)
	assert_eq(_carriage.get(&"_shaking"), 0.3)


func test_a_knock_is_felt_once_and_comes_when_it_would() -> void:
	_ride()
	_knock_in(Omen.WARNS + 2.0)
	_scares.advance(0.0)
	assert_false(_omen.busy(), "too soon")
	_knock_in(Omen.WARNS)
	var due := Game.rules.state.next_knock
	_scares.advance(0.0)
	assert_true(_omen.busy())
	_live(Omen.WARNS + STEP)
	assert_eq(Game.rules.state.next_knock, due, "the rule is not touched")
	assert_eq(_heard.count(GameSounds.ROOF_LEAN), Omen.CREAKS.size())
	_live(3.0)
	assert_eq(_heard.count(GameSounds.ROOF_LEAN), Omen.CREAKS.size(), "once")
	_knock_in(60.0)
	_scares.advance(0.0)
	_knock_in(Omen.WARNS)
	_scares.advance(0.0)
	assert_true(_omen.busy(), "the next one too")


func test_a_knock_with_no_time_left_is_not_warned_of() -> void:
	_ride()
	_knock_in(Omen.LEAST - 0.5)
	_scares.advance(0.0)
	assert_false(_omen.busy())


func test_the_road_s_end_calls_off_the_window_and_not_the_knock() -> void:
	_plan_the_window()
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_quiet_outside()
	_scares.advance(STEP)
	assert_false(_omen.busy())
	_live(Omen.WARNS + 1.0)
	assert_eq(_scares.window.doing, WindowSpy.Doing.NOTHING)
	_knock_in(Omen.WARNS)
	_scares.advance(STEP)
	_scares.advance(STEP)
	assert_true(_omen.busy(), "a knock comes at a stop too")


func test_the_core_tells_how_long_until_the_knock() -> void:
	assert_eq(Game.rules.seconds_to_knock(), INF)
	_knock_in(5.0)
	assert_almost_eq(Game.rules.seconds_to_knock(), 5.0, 0.01)
	Game.rules.state.time_of_day = Game.rules.state.next_knock + 3
	assert_eq(Game.rules.seconds_to_knock(), 0.0)


func _plan_the_window() -> void:
	_ride()
	_scares.advance(0.0)
	_scares.planned = Scares.WINDOW
	_scares._when = 0.0
	_scares.advance(0.0)
	assert_true(_omen.busy())


func _knock_in(seconds: float) -> void:
	Game.rules.state.next_knock = Game.rules.state.time_of_day + roundi(seconds * PassTime.STEPS_PER_SECOND)


func _live(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_scares.advance(STEP)


func _ride() -> void:
	for road_id: StringName in Game.rules.known_roads(&"region.feira"):
		if Game.submit(TravelRoad.new(road_id)):
			break
	assert_true(Game.rules.on_road())
	_quiet_outside()


func _quiet_outside() -> void:
	Game.rules.state.next_knock = -1
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
