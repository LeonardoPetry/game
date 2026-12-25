# The voice of the visitor at the door (cards #46, #111 and #149; docs/brainstorm.md,
# "Som e vozes"): not words, a murmur. The door spells each line letter by
# letter, and the voice sounds from the first letter to the last, without a
# pause: it does not follow the words. The first version did, a syllable per
# word, and the syllables cut one another dry (Leonardo, card #111).
# Each character's murmur is one sound that repeats, made of bank recordings of
# whispers by python tools/audio_pipeline voice, cut so no word is understood.
# Here it only starts somewhere in the middle, so two lines are not alike, falls
# a little along the line and fades at both ends. The Voices bus adds a room
# around it before the door's low-pass (docs/arquitetura.md, section 12).
# Where it starts is decoration (section 6): drawn from a generator of its own,
# never one of the run's, so the voice touches no rule.
#
# The wrong-side voice bypasses the door. A second, late whisper follows
# distorted speech. Neither effect is shared with other visitors.
class_name VisitorVoice
extends AudioStreamPlayer

const BUS := &"Voices"
const NEAR_BUS := &"NearVoice"
const MISPLACED := &"tell.voice_misplaced"
const SLIP := &"tell.pitch_slips"
const DOUBLE := &"tell.distorted_speech"
const ECHO_DELAY := 0.13
var _slips := false
var _double := false
var _echo: AudioStreamPlayer
## Seconds from silence to the voice, and back once the line ends.
const FADE_IN := 0.12
const FADE_OUT := 0.25
## The same when the player completes the line: at once, but without a click.
const FADE_HUSH := 0.06
## The pitch at the end of a line, against its start: a semitone and a half down.
const LINE_FALL := 0.917

# How long the line takes to spell and how much of it has passed.
var _seconds := 0.0
var _elapsed := 0.0
var _volume_db := 0.0
# From 0 (silent) to 1, and how much of it goes away each second once the line
# is over.
var _loudness := 0.0
var _fading := 1.0 / FADE_OUT
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	bus = BUS
	_rng.randomize()
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


## Murmurs for as long as the door takes to spell the text, at letter_time
## seconds a letter. A voice that is missing, or that the catalog refuses, and a
## text without letters say nothing.
func say(text: String, voice: VoiceDef, letter_time: float, seen: Array[StringName] = []) -> void:
	if voice != null:
		# The game logs catalog errors and carries on: a refused voice would
		# play nothing, or stop halfway.
		var problems := ContentDB.check_voice(&"door", voice)
		if not problems.is_empty():
			push_error("; ".join(problems))
			voice = null
	if voice == null or not _has_letters(text):
		hush()
		return
	# FireTalk routes its own instance outside the door's low-pass.
	if seen.has(MISPLACED):
		bus = NEAR_BUS
	elif bus == NEAR_BUS:
		bus = BUS
	_slips = seen.has(SLIP)
	_double = seen.has(DOUBLE)
	if _echo != null:
		_echo.stop()
	if _double:
		if _echo == null:
			_echo = AudioStreamPlayer.new()
			add_child(_echo)
		_echo.bus = bus
		_echo.stream = voice.murmur
	_seconds = text.length() * letter_time
	_elapsed = 0.0
	_fading = 1.0 / FADE_OUT
	_volume_db = voice.volume_db
	if not playing or stream != voice.murmur:
		_loudness = 0.0
		stream = voice.murmur
		play(_rng.randf() * voice.murmur.get_length())
	_apply()
	set_process(true)


## Whether it can be heard, the fade at the end of a line included.
func murmuring() -> bool:
	return playing


## From 0 (silent) to 1 (the voice's own volume). Read by the tests, which
## cannot hear.
func loudness() -> float:
	return _loudness


## Ends the line where it is.
func hush() -> void:
	_elapsed = _seconds
	_fading = 1.0 / FADE_HUSH


## Moves the line on by seconds. Public for the tests, which drive time by hand.
func advance(seconds: float) -> void:
	if not playing:
		set_process(false)
		return
	var speaking := clampf(_seconds - _elapsed, 0.0, seconds)
	_elapsed += speaking
	_loudness = minf(1.0, _loudness + speaking / FADE_IN)
	_loudness -= (seconds - speaking) * _fading
	# A hair of slack: a fade added up frame by frame may miss zero by rounding.
	if _loudness <= 0.0001 and seconds > speaking:
		_loudness = 0.0
		stop()
		if _echo != null:
			_echo.stop()
		set_process(false)
	_apply()


func _apply() -> void:
	volume_db = _volume_db + linear_to_db(maxf(_loudness, 0.001))
	var progress := _elapsed / _seconds if _seconds > 0.0 else 1.0
	pitch_scale = lerpf(1.0, LINE_FALL, progress)
	if _slips:
		pitch_scale *= 1.0 - 0.32 * smoothstep(0.26, 0.5, progress) * (1.0 - smoothstep(0.5, 0.72, progress))
	if _double and playing:
		_echo.volume_db = volume_db - 5.0
		_echo.pitch_scale = pitch_scale * 0.97
		if not _echo.playing and _elapsed >= ECHO_DELAY and _elapsed < _seconds:
			_echo.play(fposmod(get_playback_position() - ECHO_DELAY, stream.get_length()))


func _has_letters(text: String) -> bool:
	for c: String in text:
		if c.to_upper() != c.to_lower() or c.is_valid_int():
			return true
	return false
