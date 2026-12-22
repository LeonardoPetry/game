# The Apresentador's pursuit in the trial stretch (card #153): what a look buys,
# what it does not, and what leaving gives back.
extends GutTest

const STEP := 0.1

var _pursuer: Pursuer
var _tuning: PursuitTuning


func before_each() -> void:
	var tuning := PursuitTuning.new()
	tuning.start_seconds = 75.0
	tuning.bow_seconds = PackedFloat32Array([14.0, 10.0, 6.0, 2.0])
	tuning.bow_only_while_watched = false
	tuning.lead_on_leaving = 25.0
	_tuning = tuning
	_pursuer = Pursuer.new(tuning)


func test_he_comes_nearer_with_the_time_and_arrives() -> void:
	_elapse(30.0)
	assert_almost_eq(_pursuer.distance, 45.0, 0.001)
	assert_false(_pursuer.arrived())
	_elapse(45.1)
	assert_true(_pursuer.arrived())
	assert_eq(_pursuer.distance, 0.0)


# The numbers as they are played, not the ones above: whoever never looks back and
# waits for the mask with the lantern out must still hear the knock before he comes,
# or he takes the passenger with nobody at the door.
func test_he_does_not_arrive_before_the_knock() -> void:
	var played: PursuitTuning = load("res://game/trial/pursuit_tuning.tres")
	var pursuer := Pursuer.new(played)
	pursuer.advance(played.road_seconds, false)
	pursuer.advance(played.knock_after, false, true)
	assert_gt(pursuer.distance, 3.0)


func test_each_look_holds_him_for_less_and_the_fifth_for_nothing() -> void:
	for seconds: float in [14.0, 10.0, 6.0, 2.0, 0.0]:
		var before := _pursuer.distance
		_look()
		_elapse(20.0)
		assert_almost_eq(before - _pursuer.distance, 20.0 + STEP - seconds, 0.001)
		# Only so the five looks fit: the bows are not given back.
		_pursuer.distance = 75.0


func test_the_bow_ends_even_while_he_is_watched() -> void:
	_elapse(20.0, true)
	assert_almost_eq(_pursuer.distance, 75.0 - 6.0, 0.001)
	assert_false(_pursuer.bowing())


func test_shutting_the_door_sets_him_walking_again() -> void:
	_tuning.bow_only_while_watched = true
	_elapse(10.0, true)
	assert_almost_eq(_pursuer.distance, 75.0, 0.001, "watched, he waits")
	_elapse(10.0)
	assert_almost_eq(_pursuer.distance, 65.0, 0.001)


func test_the_dark_and_the_lost_mask_hurry_him() -> void:
	_tuning.haste_in_the_dark = 0.4
	_tuning.haste_in_anger = 0.5
	_tuning.bow_in_anger = 0.5
	for step: int in 100:
		_pursuer.advance(STEP, false, true)
	assert_almost_eq(_pursuer.distance, 61.0, 0.001)
	_pursuer.angry = true
	_elapse(10.0)
	assert_almost_eq(_pursuer.distance, 46.0, 0.001)
	_elapse(7.0, true)
	assert_almost_eq(_pursuer.distance, 46.0, 0.001, "half of the first bow")
	assert_false(_pursuer.bowing())


func test_looking_again_during_a_bow_spends_nothing() -> void:
	_look()
	_elapse(5.0)
	_look()
	assert_eq(_pursuer.bows_given, 1)
	_elapse(20.0)
	_look()
	assert_eq(_pursuer.bows_given, 2)


func test_leaving_gives_the_bows_back_and_leaves_him_behind() -> void:
	for look: int in 4:
		_look()
		_elapse(14.0)
	_pursuer.distance = 20.0
	_pursuer.left_behind()
	assert_eq(_pursuer.distance, 45.0, "the road gains some seconds, not all of them")
	_look()
	_elapse(13.0)
	assert_eq(_pursuer.distance, 45.0, "the first bow is the long one again")


func test_taking_someone_sends_him_back_but_keeps_the_bows_spent() -> void:
	_look()
	_elapse(100.0)
	_pursuer.took_someone()
	assert_eq(_pursuer.distance, 75.0)
	assert_eq(_pursuer.bows_given, 1)


func test_the_applause_quickens_as_he_nears_and_stops_in_the_bow() -> void:
	var far := _pursuer.seconds_between_claps()
	_elapse(60.0)
	assert_lt(_pursuer.seconds_between_claps(), far)
	_look()
	assert_eq(_pursuer.seconds_between_claps(), INF)


func _look() -> void:
	_pursuer.advance(0.0, false)
	_pursuer.advance(STEP, true)
	_pursuer.advance(0.0, false)


func _elapse(seconds: float, looking := false) -> void:
	for step: int in roundi(seconds / STEP):
		_pursuer.advance(STEP, looking)
