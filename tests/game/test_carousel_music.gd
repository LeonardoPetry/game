# The carousel's music kept to its turn (card #182), alone: how its speed comes out of
# the ring's. With the ring itself: tests/game/test_carousel_scene.gd.
# The tests cannot hear, and drive time faster than the sound's own clock: what is read
# is what it is told to play.
extends GutTest

const STEP := 1.0 / 60.0

var _music: CarouselMusic
var _share := 0.0


func before_each() -> void:
	_music = CarouselMusic.new()
	add_child_autofree(_music)
	_share = 0.0


func test_a_ring_put_somewhere_does_not_play() -> void:
	_music.follow(0.4, 0.0)
	_music.follow(0.4, STEP)
	assert_false(_music.playing)


func test_it_begins_where_the_ring_is() -> void:
	_share = 0.5
	_music.follow(_share, 0.0)
	_go(1.0, 0.2)
	assert_true(_music.playing)
	assert_almost_eq(_music.get_playback_position(), _share * CarouselMusic.ORGAN.get_length(), 0.35)


# The core moves in tenths of a second, so the ring goes on unevenly.
func test_an_uneven_ring_at_full_speed_does_not_make_the_notes_tremble() -> void:
	_go(1.0, 1.0)
	for tenth: int in 20:
		for frame: int in 6:
			_go(1.25 - 0.1 * frame, STEP)
			assert_almost_eq(_music.pitch_scale, 1.0, CarouselMusic.BEND + 0.001)


func test_it_falls_with_the_ring_and_stops_with_it() -> void:
	_go(1.0, 1.0)
	_go(0.4, 1.0)
	assert_between(_music.pitch_scale, 0.1, 0.8, "at less than half the speed")
	assert_lt(_music.volume_db, CarouselMusic.DB)
	_go(0.0, 1.0)
	assert_false(_music.playing)


func test_what_drifts_is_made_up_for_a_little_at_a_time() -> void:
	assert_eq(CarouselMusic.pitch_for(1.0, 0.0), 1.0)
	assert_gt(CarouselMusic.pitch_for(1.0, 0.02), 1.0, "late, it goes faster")
	assert_lt(CarouselMusic.pitch_for(1.0, -0.02), 1.0)
	assert_almost_eq(CarouselMusic.pitch_for(1.0, 5.0), 1.0 + CarouselMusic.BEND, 0.0001)
	# Dying, it holds back harder, or it would begin again as the ring stands.
	assert_lt(CarouselMusic.pitch_for(0.5, -0.1), 0.3)


# At this share of the full speed, for these seconds.
func _go(speed: float, seconds: float) -> void:
	for frame: int in maxi(roundi(seconds / STEP), 1):
		_share = fposmod(_share + speed * STEP / CarouselMusic.ORGAN.get_length(), 1.0)
		_music.follow(_share, STEP)
