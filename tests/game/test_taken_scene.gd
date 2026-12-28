# The scene of the one taken (card #150): its beats in order, the seat emptied
# only in the dark, and everything it borrows (the door, the flame, the player's
# eyes and feet) given back at the end.
# Driven through the Game autoload; its catalog and run are put back after.
# Left out on purpose: how it looks and how its pauses feel, which the two judge
# watching game/carriage/taken_preview.tscn.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const SEED := 20261222
const FRAME := 1.0 / 30.0
const A := &"visitor.a"
const B := &"visitor.b"
const WAY_IN := 60.0
const HERE := Vector3(0.0, 0.0, 0.25)

var _saved_content: ContentDB
var _saved_rules: RunRules
var _carriage: Node3D
var _taken: TakenScene
var _riders: BenchRiders
var _walker: CabinWalker
var _light: OmniLight3D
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
	var defs := ContentFixture.region()
	for id: StringName in [A, B]:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.portrait = ContentFixture.portrait(StringName("portrait.%s" % id))
		visitor.body = BodyDef.new()
		visitor.body.model = load("res://assets/graphics/visitors/lamplighter.glb")
		visitor.body.albedo = load("res://assets/graphics/visitors/lamplighter_albedo.png")
		visitor.body.eyes_closed = load("res://assets/graphics/visitors/lamplighter_eyes_closed.png")
		defs.append_array([visitor, visitor.portrait])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(SEED)
	assert_true(Game.submit(EnterRegion.new(Game.content.regions()[0].id)))
	Game.rules.state.visitors[A].knock_again()
	Game.state_changed.emit()
	_carriage = (load(CARRIAGE) as PackedScene).instantiate() as Node3D
	add_child_autofree(_carriage)
	_carriage.set_process(false)
	_taken = _carriage.get_node("TakenScene") as TakenScene
	_taken.set_process(false)
	_riders = _carriage.get_node("BenchRiders") as BenchRiders
	_walker = _carriage.get_node("Walker") as CabinWalker
	# What the scene does to the light, not how the flame flickers (card #206).
	_carriage.set(&"_flicker", StillFlame.new())
	_light = _carriage.get_node("%LanternLight") as OmniLight3D
	_heard = []
	(_carriage.get_node("Sounds") as GameSounds).played.connect(func(sound: StringName) -> void: _heard.append(sound))
	_walker.global_position = HERE
	_walker.angles = Vector2.ZERO
	_walker.place_eyes(0.0)
	assert_true(Game.submit(OpenDoor.new(A)))
	_riders._process(WAY_IN)
	assert_eq(_riders.shown(), [A])
	_carriage._process(WAY_IN)


func test_the_door_opens_the_arm_comes_and_the_light_goes_in_that_order() -> void:
	_take()
	_play_until(TakenScene.DOOR_OPENS - 0.1)
	assert_eq(_carriage.door_swing(), 0.0, "open before its beat")
	assert_false(_taken.arm_shown())
	_play_until(TakenScene.DOOR_OPENS + 0.1)
	assert_gt(_carriage.door_swing(), 1.5, "the door did not open")
	assert_false(_taken.arm_shown())
	_play_until(TakenScene.ARM_COMES + 0.1)
	assert_true(_taken.arm_shown())
	assert_gt(_light.light_energy, 0.0)
	_play_until(TakenScene.DARK + 0.1)
	assert_eq(_light.light_energy, 0.0, "still lit")
	assert_false(_taken.arm_shown())
	assert_eq(_carriage.door_swing(), 0.0, "the door stays open in the dark")
	assert_lt(_heard.find(GameSounds.TAKEN), _heard.find(GameSounds.LANTERN_OUT), "the bones after the dark")
	assert_has(_heard, GameSounds.TAKEN)
	assert_has(_heard, GameSounds.LANTERN_OUT)


# Card #182: heard in the dark, and over before the light shows the empty seat.
func test_the_pull_is_heard_in_the_dark_and_only_there() -> void:
	_take()
	_play_until(TakenScene.DARK + 0.05)
	assert_does_not_have(_heard, GameSounds.PULLED, "heard with the light just gone")
	_play_until(TakenScene.PULLED + 0.05)
	assert_eq(_light.light_energy, 0.0)
	assert_eq(_heard.count(GameSounds.PULLED), 1)
	var pull: AudioStream = GameSounds.SOUNDS[GameSounds.PULLED]["takes"][0]
	assert_lt(TakenScene.PULLED + pull.get_length(), TakenScene.LIGHT_BACK + 0.01, "it goes on over the empty seat")


func test_the_flame_gutters_and_comes_back() -> void:
	var lit := _light.light_energy
	_take()
	_play_until(TakenScene.DOOR_OPENS + 0.2)
	assert_lt(_light.light_energy, lit * 0.5)
	_play_until(TakenScene.LIGHT_BACK + 0.1)
	assert_gt(_light.light_energy, lit * 0.7)


func test_whoever_is_taken_stays_in_sight_until_the_dark() -> void:
	_take()
	assert_does_not_have(Game.rules.travellers(VisitorInstance.INSIDE), A)
	_play_until(TakenScene.DARK - 0.1)
	assert_eq(_riders.shown(), [A], "gone with the light on")
	_play_until(TakenScene.DARK + 0.1)
	assert_eq(_riders.shown(), [], "still on the bench in the dark")
	assert_null(_riders.seat_of(A), "the seat was not freed")


func test_the_hand_ends_beside_them_and_their_head_follows_it() -> void:
	_take()
	var rider := _riders.rider_of(A)
	_play_until(TakenScene.DARK - 0.05)
	var hand := _taken.global_transform * _taken.hand_at()
	assert_lt(hand.distance_to(rider.global_position + Vector3.UP * 0.9), 0.5)
	assert_almost_eq(rider.watched, hand, Vector3.ONE * 0.01)


func test_the_arm_keeps_off_the_players_eyes_wherever_they_stand() -> void:
	for at: Vector3 in [Vector3(-0.8, 0.0, 0.25), Vector3(0.8, 0.0, 0.25), Vector3(0.0, 0.0, 1.5), Vector3(0.0, 0.0, 2.4)]:
		_walker.global_position = at
		_walker.place_eyes(0.0)
		_taken._lay_the_way(_riders.seat_of(A).position + TakenScene.SHOULDER)
		var nearest := INF
		for step: int in 200:
			var arm := _taken.global_transform * _taken._along(_taken._way.get_baked_length() * step / 200.0)
			nearest = minf(nearest, arm.distance_to(_walker.eyes.global_position))
		assert_gt(nearest, 0.3, "through the eyes of a player at %s" % at)


func test_the_eyes_go_to_the_door_and_end_on_the_empty_seat() -> void:
	_walker.angles = Vector2(0.0, PI * 0.9)
	_take()
	_play_until(TakenScene.DOOR_OPENS)
	assert_lt(absf(_walker.angles.y), 0.2, "not at the door when it opens")
	_play_until(TakenScene.END - 0.05)
	assert_gt(absf(_walker.angles.y), 2.5, "not on the bench at the end")


func test_the_player_is_held_and_then_let_go() -> void:
	watch_signals(_taken)
	_take()
	assert_signal_emitted(_taken, "began")
	assert_false(_walker.walking)
	assert_true(_walker.covered)
	_play_until(TakenScene.END + 0.1)
	assert_signal_emitted(_taken, "ended")
	assert_false(_taken.playing())
	assert_true(_walker.walking)
	assert_false(_walker.covered)
	assert_false(_carriage.get(&"staged_door") or _carriage.get(&"staged_flame") or _carriage.get(&"blackout"))


func test_the_eyes_come_back_from_a_post() -> void:
	_walker.lock_to(_carriage.get_node("%DoorSpot") as Node3D)
	_take()
	_play_until(TakenScene.END + 0.1)
	assert_true(_walker.walking)


func test_one_long_frame_still_ends_with_the_seat_empty() -> void:
	_take()
	_taken.advance(TakenScene.END + 1.0)
	assert_eq(_riders.shown(), [])
	assert_false(_taken.playing())
	assert_false(_carriage.get(&"blackout"))


func test_nobody_is_taken_who_would_not_be_seen() -> void:
	assert_false(_taken.play(B), "took someone who is not on the bench")
	assert_true(_walker.walking)
	_walker.global_position = Vector3(0.0, 0.0, -3.0)
	assert_false(_taken.play(A), "played with the player outside")
	_walker.global_position = HERE
	assert_true(_taken.play(A))
	assert_false(_taken.play(A), "began again over itself")


# As the core will: the scene starts on the fact, before the state's change.
func _take() -> void:
	assert_true(_taken.play(A))
	Game.rules.state.visitors[A].place = VisitorInstance.AWAY
	Game.state_changed.emit()


func _play_until(second: float) -> void:
	while _taken.playing() and _taken._time < second:
		_taken.advance(FRAME)
		_walker.place_eyes(FRAME)
		_carriage._process(FRAME)


class StillFlame:
	extends FlameFlicker

	func advance(_delta: float, _waver := 1.0, _riding := 0.0) -> void:
		pass
