# The voice of the visitor at the door (cards #46 and #111): one murmur without
# pauses, from the first letter of a line to its last. The fixture's murmur is
# silent: what is checked is when it sounds and how loud, never how it sounds.
extends GutTest

## Not the door's own, so a voice that ignored it would show.
const LETTER_TIME := 0.05
const LINE := "Abra a porta, por favor. Está frio."

var _voice: VisitorVoice


func before_each() -> void:
	_voice = VisitorVoice.new()
	# Driven by hand: the test runner's frames would add time of their own.
	_voice.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_voice)


# REGRESSÃO — card #111: the voice was chopped, a syllable a word. No pause at the words, the commas or the
# full stops, one sound that ends only when the line does.
func test_the_murmur_never_pauses_while_the_line_is_spelled() -> void:
	_voice.say(LINE, ContentFixture.voice(), LETTER_TIME)
	assert_true(_voice.murmuring(), "the line started in silence")
	_voice.advance(VisitorVoice.FADE_IN)
	for step: int in int((LINE.length() * LETTER_TIME - VisitorVoice.FADE_IN) / 0.01) - 1:
		_voice.advance(0.01)
		if not _voice.playing or _voice.loudness() < 1.0:
			fail_test("the murmur dropped to %s at step %d" % [_voice.loudness(), step])
			return
	pass_test("one sound to the last letter")


func test_it_fades_out_when_the_line_ends() -> void:
	_voice.say(LINE, ContentFixture.voice(), LETTER_TIME)
	_voice.advance(LINE.length() * LETTER_TIME)
	assert_true(_voice.murmuring(), "cut dry on the last letter")
	_voice.advance(VisitorVoice.FADE_OUT * 0.5)
	assert_between(_voice.loudness(), 0.2, 0.8)
	_voice.advance(VisitorVoice.FADE_OUT)
	assert_false(_voice.murmuring())
	assert_false(_voice.playing)


# One frame may be longer than what is left of the line.
func test_a_long_frame_past_the_end_still_ends_the_line() -> void:
	_voice.say(LINE, ContentFixture.voice(), LETTER_TIME)
	_voice.advance(60.0)
	assert_false(_voice.playing)


func test_voice_clues_change_the_murmur_and_reset_on_the_next_line() -> void:
	var voice := ContentFixture.voice()
	_voice.say(LINE, voice, LETTER_TIME, [VisitorVoice.SLIP, VisitorVoice.MISPLACED, VisitorVoice.DOUBLE])
	assert_eq(_voice.bus, &"NearVoice")
	assert_gt(AudioServer.get_bus_index(_voice.bus), 0)
	_voice.advance(LINE.length() * LETTER_TIME * 0.5)
	assert_lt(_voice.pitch_scale, 0.75)
	var echo := _voice.get_child(0) as AudioStreamPlayer
	assert_true(echo.playing)
	assert_eq(echo.bus, _voice.bus)
	_voice.hush()
	_voice.advance(1.0)
	assert_false(echo.playing)
	_voice.say(LINE, voice, LETTER_TIME)
	_voice.advance(LINE.length() * LETTER_TIME * 0.5)
	assert_gt(_voice.pitch_scale, 0.9)
	assert_eq(_voice.bus, &"Voices")
	assert_false(echo.playing)


func test_the_voice_falls_along_the_line() -> void:
	_voice.say(LINE, ContentFixture.voice(), LETTER_TIME)
	assert_eq(_voice.pitch_scale, 1.0)
	_voice.advance(LINE.length() * LETTER_TIME * 0.999)
	assert_almost_eq(_voice.pitch_scale, VisitorVoice.LINE_FALL, 0.01)


func test_it_plays_the_visitor_s_murmur_on_the_voices_bus() -> void:
	var voice := ContentFixture.voice()
	voice.volume_db = -6.0
	_voice.say(LINE, voice, LETTER_TIME)
	_voice.advance(VisitorVoice.FADE_IN)
	assert_eq(_voice.stream, voice.murmur)
	assert_eq(_voice.bus, &"Voices")
	assert_almost_eq(_voice.volume_db, -6.0, 0.01)


# The next page of the same visitor goes on with the sound, instead of starting
# it again over itself.
func test_a_new_line_while_it_sounds_goes_on_without_a_gap() -> void:
	var voice := ContentFixture.voice()
	_voice.say(LINE, voice, LETTER_TIME)
	_voice.advance(0.5)
	_voice.say("Por favor, me deixa entrar agora.", voice, LETTER_TIME)
	assert_true(_voice.playing)
	assert_eq(_voice.loudness(), 1.0, "the new line faded in from silence")
	_voice.advance(0.9)
	assert_eq(_voice.loudness(), 1.0, "the new line ended with the old one")


# Fast, but not dry: a cut in the middle of a wave is a click.
func test_hush_ends_the_line_in_a_breath() -> void:
	_voice.say(LINE, ContentFixture.voice(), LETTER_TIME)
	_voice.advance(0.5)
	_voice.hush()
	assert_true(_voice.playing, "cut dry")
	_voice.advance(VisitorVoice.FADE_HUSH)
	assert_false(_voice.playing)


func test_a_line_without_letters_says_nothing() -> void:
	for text: String in ["...", ""]:
		_voice.say(text, ContentFixture.voice(), LETTER_TIME)
		assert_false(_voice.murmuring(), "'%s' was murmured" % text)


func test_without_a_voice_the_line_is_silent() -> void:
	_voice.say(LINE, null, LETTER_TIME)
	assert_false(_voice.murmuring())


# The game logs catalog errors and carries on: a voice the catalog refused can
# still reach the door, and is silent there.
func test_a_voice_the_catalog_refuses_is_silent_and_logged() -> void:
	var voice := ContentFixture.voice()
	voice.murmur = null
	_voice.say(LINE, voice, LETTER_TIME)
	assert_false(_voice.murmuring())
	assert_push_error("the voice has no murmur")
