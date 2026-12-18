# The voice of the visitor at the door (card #46): a murmur of recorded
# syllables, one at the start of each word and then one each few letters, in
# step with the line spelled letter by letter. The syllables of the fixture are
# silent: what is checked is when one plays and how, never how it sounds.
extends GutTest

const LETTER_TIME := 0.03

var _voice: VisitorVoice


func before_each() -> void:
	_voice = VisitorVoice.new()
	# Driven by hand: the test runner's frames would add time of their own.
	_voice.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_voice)


func test_a_syllable_starts_each_word_and_then_each_few_letters() -> void:
	assert_eq(VisitorVoice.syllable_letters("Abra a porta", 3), PackedInt32Array([0, 3, 5, 7, 10]))


# Accents are letters, punctuation is not: "Não, filho." is two words, and the
# comma only spends its letter of time, in silence.
func test_accents_count_as_letters_and_punctuation_as_pauses() -> void:
	assert_eq(VisitorVoice.syllable_letters("Não, filho.", 2), PackedInt32Array([0, 2, 5, 7, 9]))


func test_a_line_without_letters_says_nothing() -> void:
	assert_eq(VisitorVoice.syllable_letters("...", 3), PackedInt32Array())
	assert_eq(VisitorVoice.syllable_letters("", 3), PackedInt32Array())


func test_a_word_shorter_than_the_pace_still_gets_its_syllable() -> void:
	assert_eq(VisitorVoice.syllable_letters("eu", 5), PackedInt32Array([0]))


# The door shows letter i at i × LETTER_TIME: the syllable of a letter plays
# when the letter appears, not before.
func test_each_syllable_plays_when_its_letter_is_spelled() -> void:
	_voice.say("Abra a porta", ContentFixture.voice(), LETTER_TIME)
	assert_eq(_voice.spoken, 1, "the first letter speaks at once")
	_voice.advance(LETTER_TIME * 2.5)
	assert_eq(_voice.spoken, 1, "the second syllable came before its letter")
	_voice.advance(LETTER_TIME * 0.6)
	assert_eq(_voice.spoken, 2)
	_voice.advance(LETTER_TIME * 10.0)
	assert_eq(_voice.spoken, 5)
	_voice.advance(1.0)
	assert_eq(_voice.spoken, 5, "the voice went on past the line")


func test_each_syllable_plays_on_the_voices_bus_within_the_voices_pitch() -> void:
	var voice := ContentFixture.voice()
	voice.volume_db = -6.0
	_voice.say("Abra a porta", voice, LETTER_TIME)
	for step: int in 5:
		assert_between(_voice.last_pitch, voice.pitch_low, voice.pitch_high)
		assert_has(voice.bank.syllables, _voice.last_syllable)
		_voice.advance(LETTER_TIME * 3.0)
	assert_eq(_voice.bus, &"Voices")
	assert_eq(_voice.volume_db, -6.0)


func test_a_voice_that_always_whispers_draws_only_whispers() -> void:
	var voice := ContentFixture.voice()
	voice.whisper_chance = 1.0
	_voice.say("Abra a porta", voice, LETTER_TIME)
	for step: int in 5:
		assert_has(voice.bank.whispers, _voice.last_syllable)
		_voice.advance(LETTER_TIME * 3.0)


func test_a_voice_that_never_whispers_draws_no_whisper() -> void:
	var voice := ContentFixture.voice()
	_voice.say("Abra a porta", voice, LETTER_TIME)
	for step: int in 5:
		assert_does_not_have(voice.bank.whispers, _voice.last_syllable)
		_voice.advance(LETTER_TIME * 3.0)


# A scared voice wavers inside the syllable, around the pitch it was drawn at,
# never past the tremble's share of it.
func test_a_trembling_voice_wavers_inside_the_syllable() -> void:
	var voice := ContentFixture.voice()
	voice.pitch_low = 1.0
	voice.pitch_high = 1.0
	voice.tremble = 0.1
	_voice.say("Aaaaaaaaaaaaaaaaaaaaa", voice, LETTER_TIME)
	var low := INF
	var high := -INF
	for step: int in 40:
		_voice.advance(0.01)
		low = minf(low, _voice.last_pitch)
		high = maxf(high, _voice.last_pitch)
	assert_gt(high - low, 0.05, "the pitch never wavered")
	assert_gte(low, 0.9 - 0.0001)
	assert_lte(high, 1.1 + 0.0001)


func test_a_steady_voice_holds_its_pitch() -> void:
	var voice := ContentFixture.voice()
	voice.pitch_low = 1.0
	voice.pitch_high = 1.0
	_voice.say("Aaaaaaaaaaaaaaaaaaaaa", voice, LETTER_TIME)
	for step: int in 20:
		_voice.advance(0.01)
		assert_eq(_voice.last_pitch, 1.0)


# Nerves move the syllables, never ahead of their letter and never far past it,
# and some lines swallow a syllable and others stutter one. Seeded, so the same
# lines always come out the same.
func test_nerves_make_the_pace_unsteady_but_never_early_or_lost() -> void:
	var voice := ContentFixture.voice()
	voice.nerves = 1.0
	var steady := VisitorVoice.syllable_letters("Abra a porta, por favor", voice.letters_per_syllable).size()
	var counts := {}
	for line: int in 40:
		_voice.seed_decoration(line)
		_voice.say("Abra a porta, por favor", voice, LETTER_TIME)
		assert_eq(_voice.spoken, 1, "the first syllable waited")
		_voice.advance(LETTER_TIME * (23 + VisitorVoice.NERVOUS_DELAY_LETTERS) + 0.2)
		counts[_voice.spoken] = true
		assert_between(_voice.spoken, steady / 2, steady * 2)
	assert_true(counts.keys().any(func(n: int) -> bool: return n < steady), "no line swallowed a syllable")
	assert_true(counts.keys().any(func(n: int) -> bool: return n > steady), "no line stuttered")


# REGRESSÃO — review of #46: a syllable must ring out under the next one, but
# setting the player's stream stopped the one playing, so every syllable was
# still cut and the voice chattered like a toy. A second of silence each, so
# both are still sounding when the second starts.
func test_a_new_syllable_lets_the_last_one_ring() -> void:
	var voice := ContentFixture.voice()
	var long := AudioStreamWAV.new()
	long.mix_rate = 24000
	long.data = PackedByteArray()
	long.data.resize(48000)
	voice.bank.syllables = [long]
	_voice.say("Abra a porta", voice, LETTER_TIME)
	_voice.advance(LETTER_TIME * 3.0)
	assert_eq(_voice.spoken, 2)
	assert_eq(_voice.ringing(), 2, "the second syllable cut the first")


func test_hush_stops_the_line_where_it_is() -> void:
	_voice.say("Abra a porta", ContentFixture.voice(), LETTER_TIME)
	_voice.hush()
	_voice.advance(1.0)
	assert_eq(_voice.spoken, 1)


func test_a_new_line_starts_over_from_its_first_letter() -> void:
	var voice := ContentFixture.voice()
	_voice.say("Abra a porta", voice, LETTER_TIME)
	_voice.advance(LETTER_TIME * 4.0)
	assert_eq(_voice.spoken, 2)
	_voice.say("eu", voice, LETTER_TIME)
	assert_eq(_voice.spoken, 1, "the second line did not start from its first letter")
	_voice.advance(1.0)
	assert_eq(_voice.spoken, 1)


func test_without_a_voice_the_line_is_silent() -> void:
	_voice.say("Abra a porta", null, LETTER_TIME)
	_voice.advance(1.0)
	assert_eq(_voice.spoken, 0)


# The game logs catalog errors and carries on: a voice the catalog refused can
# still reach the door, and is silent there instead of drawing from nothing.
func test_a_voice_the_catalog_refuses_is_silent_and_logged() -> void:
	var voice := ContentFixture.voice()
	voice.bank.syllables = []
	_voice.say("Abra a porta", voice, LETTER_TIME)
	_voice.advance(1.0)
	assert_eq(_voice.spoken, 0)
	assert_push_error("no syllables to draw")
