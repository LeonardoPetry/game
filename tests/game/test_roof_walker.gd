# Whoever walks on the roof and forces the hatch (game/scares/roof_walker.gd, card #200),
# in the real carriage: held, they give up; left alone, they come in and the light goes.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const REGION := &"region.feira"
const SEED := 7
const STEP := 0.05
const SPY := &"visitor.bride"
const Doing := RoofWalker.Doing

var _saved_content: ContentDB
var _saved_rules: RunRules
var _carriage: Node3D
var _walker: CabinWalker
var _scares: Scares
var _roof: RoofWalker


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
	_walker.set_process(false)
	_scares = _carriage.get_node("Scares") as Scares
	_scares.set_process(false)
	_scares.nerves.set_process(false)
	_scares.advance(0.0)
	_roof = _scares.roof
	_ride()


func after_each() -> void:
	Input.action_release(&"interact")


func test_left_alone_they_come_in_and_put_the_light_out() -> void:
	watch_signals(_scares)
	assert_true(Game.rules.lantern_burns())
	_roof.send(SPY)
	assert_signal_emitted(_scares, "walked_above")
	assert_true(_run_until(Doing.SHOVING, 30.0))
	assert_lt(Vector2(_roof._at.x, _roof._at.z).distance_to(Vector2(RoofWalker.HATCH.x, RoofWalker.HATCH.z)), 0.1)
	assert_signal_not_emitted(_scares, "hatch_forced")
	assert_between(_seconds_until(Doing.HANGING, 30.0), 5.0, 14.0, "time to cross the cabin")
	assert_signal_emit_count(_scares, "hatch_forced", 1)
	assert_not_null(_roof._face)
	assert_false(Game.rules.lantern_burns())
	assert_true(_scares._breath.playing)
	assert_true(_run_until(Doing.NOTHING, 30.0))
	assert_null(_roof._face)
	assert_eq(_roof._lid.rotation.x, 0.0, "the lid is shut again")
	assert_false(_roof._night.visible)


func test_held_through_the_shoves_they_give_up() -> void:
	await _under_the_hatch()
	Input.action_press(&"interact")
	assert_true(_run_until(Doing.LEAVING, 12.0))
	assert_true(Game.rules.lantern_burns())
	assert_false(_scares._breath.playing)
	assert_almost_eq(_scares.rest, Scares.REST, 0.001, "it was the fright of this road")


func test_let_go_the_count_begins_again() -> void:
	await _under_the_hatch()
	Input.action_press(&"interact")
	for step: int in 400:
		if _roof.withstood == RoofWalker.ENOUGH - 1:
			break
		_scares.advance(STEP)
	assert_eq(_roof.withstood, RoofWalker.ENOUGH - 1)
	Input.action_release(&"interact")
	_scares.advance(RoofWalker.SHOVE_EVERY.y)
	assert_eq(_roof.withstood, 0)


func test_the_hands_are_on_the_lid_only_with_the_sight_on_it_and_the_key_down() -> void:
	await _under_the_hatch()
	_scares.advance(STEP)
	assert_false(_roof.held, "the key is up")
	Input.action_press(&"interact")
	_scares.advance(STEP)
	assert_true(_roof.held)
	_walker.seated = true
	_scares.advance(STEP)
	assert_false(_roof.held, "from the bench nobody reaches it")
	_walker.seated = false
	_look(Vector3(-1.2, 1.1, 0.2))
	await _physics()
	_scares.advance(STEP)
	assert_false(_roof.held, "the sight left it")


func test_the_map_holds_them_where_they_are() -> void:
	_roof.send(SPY)
	assert_true(_run_until(Doing.SHOVING, 30.0))
	_walker.covered = true
	for step: int in int(20.0 / STEP):
		_scares.advance(STEP)
	assert_eq(_roof.doing, Doing.SHOVING)
	assert_eq(_roof.open, 0.0)
	_walker.covered = false
	assert_true(_run_until(Doing.HANGING, 30.0))


func test_a_knock_or_the_end_of_the_road_sends_them_off() -> void:
	_roof.send(SPY)
	assert_true(_run_until(Doing.SHOVING, 30.0))
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.OUTSIDE
	_scares.advance(STEP)
	assert_eq(_roof.doing, Doing.LEAVING)
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.AWAY
	assert_true(_run_until(Doing.NOTHING, 20.0))
	_roof.send(SPY)
	assert_true(_run_until(Doing.SHOVING, 30.0))
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_quiet_outside()
	_scares.advance(STEP)
	assert_eq(_roof.doing, Doing.LEAVING, "at a stop the hatch is the hook's")
	assert_true(Game.rules.lantern_burns())


# It would never be lit again.
func test_the_last_drop_is_not_theirs() -> void:
	Game.rules.state.oil = 0
	Game.rules.state.last_drop = true
	_roof.send(SPY)
	assert_true(_run_until(Doing.HANGING, 60.0))
	assert_true(_scares._breath.playing)
	assert_true(Game.rules.lantern_burns())


func test_the_carriage_feels_them_first_and_never_close_to_a_knock() -> void:
	_scares.planned = Scares.ROOF
	_scares._when = 0.0
	Game.rules.state.next_knock = Game.rules.state.time_of_day + int((Scares.ROOF_TAKES - 1.0) * PassTime.STEPS_PER_SECOND)
	_scares.advance(STEP)
	assert_false(_scares.omen.busy())
	assert_eq(_scares.planned, Scares.ROOF, "it waits")
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	_scares.advance(STEP)
	assert_true(_scares.omen.busy())
	assert_eq(_roof.doing, Doing.NOTHING)
	_scares.advance(Omen.WARNS)
	assert_eq(_roof.doing, Doing.WALKING)
	assert_eq(_scares._last, Scares.ROOF)
	assert_eq(_scares.planned, Scares.NONE)


# Steps up there are the stowaway's clue (card #99): with one, there are no others.
func test_with_a_stowaway_nobody_else_walks_up_there() -> void:
	assert_has(_scares._possible(), Scares.ROOF)
	Game.rules.state.visitors[&"visitor.mother"].place = VisitorInstance.ON_ROOF
	assert_does_not_have(_scares._possible(), Scares.ROOF)


func test_the_lid_and_the_frame_are_all_of_the_hatch() -> void:
	var leaf := _roof._lid.get_child(0) as MeshInstance3D
	var frame := _carriage.get_node("Cabin/Hatch").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var whole := (load("res://assets/graphics/cabin/hatch.glb") as PackedScene).instantiate()
	var model := whole.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_gt(leaf.mesh.get_faces().size(), 0)
	assert_gt(frame.mesh.get_faces().size(), 0)
	assert_eq(leaf.mesh.get_faces().size() + frame.mesh.get_faces().size(), model.mesh.get_faces().size())
	whole.free()


func test_the_sight_says_to_hold_and_the_game_what_goes_on() -> void:
	var main := autofree((load("res://game/main.tscn") as PackedScene).instantiate()) as Node
	add_child(main)
	var caption := main.get_node("Interface/JourneyCaption") as JourneyCaption
	var carriage := main.get_node("WorldView/World/Carriage") as Node3D
	var scares := carriage.get_node("Scares") as Scares
	var posts := main.find_children("*", "CabinPosts", true, false)[0] as CabinPosts
	var pick := carriage.get_node("%HatchPick") as Area3D
	assert_false(posts.can_use(pick))
	scares.walked_above.emit()
	assert_eq(caption.text, JourneyCaption.ROOF_KEY)
	caption.visible = false
	scares.hatch_forced.emit()
	assert_eq(caption.text, JourneyCaption.HATCH_KEY)
	scares.roof.doing = Doing.SHOVING
	assert_true(posts.can_use(pick))
	assert_eq(posts.verb_of(pick), CabinPosts.HOLD_HATCH_KEY)
	assert_true(posts.use(pick))
	assert_eq(Game.rules.state.post, RunState.WALKING, "it is no post")


func _under_the_hatch() -> void:
	_roof.send(SPY)
	assert_true(_run_until(Doing.SHOVING, 30.0))
	_walker.global_position = _carriage.to_global(Vector3(0.5, 0.0, 0.75))
	_walker.set_process(true)
	await _physics()
	_look(RoofWalker.HATCH)
	await _physics()


func _physics() -> void:
	await wait_seconds(0.1)


func _look(spot: Vector3) -> void:
	var way := _carriage.to_global(spot) - _walker.eyes.global_position
	_walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))


func _run_until(doing: Doing, most: float) -> bool:
	return _seconds_until(doing, most) < most


func _seconds_until(doing: Doing, most: float) -> float:
	var passed := 0.0
	while _roof.doing != doing and passed < most:
		_scares.advance(STEP)
		passed += STEP
	return passed


func _ride() -> void:
	for road_id: StringName in Game.rules.known_roads(REGION):
		if Game.submit(TravelRoad.new(road_id)):
			break
	assert_true(Game.rules.on_road())
	_quiet_outside()
	_scares.advance(0.0)
	_scares.planned = Scares.NONE


func _quiet_outside() -> void:
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
