# Who sits round the refuge's fire and what they say (card #133,
# game/refuge/fire_circle.gd and fire_talk.gd): the recruits with a model, on a
# log each, only at the refuge; their log is talked to instead of sat on; their
# lines come in turn, spelled, with their name, and change no rule.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261222
const A := &"visitor.a"
const B := &"visitor.b"
const BODILESS := &"visitor.c"
const LINES := 3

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
	var defs := ContentFixture.region()
	var real := ContentDB.load_dir().visitor(&"visitor.lamplighter")
	for id: StringName in [A, B, BODILESS]:
		var visitor := ContentFixture.visitor(id, 0.0)
		if id != BODILESS:
			visitor.body = real.body
			visitor.voice = real.voice
		for index: int in LINES:
			visitor.fire_lines.append("%s.fire.%d" % [id, index])
		defs.append(visitor)
	Game.content = ContentFixture.db(defs)
	Game.start_run(SEED)
	for id: StringName in [A, B, BODILESS]:
		_visitor(id).place = VisitorInstance.AWAY
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(_main)
	_posts().drives_mouse = false


# --- Who sits there ---


func test_only_the_recruited_sit_at_the_fire() -> void:
	assert_eq(_circle().shown(), [])
	_place(A, VisitorInstance.INSIDE)
	_place(B, VisitorInstance.ON_STEP)
	assert_eq(_circle().shown(), [A, B])
	assert_ne(_circle().seat_of(A), _circle().seat_of(B))
	_place(A, VisitorInstance.LOST)
	assert_eq(_circle().shown(), [B], "whoever was lost still sits there")


func test_nobody_sits_there_on_the_road() -> void:
	_place(A, VisitorInstance.INSIDE)
	Game.rules.state.region = ContentFixture.REGION
	Game.state_changed.emit()
	assert_eq(_circle().shown(), [])
	Game.rules.state.region = &""
	Game.state_changed.emit()
	assert_eq(_circle().shown(), [A])


# Sent inside before the carriage leaves, they are on the bench already
# (game/carriage/bench_riders.gd): one body, one place.
func test_whoever_already_took_the_bench_is_not_at_the_fire_too() -> void:
	_place(A, VisitorInstance.INSIDE)
	assert_eq(_circle().shown(), [A])
	assert_true(Game.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_not_null((_posts().carriage.get_node("BenchRiders") as BenchRiders).seat_of(A))
	assert_eq(_circle().shown(), [])


func test_whoever_has_no_model_leaves_the_log_free() -> void:
	_place(BODILESS, VisitorInstance.INSIDE)
	assert_eq(_circle().shown(), [])
	for seat: Node in _camp().find_children("LogSeat*", "Area3D", true, false):
		assert_eq(StringName(seat.get_meta(&"use")), CabinPosts.LOG_SEAT)


func test_a_log_always_stays_for_the_player() -> void:
	for id: StringName in [A, B, BODILESS]:
		Game.content.visitor(id).body = Game.content.visitor(A).body
		_place(id, VisitorInstance.INSIDE)
	assert_eq(_circle().shown().size(), 3)
	var free := _camp().find_children("LogSeat*", "Area3D", true, false).filter(func(seat: Node) -> bool: return StringName(seat.get_meta(&"use")) == CabinPosts.LOG_SEAT)
	assert_eq(free.size(), 1)
	assert_false(_circle().seats.has(free[0]), "the player's own log can be taken")


# The fire and the moon light only the camp's layer: without it whoever sits
# there would be a black shape beside the flames.
func test_the_fire_lights_whoever_sits_by_it() -> void:
	_place(A, VisitorInstance.INSIDE)
	var lit := 0
	for mesh: MeshInstance3D in _circle().rider_of(A).find_children("*", "MeshInstance3D", true, false):
		if mesh.name == &"AccentCover":
			assert_eq(mesh.layers, WorldView.ACCENT_LAYER, "the red's cover is seen")
			continue
		lit += 1
		assert_ne(mesh.layers & RefugeCamp.CAMP_LAYER, 0)
	assert_gt(lit, 0)


# REGRESSÃO — Matheus, 22/12: the model was lowered to the log and its boots went
# into the ground.
func test_their_feet_are_on_the_ground() -> void:
	for id: StringName in [A, B]:
		_place(id, VisitorInstance.INSIDE)
		var rider := _circle().rider_of(id)
		for side: float in [-0.12, 0.12]:
			var foot := _camp().to_local(rider.to_global(Vector3(side, 0.0, -0.5)))
			var ground := _camp().height_at(foot.x, foot.z)
			assert_between(foot.y - ground, -0.01, 0.02, "%s at %.2f" % [id, side])


# --- Talking to them ---


func test_the_sight_finds_who_sits_there_and_talks_instead_of_sitting() -> void:
	_place(A, VisitorInstance.INSIDE)
	await wait_physics_frames(2)
	var seat := _circle().seat_of(A)
	var walker := _posts().walker
	walker.global_position = seat.global_position - seat.global_basis.z * 1.0
	walker.place_eyes(1.0)
	var way := seat.global_position + Vector3.UP * 0.9 - walker.eyes.global_position
	walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	walker.place_eyes(1.0)
	await wait_physics_frames(1)
	assert_eq(walker.aimed(), seat)
	assert_eq(_posts().verb_of(seat), "ui.use.talk")
	assert_true(_posts().use(seat))
	assert_false(walker.seated, "sat on their lap")
	assert_true(_talk().visible)


# REGRESSÃO — review of #133: the lap's own body stood in front of the pick, so
# the sight on the hands or the legs found nobody.
func test_the_sight_finds_them_by_the_lap_and_the_legs_too() -> void:
	_place(A, VisitorInstance.INSIDE)
	await wait_physics_frames(2)
	var seat := _circle().seat_of(A)
	var walker := _posts().walker
	for ahead: float in [0.8, 1.0]:
		for height: float in [0.4, 0.6, 0.75, 0.9, 1.1]:
			walker.global_position = seat.global_position - seat.global_basis.z * ahead
			walker.place_eyes(1.0)
			var way := seat.global_transform * Vector3(0.0, height, -0.3) - walker.eyes.global_position
			walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
			walker.place_eyes(1.0)
			assert_eq(walker.aimed(), seat, "from %.1f m, at %.2f m high" % [ahead, height])


func test_whoever_has_nothing_to_say_is_not_offered_a_talk() -> void:
	Game.content.visitor(A).fire_lines.clear()
	_place(A, VisitorInstance.INSIDE)
	assert_false(_posts().can_use(_circle().seat_of(A)))


func test_the_log_is_a_seat_again_once_they_leave() -> void:
	_place(A, VisitorInstance.INSIDE)
	var seat := _circle().seat_of(A)
	_place(A, VisitorInstance.LOST)
	assert_eq(_posts().verb_of(seat), "ui.use.sit_log")
	assert_almost_eq(((seat.get_node("Pick") as CollisionShape3D).shape as BoxShape3D).size.y, 0.5, 0.001, "the sight still finds a body there")


func test_their_lines_come_in_turn_and_start_over() -> void:
	_place(A, VisitorInstance.INSIDE)
	for turn: int in LINES + 1:
		_say(A)
		assert_eq(_line().text, "%s.fire.%d" % [A, turn % LINES])
		assert_eq((_talk().get_node("Who") as Label).text, Game.content.visitor(A).name_key)
		_talk().advance(1.0)


# Card #130: the rumor first at each return, then the lines go on from where they
# were, and the rumor once more after them all, for whoever missed it.
func test_the_rumor_comes_first_at_each_return() -> void:
	ContentFixture.with_rumors(Game.content.visitor(B))
	Game.content.balance().expeditions = 9
	Game.rules.state.facts.record(FactTypes.REFUGE_RETURNED, 1)
	_visitor(A).nature = VisitorInstance.HUMAN
	_place(A, VisitorInstance.INSIDE)
	var heard: Array[String] = []
	for turn: int in LINES + 2:
		heard.append(_hear(A))
	assert_eq(heard, ["visitor.b.quirk", "visitor.a.fire.0", "visitor.a.fire.1", "visitor.a.fire.2", "visitor.b.quirk"] as Array[String])
	assert_eq(_hear(A), "visitor.a.fire.0")
	_out_and_back()
	assert_eq(_hear(A), "visitor.b.sore")
	assert_eq(_hear(A), "visitor.a.fire.1", "the lines started over")
	# One return without a word, and the next rumor is the last one heard again.
	_out_and_back()
	_out_and_back()
	assert_eq(_hear(A), "visitor.b.sore", "a return without its rumor")


# Card #196: what the impostor who does not know has to ask is heard at the next talk, and
# not when the turn of the lines comes round to it.
func test_with_something_new_to_say_the_lines_start_over() -> void:
	Game.content.balance().expeditions = 1
	_place(A, VisitorInstance.INSIDE)
	Game.rules.state.facts.record(FactTypes.IMPOSTOR_UNAWARE, 1, {"visitor": A})
	assert_eq(_hear(A), RunRules.NOTICES_KEYS[0])
	assert_eq(_hear(A), RunRules.NOTICES_KEYS[1])
	assert_eq(_hear(A), "visitor.a.fire.0")
	Game.content.balance().expeditions = 0
	assert_eq(_hear(A), RunRules.ASKS_KEY)


func test_a_press_in_the_middle_of_a_line_completes_it() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	_talk().advance(0.05)
	assert_lt(_line().visible_ratio, 1.0)
	_say(A)
	assert_eq(_line().text, "%s.fire.0" % A)
	assert_eq(_line().visible_ratio, 1.0)


func test_a_new_run_starts_the_talk_over() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	_talk().advance(1.0)
	Game.start_run(SEED + 1)
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	assert_eq(_line().text, "%s.fire.0" % A)


func test_the_line_fades_by_itself() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	_talk().advance(FireTalk.SHOWN_SECONDS)
	assert_true(_talk().visible)
	_talk().advance(FireTalk.SHOWN_SECONDS)
	assert_false(_talk().visible)


func test_the_line_does_not_ride_off_with_the_carriage() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	Game.rules.state.region = ContentFixture.REGION
	Game.state_changed.emit()
	assert_false(_talk().visible)


# REGRESSÃO — review of #133: the line was drawn over the open map, still
# murmuring.
func test_the_line_does_not_stay_over_the_map() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	_posts().covered = true
	_talk().advance(0.1)
	assert_false(_talk().visible)
	var voice := _talk().find_children("*", "AudioStreamPlayer", true, false)[0] as FireTalk.Voice
	# The murmur goes in a short fade (visitor_voice.gd, hush).
	voice.advance(0.5)
	assert_false(voice.playing)


# Looking away at the first word, they would seem to talk to the fire.
func test_whoever_talks_looks_at_the_player() -> void:
	_place(A, VisitorInstance.INSIDE)
	var rider := _circle().rider_of(A)
	rider.looks_at_player = false
	# About to look elsewhere by itself.
	rider.set(&"_until_change", 0.05)
	_say(A)
	for step: int in 20:
		rider.advance(0.1)
		assert_true(rider.looks_at_player)


# Out here no door muffles the voice.
func test_the_voice_does_not_go_through_the_door() -> void:
	_place(A, VisitorInstance.INSIDE)
	_say(A)
	var voice := _talk().find_children("*", "AudioStreamPlayer", true, false)[0] as AudioStreamPlayer
	assert_true(voice.playing)
	var bus := AudioServer.get_bus_index(voice.bus)
	while bus > 0:
		assert_ne(AudioServer.get_bus_name(bus), "Door")
		bus = AudioServer.get_bus_index(AudioServer.get_bus_send(bus))


func test_talking_records_nothing() -> void:
	_place(A, VisitorInstance.INSIDE)
	var facts := Game.rules.state.facts.size()
	_say(A)
	assert_eq(Game.rules.state.facts.size(), facts)


func _out_and_back() -> void:
	Game.rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": ContentFixture.REGION})
	Game.rules.state.facts.record(FactTypes.REFUGE_RETURNED, 1)


func _hear(visitor_id: StringName) -> String:
	_say(visitor_id)
	var text := _line().text
	_talk().advance(1.0)
	return text


func _say(visitor_id: StringName) -> void:
	assert_true(_posts().use(_circle().seat_of(visitor_id)))


func _place(visitor_id: StringName, place: StringName) -> void:
	_visitor(visitor_id).place = place
	Game.state_changed.emit()


func _visitor(visitor_id: StringName) -> VisitorInstance:
	return Game.rules.state.visitors[visitor_id]


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


func _camp() -> RefugeCamp:
	return _posts().carriage.get_node("Camp") as RefugeCamp


func _circle() -> FireCircle:
	return _camp().circle


func _talk() -> FireTalk:
	return _main.get_node("Interface/FireTalk") as FireTalk


func _line() -> Label:
	return _talk().get_node("Line") as Label
