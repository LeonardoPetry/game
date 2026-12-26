# The one on the bench who changes while nobody looks (card #202,
# game/scares/restless_rider.gd): never in sight, never two of one, and back on the
# bench for whoever needs them there. Time is driven by hand on the carriage alone;
# Game's catalog and run are put back.
# Left out on purpose: whether it frightens, which Matheus judged in the trial stretch.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const Doing := RestlessRider.Doing
const Way := RestlessRider.Way
const SEED := 20261226
const A := &"visitor.gravedigger"
const B := &"visitor.masked_boy"
const STEP := 0.1

var _saved_content: ContentDB
var _saved_rules: RunRules
var _scares: Scares
var _restless: RestlessRider
var _riders: BenchRiders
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
	_begin([A])


func test_they_never_change_in_sight() -> void:
	for way: Way in Way.values():
		_look_at_bench(true)
		_send(way)
		var seat := _riders.seat_of(A)
		_live(5.0)
		assert_eq(_restless.doing, Doing.WAITING, "way %d" % way)
		assert_eq(_riders.seat_of(A), seat)
		_restless.quiet()


func test_they_stand_until_seen_and_are_seated_again_once_unseen() -> void:
	_change(Way.STAND)
	assert_not_null(_restless._figure)
	assert_false(_rider().visible)
	assert_eq((_rider().get_node("Pick") as Area3D).collision_layer, 0, "nobody there to ask")
	_live(20.0)
	assert_eq(_restless.doing, Doing.CHANGED, "unseen, they wait")
	_look_at_bench(true)
	_live(3.0)
	assert_eq(_restless.doing, Doing.CHANGED, "and do not vanish in sight")
	_look_at_bench(false)
	_live(RestlessRider.UNSEEN_FOR + STEP * 2.0)
	assert_null(_restless._figure)
	assert_true(_rider().visible)
	assert_eq((_rider().get_node("Pick") as Area3D).collision_layer, CabinWalker.USABLE)


# The map or the dark over the screen: the bench is ahead, but nobody sees it.
func test_a_covered_screen_sees_nobody() -> void:
	_change(Way.STAND)
	_walker.covered = true
	_look_at_bench(true)
	_live(2.0)
	_walker.covered = false
	_look_at_bench(false)
	_live(RestlessRider.UNSEEN_FOR + STEP * 2.0)
	assert_eq(_restless.doing, Doing.CHANGED)


# As modelled, the arms are half open, and the shovel, the doll and the bouquet are
# where the hands of who sits hold them.
func test_on_their_feet_the_arms_are_down_and_nothing_floats() -> void:
	for id: StringName in [A, &"visitor.mother", &"visitor.bride"]:
		_begin([id])
		_change(Way.STAND)
		var bones := _restless._figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for mesh: MeshInstance3D in _restless._figure.find_children("*", "MeshInstance3D", true, false):
			assert_eq(mesh.layers & RefugeCamp.CAMP_LAYER, 0, "lit as the seated are")
			assert_ne(mesh.layers, 0)
		for side: String in ["L", "R"]:
			var elbow := bones.get_bone_global_pose(bones.find_bone("forearm." + side)).origin
			var shoulder := bones.get_bone_global_pose(bones.find_bone("upperarm." + side)).origin
			assert_gt((shoulder - elbow).normalized().y, 0.95, "%s, %s" % [id, side])
		for thing: String in ["leant", "held"]:
			if bones.find_bone(thing) >= 0:
				assert_lt(bones.get_bone_pose_scale(bones.find_bone(thing)).x, 0.01, "%s, %s" % [id, thing])


func test_the_lantern_in_hand_stops_short_of_who_stands() -> void:
	_change(Way.STAND)
	var carriage := _scares.get_parent()
	var cabin := carriage.get_node(^"Cabin") as Node3D
	var spot := cabin.to_local(_restless._spot())
	_walker.global_position = cabin.to_global(Vector3(spot.x, 0.0, 1.9))
	_look_at_bench(true)
	var wanted := cabin.to_global(Vector3(spot.x, 0.9, 3.0))
	var kept := cabin.to_local(carriage.call(&"_in_hand_room", wanted, Vector3.ZERO) as Vector3)
	assert_lt(kept.z, spot.z - RestlessRider.THICK)
	_restless.quiet()
	kept = cabin.to_local(carriage.call(&"_in_hand_room", wanted, Vector3.ZERO) as Vector3)
	assert_gt(kept.z, spot.z - RestlessRider.THICK, "seated again, they are farther")


func test_they_do_not_stand_on_top_of_the_player() -> void:
	_send(Way.STAND)
	_walker.global_position = _restless._spot() + Vector3(0.0, 0.0, -0.6)
	_look_at_bench(false)
	_live(RestlessRider.UNSEEN_FOR + STEP)
	assert_null(_restless._figure)
	assert_eq(_restless.way, Way.STARE, "but they stare")


func test_they_stare_and_let_go() -> void:
	_change(Way.STARE)
	_live(STEP)
	assert_eq(_rider().watched, _walker.eyes.global_position)
	_restless.quiet()
	assert_false(_rider().watched.is_finite())


func test_they_move_to_the_other_end_and_the_seat_left_is_free() -> void:
	var seat := _riders.seat_of(A)
	_change(Way.SEAT)
	var now := _riders.seat_of(A)
	assert_ne(now, seat)
	assert_eq(seat.collision_layer, CabinWalker.USABLE)
	assert_eq(now.collision_layer, 0)
	assert_almost_eq(_rider().global_position.x, now.global_position.x, 0.01)
	assert_eq(_restless.doing, Doing.NOTHING, "and stay there")


func test_with_the_bench_full_they_do_not_move_to_another_seat() -> void:
	_begin([A, B])
	var seats := [_riders.seat_of(A), _riders.seat_of(B)]
	_change(Way.SEAT)
	assert_eq([_riders.seat_of(A), _riders.seat_of(B)], seats)
	assert_ne(_restless.way, Way.SEAT)


# The scene in which he takes them (card #150) leads their eyes and shows them itself.
func test_a_scene_that_holds_them_finds_them_on_the_bench() -> void:
	_change(Way.STAND)
	_riders.hold(A)
	_rider().watched = Vector3.ONE
	_restless.advance(STEP, true)
	assert_null(_restless._figure)
	assert_true(_rider().visible)
	assert_eq(_rider().watched, Vector3.ONE)


func test_whoever_keeps_watch_is_left_alone() -> void:
	_change(Way.STARE)
	assert_true(Game.submit(AskLookout.new(A)))
	var road := _rider().watched
	_restless.advance(STEP, true)
	assert_eq(_restless.doing, Doing.NOTHING)
	assert_eq(_rider().watched, road, "their face stays on the road")
	assert_eq(_restless.able(), [] as Array[StringName])


func test_whoever_leaves_takes_it_with_them() -> void:
	_change(Way.STAND)
	Game.rules.state.visitors[A].place = VisitorInstance.LOST
	Game.state_changed.emit()
	_restless.advance(STEP, true)
	assert_null(_restless._figure)
	assert_eq(_riders.on_feet, &"")


# A human and an impostor do the same (docs/brainstorm.md).
func test_the_nature_changes_nothing() -> void:
	var seen := {}
	for nature: StringName in [VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR]:
		_begin([A, B])
		for id: StringName in [A, B]:
			Game.rules.state.visitors[id].nature = nature
		var drawn: Array = []
		for number: int in 12:
			var rng := RandomNumberGenerator.new()
			rng.seed = number
			_restless.send(rng)
			drawn.append([_restless._who, _restless.way])
			_restless.quiet()
		seen[drawn] = true
	assert_eq(seen.size(), 1)


func test_everyone_with_a_body_can_stand() -> void:
	for def: VisitorDef in Game.content.visitors():
		if BenchRiders.body_of(def.id) == null:
			continue
		_begin([def.id])
		_change(Way.STAND)
		assert_not_null(_restless._figure, def.id)
		assert_eq(_restless._figure.find_children("AccentCover", "MeshInstance3D", true, false).size(), _restless._figure.find_children("*", "MeshInstance3D", true, false).size() / 2, def.id)


# From the director: it comes only with someone aboard, and never right after itself.
func test_the_road_has_it_only_with_someone_aboard() -> void:
	assert_true(_scares._possible().has(Scares.RIDER))
	_begin([])
	assert_eq(_scares._possible(), [Scares.WINDOW, Scares.ROOF] as Array[StringName])


func test_the_director_sends_it_and_the_next_one_waits() -> void:
	_scares.planned = Scares.RIDER
	_scares._when = 0.0
	_look_at_bench(false)
	for step: int in 20:
		_scares.advance(STEP)
	assert_eq(_scares._last, Scares.RIDER)
	assert_almost_eq(_scares.rest, Scares.REST, 1.5)
	assert_false(_scares._breath.playing, "no breath is caught at what was not seen")


# Two frights at once spend each other.
func test_nothing_else_comes_while_they_were_not_found() -> void:
	_change(Way.STAND)
	_scares.rest = 0.0
	_scares.planned = Scares.WINDOW
	_scares._when = 0.0
	_scares.advance(STEP)
	assert_eq(_scares.window.doing, WindowSpy.Doing.NOTHING)
	_scares._road = _scares._lens_road
	_scares.view.periscope_up = true
	_scares.advance(STEP)
	assert_eq(_scares.lens.doing, LensFace.Doing.NOTHING)
	_scares.view.periscope_up = false
	_look_at_bench(true)
	for step: int in 6:
		_scares.advance(STEP)
	assert_almost_eq(_scares.rest, Scares.REST, 0.5, "the rest is counted from when they are found")


# With both cloths down nobody can come by a window: it is not what the road has.
func test_with_the_windows_covered_the_road_has_only_the_rider() -> void:
	assert_true(Game.submit(CoverWindow.new()))
	assert_true(_scares._possible().has(Scares.WINDOW), "one is open")
	assert_true(Game.submit(CoverWindow.new(true)))
	assert_eq(_scares._possible(), [Scares.ROOF, Scares.RIDER] as Array[StringName])


func test_someone_at_the_door_puts_it_off() -> void:
	_scares.nerves.advance(STEP)
	_look_at_bench(false)
	_send(Way.STAND)
	Game.rules.state.next_knock = Game.rules.state.time_of_day + 1
	Game.submit(PassTime.new(2))
	assert_ne(Game.rules.visitor_at_door(), &"")
	for step: int in 30:
		_scares.advance(STEP)
	assert_eq(_restless.doing, Doing.WAITING)


func test_a_road_s_end_undoes_what_nobody_saw() -> void:
	_change(Way.STAND)
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_scares.advance(STEP)
	assert_eq(_restless.doing, Doing.NOTHING)
	assert_true(_rider().visible)


func test_the_road_s_end_calls_off_what_has_not_happened() -> void:
	_look_at_bench(true)
	_send(Way.STAND)
	Game.submit(PassTime.new(Game.rules.state.road_left))
	_scares.advance(STEP)
	assert_eq(_restless.doing, Doing.NOTHING)


func _begin(aboard: Array[StringName]) -> void:
	if _scares != null and is_instance_valid(_scares):
		_scares.get_parent().free()
	Game.content = ContentDB.load_dir()
	Game.start_run(SEED)
	for id: StringName in aboard:
		Game.rules.state.visitors[id].place = VisitorInstance.INSIDE
		assert_true(Game.submit(ChooseTraveller.new(id, VisitorInstance.INSIDE)))
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	for road_id: StringName in Game.rules.known_roads(&"region.feira"):
		if Game.submit(TravelRoad.new(road_id)):
			break
	assert_true(Game.rules.on_road())
	Game.rules.state.next_knock = -1
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	var carriage := (load(CARRIAGE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	_scares = carriage.get_node("Scares") as Scares
	_scares.set_process(false)
	_scares.nerves.set_process(false)
	_riders = _scares.riders
	_walker = _scares.walker
	_walker.set_process(false)
	_restless = _scares.restless
	_scares.advance(0.0)


func _send(way: Way) -> void:
	_restless.send(RandomNumberGenerator.new())
	_restless.way = way


func _change(way: Way) -> void:
	_look_at_bench(false)
	_send(way)
	_live(RestlessRider.UNSEEN_FOR + STEP)
	assert_ne(_restless.doing, Doing.WAITING)


func _live(seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		_restless.advance(STEP, true)


func _rider() -> SeatedRider:
	return _riders.rider_of(A)


func _look_at_bench(at_it: bool) -> void:
	_walker.angles = Vector2(-0.1, PI if at_it else 0.0)
	_walker.place_eyes(0.0)
