# The voice of the visitor at the door (card #46; docs/brainstorm.md, "Som e
# vozes"): not words, a murmur of the syllables two people recorded. The door
# spells each line letter by letter, and the voice speaks in step with it: a
# syllable when the first letter of a word appears, then one each few letters
# of the word (the VoiceDef's pace), each drawn at random from the voice's bank
# at a pitch drawn in its range. Punctuation and spaces only spend their letter
# of time, so a comma is a breath.
# One player: a new syllable cuts the one before, which keeps a fast voice a
# murmur instead of a pile of sounds. It plays on the Voices bus, which goes
# through the door's low-pass (docs/arquitetura.md, section 12).
# Which syllable and which pitch is decoration (section 6): drawn from a
# generator of its own, never one of the run's, so the voice touches no rule.
#
# Left out on purpose: the whispers of low sanity (outside the prototype), and
# the voice tells (a pitch that slips, speech that comes from the wrong place):
# the core still tells them in words.
class_name VisitorVoice
extends AudioStreamPlayer

const BUS := &"Voices"

## How many syllables of the current line have played. A hushed line keeps its
## count; the next line starts it over.
var spoken := 0

var _voice: VoiceDef
var _letter_time := 0.0
var _starts := PackedInt32Array()
var _elapsed := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	bus = BUS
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
	_letter_time = letter_time
	_starts = syllable_letters(text, voice.letters_per_syllable)
	volume_db = voice.volume_db
	set_process(true)
	advance(0.0)


## Stops the line where it is: the syllable playing is cut too.
func hush() -> void:
	stop()
	set_process(false)
	_voice = null
	_starts = PackedInt32Array()
	_elapsed = 0.0


## Moves the line on by seconds, playing every syllable whose letter is spelled
## by then. Public for the tests, which drive time by hand.
func advance(seconds: float) -> void:
	if _voice == null:
		return
	_elapsed += seconds
	# A hair of slack: the door's tween and this clock add up the same frames,
	# and a letter due exactly now must not wait a frame for rounding.
	while spoken < _starts.size() and _starts[spoken] * _letter_time <= _elapsed + 0.0001:
		stream = _voice.bank.syllables[_rng.randi_range(0, _voice.bank.syllables.size() - 1)]
		pitch_scale = _rng.randf_range(_voice.pitch_low, _voice.pitch_high)
		play()
		spoken += 1
	if spoken >= _starts.size():
		set_process(false)
