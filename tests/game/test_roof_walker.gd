# Whoever walks on the roof of the trial stretch (card #200, game/trial/roof_walker.gd):
# that holding the lid is what turns them away, and what it costs to leave it.
# Left out on purpose: whether it frightens, which only playing tells.
extends GutTest

const TRIAL := "res://game/trial/trial.tscn"
const TrialScene := preload("res://game/trial/trial.gd")
const Part := TrialScene.Part
const STEP := 0.05

var _saved_content: ContentDB
var _saved_rules: RunRules
var _trial: TrialScene
var _roof: RoofWalker


func before_each() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules
	Game.content = ContentDB.load_dir()
	_trial = (load(TRIAL) as PackedScene).instantiate() as TrialScene
	add_child(_trial)
	_trial._posts.drives_mouse = false
	_trial.set_process(false)
	_roof = _trial._roof


func after_each() -> void:
	Input.action_release(&"interact")
	_trial.free()
	Game.content = _saved_content
	Game.rules = _saved_rules


func test_they_walk_to_the_hatch_and_left_alone_come_in_and_put_the_light_out() -> void:
	assert_true(Game.rules.lantern_burns())
	_roof.come(TrialScene.SPY)
	assert_true(_run_until(RoofWalker.Doing.SHOVING, 30.0))
	assert_lt(Vector2(_roof._at.x, _roof._at.z).distance_to(Vector2(RoofWalker.HATCH.x, RoofWalker.HATCH.z)), 0.1)
	var took := _seconds_until(RoofWalker.Doing.HANGING, 30.0)
	assert_between(took, 5.0, 14.0, "time to cross the cabin")
	assert_not_null(_roof._face)
	assert_false(Game.rules.lantern_burns())
	assert_gt(_trial._scares.startled, 0.0)
	assert_true(_run_until(RoofWalker.Doing.NOTHING, 30.0))
	assert_null(_roof._face)
	assert_eq(_roof._lid.rotation.x, 0.0, "the lid is shut again")


func test_held_through_the_shoves_they_give_up() -> void:
	_roof.come(TrialScene.SPY)
	assert_true(_run_until(RoofWalker.Doing.SHOVING, 30.0))
	_roof.held = true
	assert_true(_run_until(RoofWalker.Doing.LEAVING, 12.0))
	assert_true(Game.rules.lantern_burns())
	assert_eq(_trial._scares.startled, 0.0)


func test_let_go_the_count_begins_again() -> void:
	_roof.come(TrialScene.SPY)
	assert_true(_run_until(RoofWalker.Doing.SHOVING, 30.0))
	_roof.held = true
	for step: int in 400:
		if _roof.withstood == RoofWalker.ENOUGH - 1:
			break
		_roof.advance(STEP)
	assert_eq(_roof.withstood, RoofWalker.ENOUGH - 1)
	_roof.held = false
	_roof.advance(RoofWalker.SHOVE_EVERY.y)
	assert_eq(_roof.withstood, 0)


func test_the_hands_are_on_the_lid_only_with_the_sight_on_it_and_the_key_down() -> void:
	_roof.come(TrialScene.SPY)
	assert_true(_run_until(RoofWalker.Doing.SHOVING, 30.0))
	_trial._walker.global_position = _trial._carriage.to_global(Vector3(0.5, 0.0, 0.75))
	# The eyes follow the body only in a frame.
	await wait_seconds(0.1)
	_look(RoofWalker.HATCH)
	await wait_seconds(0.1)
	assert_true(_trial.can_hold_the_hatch())
	_trial._be_walked_over(STEP)
	assert_false(_roof.held, "the key is up")
	Input.action_press(&"interact")
	_trial._be_walked_over(STEP)
	assert_true(_roof.held)
	_look(Vector3(-1.2, 1.1, 0.2))
	await wait_seconds(0.1)
	_trial._be_walked_over(STEP)
	assert_false(_roof.held, "the sight left it")


func test_they_come_on_the_road_out_once_and_never_at_a_stop() -> void:
	_trial._scares.on = true
	_trial._be_walked_over(100.0)
	assert_false(_roof.busy(), "not on the first road")
	_trial.part = Part.ROAD_OUT
	_trial._be_walked_over(100.0)
	_trial._be_warned(Omen.WARNS)
	assert_true(_roof.busy())
	_trial.part = Part.STOP
	_trial._be_walked_over(STEP)
	assert_false(_roof.busy(), "the hatch is the hook's")
	_trial.part = Part.ROAD_OUT
	_trial._be_walked_over(100.0)
	assert_false(_roof.busy(), "once")


func test_nobody_walks_unless_asked_for() -> void:
	_trial._scares.on = false
	_trial.part = Part.ROAD_OUT
	_trial._be_walked_over(100.0)
	assert_false(_roof.busy())


func test_the_lid_and_the_frame_are_all_of_the_hatch() -> void:
	var leaf := _roof._lid.get_child(0) as MeshInstance3D
	var hatch := _trial._carriage.get_node("Cabin/Hatch").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_gt(leaf.mesh.get_faces().size(), 0)
	assert_gt(hatch.mesh.get_faces().size(), 0)


func _look(spot: Vector3) -> void:
	var way := _trial._carriage.to_global(spot) - _trial._walker.eyes.global_position
	_trial._walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))


func _run_until(doing: RoofWalker.Doing, most: float) -> bool:
	return _seconds_until(doing, most) < most


func _seconds_until(doing: RoofWalker.Doing, most: float) -> float:
	var passed := 0.0
	while _roof.doing != doing and passed < most:
		_roof.advance(STEP)
		passed += STEP
	return passed
