# The map as a thing of the cabin and the ropes as all that moves the carriage (card #170;
# game/carriage/map_on_nail.gd, posts.gd, game/map/departure.gd): taken from the nail and
# hung back, and a whole run without ever opening it. On the real content, in the main scene.
# Left out on purpose: what is written on it (test_map_scene.gd), what setting out asks
# (test_who_goes.gd), and how it looks, judged in captures.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 11
const FEIRA := &"region.feira"

var _main: Node
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


# Put back connected, as in test_map_scene.gd.
func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.start_run(SEED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false
	await wait_physics_frames(2)


# The end of a run pauses the tree (game/refuge/morning.gd), and the next file would wait
# for ever (card #219).
func after_each() -> void:
	get_tree().paused = false


func test_the_sight_takes_it_from_the_nail_and_the_same_key_hangs_it_back() -> void:
	var nail := _cabin().get_node("MapOnNail") as MapOnNail
	var walker := _posts().walker
	walker.global_position = Vector3(-0.35, 0.0, -0.1)
	var at := nail.global_position - (walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	walker.place_eyes(1.0)
	await wait_physics_frames(2)
	assert_eq(walker.aimed(), nail.get_node("Pick"), "the sight misses the map")
	assert_eq(_posts().verb_of(walker.aimed()), "ui.use.take_map")
	_press(&"interact")
	assert_true(_map().visible, "one press does not take it")
	assert_true(nail.taken)
	assert_false((nail.get_node("Sheet") as Node3D).visible, "it is in the hands and on the nail")
	_press(&"interact")
	assert_false(_map().visible)
	assert_true((nail.get_node("Sheet") as Node3D).visible)


# Under half a second each way, or nobody takes it (card #170).
func test_taking_it_is_quick() -> void:
	assert_lt(MapSheet.RAISE_SECONDS, 0.5)


func test_time_goes_on_while_it_is_read() -> void:
	Game.submit(EnterRegion.new(FEIRA))
	_map().show()
	var before := Game.rules.state.time_of_day
	await wait_seconds(0.4)
	assert_gt(Game.rules.state.time_of_day, before)


# Three expeditions and the curtain, by the ropes, the playbill and the hatch, with the map
# never taken: with the three pieces the theater is as far as the carriage goes (card #179).
func test_a_run_ends_without_the_map() -> void:
	_map().visibility_changed.connect(func() -> void: assert_false(_map().visible, "the map came up"))
	var pulls := 0
	while not Game.rules.show_holds_the_carriage() and pulls < 60:
		pulls += 1
		_pay_the_hunger()
		if Game.rules.can_graft():
			Game.submit(ChooseGraft.new(ChooseGraft.OPTIONS[0]))
		_let_everyone_go()
		_take_the_pieces()
		if Game.rules.show_holds_the_carriage():
			break
		var rope := _rope(pulls % 2 == 0)
		assert_true(_posts().can_use(rope), "pull %d: the rope is dead at %s" % [pulls, Game.rules.carriage_node()])
		assert_ne(_posts().verb_of(rope), "")
		_posts().use(rope)
		_rest_the_ropes()
		if Game.rules.on_road():
			Ride.arrive(Game)
			Game.rules.state.pursuit = Pursuit.new()
	assert_true(Game.rules.show_holds_the_carriage(), "stuck after %d pulls" % pulls)
	assert_eq(Game.rules.expeditions_left(), 0, "the last expedition")
	_let_everyone_go()
	var bill := _cabin().get_node("Playbill/Pick") as Area3D
	for piece: StringName in RunRules.STAGE_ORDER:
		assert_true(_posts().use(bill), "%s" % piece)
	assert_true(_posts().enter(RunState.POST_HATCH))
	Game.submit(LowerCurtain.new(Game.content.balance().curtain_teeth))
	assert_true(Game.rules.run_ended())


# Only a run saved before the theater held the carriage comes back without its pieces: the
# rope still ends it.
func test_the_rope_asks_for_the_last_night_of_an_old_run() -> void:
	for trip: int in Game.rules.expeditions_left():
		Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
		Game.rules.state.facts.record(FactTypes.CARRIAGE_ATE, 1, {"expedition": str(trip + 1), "find": "find.food", "visitor": ""})
		Game.rules.state.facts.record(FactTypes.REFUGE_RETURNED, 1)
	assert_true(Game.rules.can_spend_last_night())
	_rest_the_ropes()
	assert_eq(_posts().verb_of(_rope(true)), "ui.map.last_night")
	_posts().use(_rope(true))
	assert_true(_posts().covered, "the cabin still answers under the question")
	# The guard counts real time, which a slow frame puts behind the tree's timers.
	var until := Time.get_ticks_msec() + int(Departure.GUARD_SECONDS * 1000.0) + 50
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	_press(&"interact")
	assert_true(Game.rules.run_ended())


# With a piece to take, the rope answers and says why the carriage stands (card #171).
func test_the_rope_says_a_piece_holds_the_carriage() -> void:
	for trip: int in 2:
		Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	Game.submit(EnterRegion.new(FEIRA))
	Ride.take(Game, &"road.feira.to_wreck")
	_let_everyone_go()
	_rest_the_ropes()
	assert_true(Game.rules.piece_holds_the_carriage())
	assert_true(_posts().can_use(_rope(true)))
	assert_true(_posts().use(_rope(true)))
	assert_false(Game.rules.on_road())
	assert_eq((_main.get_node("Interface/JourneyCaption") as Label).text, "ui.map.piece_holds")


# The second press of a quick double one, at each end where a road or the refuge would be
# taken unseen (card #170).
func test_a_double_pull_takes_one_step() -> void:
	_let_everyone_go()
	assert_true(_posts().use(_rope(true)))
	assert_eq(Game.rules.current_region(), FEIRA)
	assert_false(_posts().use(_rope(true)), "a road taken by the press that set out")
	assert_false(Game.rules.on_road())
	_rest_the_ropes()
	assert_true(_posts().use(_rope(true)))
	assert_true(Game.rules.on_road())


# Pressed twice, the plank leaves the rope behind it in the sight.
func test_the_press_after_the_refuge_or_the_region_is_not_the_ropes() -> void:
	_let_everyone_go()
	Game.submit(EnterRegion.new(FEIRA))
	assert_false(_posts().use(_rope(true)))
	assert_false(Game.rules.on_road())
	_rest_the_ropes()
	Game.fact_recorded.emit(Fact.new(FactTypes.REFUGE_RETURNED, 1, {}))
	assert_false(_posts().use(_rope(true)), "the way back pressed twice")
	_rest_the_ropes()
	assert_true(_posts().use(_rope(true)))


func test_the_ropes_answer_only_from_inside() -> void:
	_let_everyone_go()
	assert_true(_posts().can_use(_rope(true)))
	_posts().walker.position.z = -3.0
	assert_true(_posts().walker.outside(), "nothing to compare with")
	assert_false(_posts().can_use(_rope(true)))


# What the rope brings up holds a choice for the whole run.
func test_a_double_pull_does_not_choose_the_graft() -> void:
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
	Game.rules.state.facts.record(FactTypes.CARRIAGE_ATE, 1, {"expedition": "1"})
	assert_true(Game.rules.can_graft())
	var offer := _main.get_node("Interface/Hunger") as HungerScreen
	offer.offer_grafts()
	var first := offer._rows.get_child(1) as Button
	first.pressed.emit()
	assert_true(offer.visible, "chosen by the press that opened it")
	offer._opened_at = -1000
	first.pressed.emit()
	assert_false(offer.visible)


# Tugged because nothing moves, it says why once, and no more once the carriage goes.
func test_the_reason_is_not_told_once_for_each_pull() -> void:
	var caption := _main.get_node("Interface/JourneyCaption") as JourneyCaption
	for pull: int in 4:
		caption.tell_held()
	assert_eq(caption._waiting.size(), 0)
	caption._waiting.append(JourneyCaption.HELD_KEY)
	Game.submit(EnterRegion.new(FEIRA))
	Game.submit(TravelRoad.new(Game.rules.way_by(true)))
	assert_false(caption._waiting.has(JourneyCaption.HELD_KEY))
	assert_lte(caption._left, JourneyCaption.FADE_SECONDS, "it stands still, told on the road")


func _rest_the_ropes() -> void:
	_posts().set(&"_ropes_since", -10000)


func _pay_the_hunger() -> void:
	if Game.rules.hunger != null:
		if Game.rules.meals().is_empty():
			Game.rules.state.cargo.append({"find": "find.food", "stop": "stop.feira.camp", "owner": ""})
		Game.submit(FeedCarriage.new(Game.rules.hunger.args["expedition"], Game.rules.meals()[0], true))
		assert_null(Game.rules.hunger, "the carriage is still hungry")


func _let_everyone_go() -> void:
	for turn: int in 8:
		if Game.rules.visitor_at_door() == &"":
			return
		Game.submit(IgnoreVisitor.new(Game.rules.visitor_at_door()))


func _take_the_pieces() -> void:
	if Game.rules.piece_holds_the_carriage():
		for entry: StopFindDef in Game.rules._finds_here():
			if entry.find.show_piece != &"":
				Game.rules._collect_find(Game.rules.current_stop(), entry.find.id)


func _rope(left: bool) -> Area3D:
	return _cabin().get_node("LeftRope/Pick" if left else "RightRope/Pick") as Area3D


func _cabin() -> Node3D:
	return _main.get_node("WorldView/World/Carriage/Cabin")


func _posts() -> CabinPosts:
	return _main.get_node("Posts")


func _map() -> Control:
	return _main.get_node("Interface/Map")


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event, true)
