# The Apresentador on the road (card #159, game/carriage/ringmaster_figure.gd): he
# stands where the core says, bows and claps with it, and comes and goes with the
# dark. Left out on purpose: whether he frightens, which only people can say, and
# what the door shows of him (tools/captura/perseguicao.gd).
extends GutTest

const FRAME := 1.0 / 30.0
const SEED := 20261225

var _figure: RingmasterFigure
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
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).pursuit_start_seconds = 92.0
	Game.content = ContentFixture.db(defs)
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_figure = RingmasterFigure.new()
	add_child_autofree(_figure)
	_figure.set_process(false)


func test_he_is_shown_only_while_the_core_has_him_on_the_road() -> void:
	_let_pass(2.0)
	assert_false(_figure.visible)
	Game.rules.state.pursuit.come(300)
	_let_pass(2.0)
	assert_true(_figure.visible)
	assert_almost_eq(_figure.position.z, -RingmasterFigure.AT_DOOR - 30.0 * RingmasterFigure.METRES_PER_SECOND, 0.01)
	Game.rules.state.pursuit.rest(300, 900)
	_figure._process(FRAME)
	assert_true(_figure.visible, "gone from one frame to the next")
	_let_pass(2.0)
	assert_false(_figure.visible)


# REGRESSÃO — review of #168: the road swung behind the carriage as it turned, and he went
# on straight behind it, among the fences. At the door he stays at the door.
func test_he_swings_with_the_road_but_not_at_the_door() -> void:
	var stage := (load("res://game/stage/stage.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(stage)
	_figure.stage = stage
	stage.rotation.y = 0.3
	Game.rules.state.pursuit.come(300)
	_let_pass(2.0)
	var away := Vector2(_figure.position.x, _figure.position.z).length()
	assert_gt(away, 10.0)
	assert_almost_eq(atan2(-_figure.position.x, -_figure.position.z), 0.3, 0.05)
	Game.rules.state.pursuit.come(1)
	_let_pass(2.0)
	assert_almost_eq(_figure.position.x, RingmasterFigure.BESIDE, 0.05)


# REGRESSÃO — review of #159: the camp takes the road's place at once, and he went on
# dissolving in it, outside the open door.
func test_back_at_the_refuge_he_is_gone_at_once() -> void:
	Game.rules.state.pursuit.come(150)
	_let_pass(2.0)
	assert_true(_figure.visible)
	Game.submit(ReturnToRefuge.new())
	_figure._process(FRAME)
	assert_false(_figure.visible)


func test_he_comes_out_of_the_dark_little_by_little() -> void:
	_figure._process(FRAME)
	Game.rules.state.pursuit.come(300)
	_figure._process(FRAME)
	assert_between(_presence(), 0.001, 0.2)
	_let_pass(2.0)
	assert_eq(_presence(), 1.0)


func test_a_run_loaded_with_him_behind_opens_with_him_there() -> void:
	Game.rules.state.pursuit.come(100)
	Game.rules.state.pursuit.bow(60)
	_figure._process(FRAME)
	assert_eq(_presence(), 1.0)
	assert_almost_eq(_figure.position.z, -RingmasterFigure.AT_DOOR - 3.0, 0.01)
	assert_gt(_figure._bow, 0.9)


# The core puts him 20 s farther at once: the road takes him, he does not leap.
func test_as_the_carriage_sets_off_he_falls_back_without_a_leap() -> void:
	Game.rules.state.pursuit.come(300)
	_let_pass(2.0)
	Game.rules.state.pursuit.come(500)
	var before := _figure.position.z
	_figure._process(FRAME)
	assert_between(before - _figure.position.z, 0.001, 0.2)
	_let_pass(3.0)
	assert_almost_eq(_figure.position.z, -RingmasterFigure.AT_DOOR - 15.0, 0.01)


func test_he_bows_low_with_his_face_still_up() -> void:
	_show(20.0, false, 1.0)
	var tall := _height(&"head")
	_show(20.0, true, 2.0)
	assert_lt(_height(&"head"), tall * 0.8)
	_show(20.0, false, 2.0)
	assert_almost_eq(_height(&"head"), tall, 0.15)


func test_his_hands_meet_as_the_clap_is_heard() -> void:
	var sounds := GameSounds.new()
	var figure := RingmasterFigure.new()
	figure.sounds = sounds
	add_child_autofree(figure)
	figure.set_process(false)
	_figure = figure
	_show(30.0, false, 1.0)
	var apart := _between_hands()
	sounds.clapped.emit(0.5)
	_figure.show_at(30.0, false, 0.0, FRAME)
	assert_lt(_between_hands(), 0.25)
	assert_gt(apart, 0.4)
	_show(30.0, false, 1.0)
	assert_gt(_between_hands(), 0.4)
	sounds.free()


func test_bowing_the_road_takes_him_only_a_little_and_he_makes_it_up() -> void:
	_show(20.0, false, 2.0)
	var place := _figure.position.z
	var before := place
	for frame: int in 420:
		_figure.show_at(20.0, true, 3.0, FRAME)
		assert_between(before - _figure.position.z, -0.0001, 3.0 * FRAME + 0.0001)
		before = _figure.position.z
	assert_between(place - before, 1.0, RingmasterFigure.LEFT_FAR)
	_show(20.0, false, 5.0)
	assert_almost_eq(_figure.position.z, place, 0.001)


func test_he_walks_with_a_foot_always_on_the_ground() -> void:
	for step: int in 40:
		_figure.show_at(60.0, false, 3.0, 0.12)
		var low := minf(_height(&"foot.L"), _height(&"foot.R"))
		assert_almost_eq(low, _figure._joint(&"foot.L").y * RingmasterFigure.SIZE, 0.001)


func _let_pass(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_figure._process(FRAME)


func _show(away: float, bowing: bool, seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME):
		_figure.show_at(away, bowing, 0.0, FRAME)


func _presence() -> float:
	return _figure._paint.get_shader_parameter(&"presence")


func _at(bone: StringName) -> Vector3:
	var skeleton := _figure._skeleton
	return _figure.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


func _height(bone: StringName) -> float:
	return _at(bone).y


func _between_hands() -> float:
	return _at(&"hand.L").distance_to(_at(&"hand.R"))
