# The voice of the visitor at the door (card #46; docs/brainstorm.md, "Som e
# vozes"): not words, a murmur of the syllables two people recorded. The door
# spells each line letter by letter, and the voice speaks in step with it: a
# syllable when the first letter of a word appears, then one each few letters
# of the word (the VoiceDef's pace), each drawn at random from the voice's bank
# at a pitch drawn in its range. Punctuation and spaces only spend their letter
# of time, so a comma is a breath.
# The game is horror, and the first version, steady and sing-song, sounded like
# a toy (Matheus, card #46). So the voice is of someone afraid: some syllables
# come whispered, the pitch wavers inside each one (tremble), and the pace
# stumbles (nerves): syllables come late, some are swallowed, some stutter.
# A syllable rings out under the next instead of being cut: each plays as its
# own voice of an AudioStreamPolyphonic, since setting a player's stream stops
# what it plays. The Voices bus adds a room around them before the door's
# low-pass (docs/arquitetura.md, section 12).
# Which syllable, which pitch and every stumble is decoration (section 6): drawn
# from a generator of its own, never one of the run's, so the voice touches no
# rule.
#
# Left out on purpose: the voice tells (a pitch that slips, speech that comes
# from the wrong place), which the core still tells in words, and the voice
# rising as patience runs out.
class_name VisitorVoice
extends AudioStreamPlayer

const BUS := &"Voices"
## How late a fully nervous syllable may come, in letters after its own.
const NERVOUS_DELAY_LETTERS := 1.5
## At full nerves, the chance a syllable is swallowed and the chance it
## stutters: said again right after itself. The first one of a line is always
## said, on time, so the voice answers when the line appears.
const NERVOUS_SWALLOW := 0.15
const NERVOUS_STUTTER := 0.2
## How soon a stutter repeats its syllable, in seconds.
const STUTTER_GAP := 0.07
## The tremble's two waves: a quick shiver over a slower sway, so the waver
## never settles into a siren's even beat.
const SHIVER_HZ := 6.3
const SWAY_HZ := 1.7
## Enough to let one syllable ring under the next: more piles them up. The
## oldest is cut when a new one needs its place.
const RINGING_SYLLABLES := 2

## How many syllables of the current line have played. A hushed line keeps its
## count; the next line starts it over.
var spoken := 0
## The last syllable drawn and the pitch it sounds at now, tremble included.
## Read by the tests, which cannot hear.
var last_syllable: AudioStream
var last_pitch := 1.0

var _voice: VoiceDef
# When each syllable of the line plays, in seconds from its first letter, in
# order; a stutter repeats the stream of the one before it.
var _times := PackedFloat32Array()
var _stutters: Array[bool] = []
var _elapsed := 0.0
# The syllables still sounding, oldest first: their id in the polyphonic
# playback and the pitch each was drawn at, before the tremble.
var _ringing_ids: Array[int] = []
var _ringing_pitches: Array[float] = []
var _playback: AudioStreamPlaybackPolyphonic
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	bus = BUS
	var voices := AudioStreamPolyphonic.new()
	voices.polyphony = RINGING_SYLLABLES
	stream = voices
	_rng.randomize()
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


## The letters of a line where a syllable starts: the first letter of each word,
## then each letters_per_syllable letters of the word. Digits are spoken too.
static func syllable_letters(text: String, letters_per_syllable: int) -> PackedInt32Array:
	var starts := PackedInt32Array()
	var into_word := -1
	for i: int in text.length():
		var c := text[i]
		if c.to_upper() == c.to_lower() and not c.is_valid_int():
			into_word = -1
			continue
		into_word += 1
		if into_word % letters_per_syllable == 0:
			starts.append(i)
	return starts


## Fixes the voice's draws, so a test hears the same stumbles each time.
func seed_decoration(value: int) -> void:
	_rng.seed = value


## Speaks a line the door spells at letter_time seconds a letter, from its first
## letter. A voice that is missing, or that the catalog refuses, says nothing.
func say(text: String, voice: VoiceDef, letter_time: float) -> void:
	hush()
	spoken = 0
	if voice != null:
		# The game logs catalog errors and carries on: a refused voice would
		# draw from nothing here.
		var problems := ContentDB.check_voice(&"door", voice)
		if not problems.is_empty():
			push_error("; ".join(problems))
			voice = null
	if voice == null:
		return
	_voice = voice
	_schedule(syllable_letters(text, voice.letters_per_syllable), letter_time)
	volume_db = voice.volume_db
	set_process(true)
	advance(0.0)


## How many syllables are sounding now.
func ringing() -> int:
	var count := 0
	for id: int in _ringing_ids:
		if _playback != null and _playback.is_stream_playing(id):
			count += 1
	return count


## Stops the line where it is: the syllables sounding are cut too.
func hush() -> void:
	stop()
	_playback = null
	_ringing_ids = []
	_ringing_pitches = []
	set_process(false)
	_voice = null
	_times = PackedFloat32Array()
	_stutters = []
	_elapsed = 0.0


## Moves the line on by seconds, playing every syllable due by then and
## wavering the pitch of the one playing. Public for the tests, which drive time
## by hand.
func advance(seconds: float) -> void:
	if _voice == null:
		return
	_elapsed += seconds
	# A hair of slack: the door's tween and this clock add up the same frames,
	# and a letter due exactly now must not wait a frame for rounding.
	while spoken < _times.size() and _times[spoken] <= _elapsed + 0.0001:
		if not _stutters[spoken] or last_syllable == null:
			last_syllable = _draw_syllable()
			last_pitch = _rng.randf_range(_voice.pitch_low, _voice.pitch_high)
		_sound(last_syllable, last_pitch)
		spoken += 1
	var waver := 1.0 + _voice.tremble * _waver(_elapsed)
	for i: int in _ringing_ids.size():
		_playback.set_stream_pitch_scale(_ringing_ids[i], _ringing_pitches[i] * waver)
	if not _ringing_pitches.is_empty():
		last_pitch = _ringing_pitches[-1] * waver
	# The last syllables keep wavering until they end.
	if spoken >= _times.size() and ringing() == 0:
		set_process(false)


func _sound(syllable: AudioStream, pitch: float) -> void:
	if _playback == null:
		play()
		_playback = get_stream_playback() as AudioStreamPlaybackPolyphonic
	if _playback == null:
		return
	if _ringing_ids.size() >= RINGING_SYLLABLES:
		_playback.stop_stream(_ringing_ids.pop_front())
		_ringing_pitches.pop_front()
	var id := _playback.play_stream(syllable, 0.0, 0.0, pitch)
	if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
		_ringing_ids.append(id)
		_ringing_pitches.append(pitch)


# Laid out once a line, so a nervous line keeps its stumbles however the frames
# fall.
func _schedule(starts: PackedInt32Array, letter_time: float) -> void:
	var entries: Array[Vector2] = []
	for k: int in starts.size():
		var at := starts[k] * letter_time
		if k > 0:
			if _rng.randf() < _voice.nerves * NERVOUS_SWALLOW:
				continue
			at += _rng.randf() * _voice.nerves * NERVOUS_DELAY_LETTERS * letter_time
		entries.append(Vector2(at, 0.0))
		if k > 0 and _rng.randf() < _voice.nerves * NERVOUS_STUTTER:
			entries.append(Vector2(at + STUTTER_GAP, 1.0))
	# A late syllable may land after the next one's time; sorted by time, a
	# stutter may then follow another syllable, which it repeats instead.
	entries.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	for entry: Vector2 in entries:
		_times.append(entry.x)
		_stutters.append(entry.y > 0.0)


func _draw_syllable() -> AudioStream:
	var pool := _voice.bank.syllables
	if _voice.whisper_chance > 0.0 and _rng.randf() < _voice.whisper_chance:
		pool = _voice.bank.whispers
	return pool[_rng.randi_range(0, pool.size() - 1)]


# Between -1 and 1: the shiver over the sway, weighted to stay inside.
static func _waver(time: float) -> float:
	return 0.7 * sin(TAU * SHIVER_HZ * time) + 0.3 * sin(TAU * SWAY_HZ * time + 1.3)
