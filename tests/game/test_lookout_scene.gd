# Asking whoever rides on the bench to watch the road, and what they tell (card
# #162; docs/hud.md): by the real input, with the whole screen and the game's own
# catalog, since the words are part of it. The rules are in
# tests/core/test_lookout_rules.gd. Game's catalog and run are put back.
# Left out on purpose: how the turned head looks, seen in captures.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261228
const FRAME := 1.0 / 30.0
const A := &"visitor.gravedigger"
const B := &"visitor.masked_boy"

var _main: Node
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
	Game.content = ContentDB.load_dir()
	Game.start_run(SEED)
	for id: StringName in [A, B]:
		Game.rules.state.visitors[id].place = VisitorInstance.INSIDE
		assert_true(Game.submit(ChooseTraveller.new(id, VisitorInstance.INSIDE)))
	assert_true(Game.submit(EnterRegion.new(&"region.feira")))
	Game.rules.state.next_lightning = RunState.NO_LIGHTNING
	_open_main()


func test_the_sight_on_a_rider_asks_and_then_relieves_them() -> void:
	await _aim_at(A)
	assert_true(_posts().can_use(_walker().aimed()))
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.lookout")
	_press(&"interact")
	assert_eq(Game.rules.lookout(), A)
	assert_eq(_caption().text, _said(A, "line.gravedigger.lookout.answer"))
	assert_eq(_posts().verb_of(_walker().aimed()), "ui.use.dismiss_lookout")
	_press(&"interact")
	assert_eq(Game.rules.lookout(), &"")


# REGRESSÃO — review of #133, the same here: the lap's body stands before the pick.
func test_the_sight_finds_a_rider_from_the_face_to_the_legs() -> void:
	for height: float in [0.35, 0.6, 0.8, 1.1]:
		await _aim_at(A, height)
		var found := _walker().aimed()
		assert_not_null(found, "nothing at %.2f" % height)
		if found != null:
			assert_eq(StringName(found.get_meta(&"visitor", &"")), A, "at %.2f" % height)


func test_a_player_on_the_bench_asks_whoever_sits_beside() -> void:
	var pick := _pick(A)
	_walker().seated = true
	assert_true(_posts().can_use(pick))
	_walker().seated = false


func test_nobody_is_asked_with_someone_at_the_door() -> void:
	Game.rules.state.visitors[&"visitor.mother"].knock_again()
	Game.state_changed.emit()
	assert_false(_posts().can_use(_pick(A)))
	assert_false(_posts().use(_pick(A)))


# The eyes on the road are how the player sees who watches, with no sound at all.
func test_whoever_watches_faces_the_door_and_only_they() -> void:
	Game.submit(AskLookout.new(A))
	assert_true(_riders().rider_of(A).watched.is_finite())
	assert_false(_riders().rider_of(B).watched.is_finite())
	Game.submit(AskLookout.new(B))
	assert_false(_riders().rider_of(A).watched.is_finite())
	assert_true(_riders().rider_of(B).watched.is_finite())
	Game.submit(DismissLookout.new())
	assert_false(_riders().rider_of(B).watched.is_finite())


func test_each_sight_has_its_words() -> void:
	for sight: StringName in Lookout.SIGHTS:
		_tell(A, sight)
		assert_true(_caption().visible)
		assert_eq(_caption().text, _said(A, "line.gravedigger.lookout.%s" % sight))
		assert_eq(_caption()._bench_voice.bus, &"Interior")
		_caption().wear(10.0)
		assert_false(_caption().visible)


func test_the_word_is_read_over_the_map_and_takes_the_place_of_an_aside() -> void:
	_caption()._say(Game.content.visitor(B), "line.masked_boy.bench")
	_tell(A, Lookout.SOMEONE)
	assert_eq(_caption().text, _said(A, "line.gravedigger.lookout.someone"))
	_caption().step_aside(true)
	assert_true(_caption().visible, "the map silenced the watch")
	_caption().step_aside(false)
	Game.fact_recorded.emit(Fact.new(FactTypes.ROAD_TAKEN, 1, {}))
	assert_true(_caption().visible, "setting off silenced the watch")


func test_the_word_waits_for_a_caption_and_gives_way_for_good_to_danger() -> void:
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_FELL, 1, {"visitor": B}))
	_tell(A, Lookout.NOBODY)
	assert_eq(_caption().text, JourneyCaption.SCREAM_KEY)
	_caption().wear(10.0)
	assert_eq(_caption().text, _said(A, "line.gravedigger.lookout.nobody"))
	for type: StringName in [FactTypes.VISITOR_KNOCKED, FactTypes.RINGMASTER_REACHED]:
		_tell(A, Lookout.NOBODY)
		Game.fact_recorded.emit(Fact.new(type, 1, {"visitor": B}))
		assert_false(_caption().visible, type)
		assert_false(_caption()._bench_voice.murmuring() and _caption()._speaking, type)
		# Nor what was still to be said.
		_caption()._show(JourneyCaption.PAPER_KEY)
		_tell(A, Lookout.NOBODY)
		Game.fact_recorded.emit(Fact.new(type, 1, {"visitor": B}))
		_caption().wear(10.0)
		assert_false(_caption().visible, "%s: told after it" % type)


# REGRESSÃO — checklist of #162: relieved with a word still to say, they said it.
func test_whoever_is_relieved_says_nothing_more() -> void:
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_FELL, 1, {"visitor": B}))
	_tell(A, Lookout.NOBODY)
	assert_true(Game.submit(DismissLookout.new()))
	_caption().wear(10.0)
	assert_false(_caption().visible)


# REGRESSÃO — review of #162: the oil an impostor takes is not told, and a word cut
# short as the carriage arrives told it.
func test_a_theft_of_oil_does_not_cut_the_word_short() -> void:
	_tell(A, Lookout.NOBODY)
	Game.fact_recorded.emit(Fact.new(FactTypes.OIL_TAKEN, 1, {"visitor": B}))
	assert_eq(_caption().text, _said(A, "line.gravedigger.lookout.nobody"))
	assert_true(_caption().visible)


# REGRESSÃO — review of #162: a knock over the word left the paper waiting for the
# next caption, on another road.
func test_the_paper_that_waited_for_a_word_is_told_after_a_knock_or_never() -> void:
	for way_out: StringName in [FactTypes.VISITOR_KNOCKED, FactTypes.ROAD_TAKEN, FactTypes.REFUGE_RETURNED]:
		_tell(A, Lookout.NOBODY)
		_caption()._on_find_blew_in(Vector3.ZERO)
		Game.fact_recorded.emit(Fact.new(way_out, 1, {"visitor": B}))
		if way_out == FactTypes.ROAD_TAKEN:
			_caption().wear(10.0)
		_caption().wear(FRAME)
		var told := _caption().visible and _caption().text == JourneyCaption.PAPER_KEY
		assert_eq(told, way_out == FactTypes.VISITOR_KNOCKED, way_out)
		_caption().wear(10.0)
		_caption().wear(FRAME)
		assert_false(_caption().visible, way_out)


func test_a_loaded_run_shows_who_watches_and_says_nothing_again() -> void:
	Game.submit(AskLookout.new(A))
	Game.submit(PassTime.new(200))
	var back := RunSave.from_text(RunSave.to_text(Game.rules.state))
	_main.free()
	Game.start_run(SEED)
	Game.rules.state_changed.disconnect(Game.state_changed.emit)
	Game.rules.fact_recorded.disconnect(Game.fact_recorded.emit)
	Game.rules = RunRules.new(Game.content, back)
	Game.rules.state_changed.connect(Game.state_changed.emit)
	Game.rules.fact_recorded.connect(Game.fact_recorded.emit)
	_open_main()
	assert_eq(Game.rules.lookout(), A)
	assert_true(_riders().rider_of(A).watched.is_finite())
	_caption().wear(5.0)
	assert_false(_caption().visible)


func test_every_visitor_has_the_words_of_the_watch() -> void:
	_caption().step_aside(true)
	for lang: String in ["pt_BR", "en"]:
		var translation := load("res://i18n/%s.po" % lang) as Translation
		for visitor: VisitorDef in Game.content.visitors():
			assert_true(visitor.can_keep_watch(), visitor.id)
			for key: String in visitor.lookout_keys():
				assert_ne(String(translation.get_message(key)), "", "%s in %s" % [key, lang])
				_caption().text = "%s — %s" % [translation.get_message(visitor.name_key), translation.get_message(key)]
				assert_eq(_caption().get_line_count(), 1, "%s in %s falls on the map" % [key, lang])


# --- Helpers ---


func _open_main() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false
	# Time is the tests' to pass.
	for path: String in ["Clock", "Interface/JourneyCaption"]:
		(_main.get_node(path) as Node).process_mode = Node.PROCESS_MODE_DISABLED
	assert_eq(_riders().shown().size(), 2)


func _tell(visitor_id: StringName, sight: StringName) -> void:
	Game.rules.state.lookout.post(visitor_id, 100)
	Game.fact_recorded.emit(Fact.new(FactTypes.LOOKOUT_TOLD, 1, {"visitor": visitor_id, "sight": sight}))


func _said(visitor_id: StringName, key: String) -> String:
	return "%s — %s" % [tr(Game.content.visitor(visitor_id).name_key), tr(key)]


func _aim_at(visitor_id: StringName, height := 0.9) -> void:
	var rider := _riders().rider_of(visitor_id)
	_walker().global_position = rider.global_transform * Vector3(0.0, 0.0, -1.0)
	_walker().global_position.y = 0.0
	_walker().place_eyes(1.0)
	var way := rider.global_transform * Vector3(0.0, height, -0.2) - _walker().eyes.global_position
	_walker().angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	_walker().place_eyes(1.0)
	await wait_physics_frames(2)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func _pick(visitor_id: StringName) -> Area3D:
	return _riders().rider_of(visitor_id).get_node("Pick") as Area3D


func _riders() -> BenchRiders:
	return _posts().carriage.get_node("BenchRiders") as BenchRiders


func _walker() -> CabinWalker:
	return _posts().walker


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _caption() -> JourneyCaption:
	return _main.get_node("Interface/JourneyCaption") as JourneyCaption
