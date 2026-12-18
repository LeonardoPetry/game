# How a visitor sounds at the door (card #46; docs/brainstorm.md, "Som e
# vozes"): no real voices, a murmur of recorded syllables, one each few letters
# of the line as it is spelled. Two people recorded, so the voices differ by
# pitch and pace: a pitch above 1 also plays faster, as a tape would, which is
# what turns the same syllables into a child or an old man.
# Saved inside the visitor's .tres, as the questions are: a voice belongs to one
# visitor, and the bank it draws from is shared.
class_name VoiceDef
extends Resource

## Where its syllables come from.
@export var bank: SyllableBankDef
## Each syllable plays at a pitch drawn between these (pitch_scale: 1 is the
## recording, 2 is an octave up and twice as fast).
@export_range(0.5, 3.0) var pitch_low: float = 1.0
@export_range(0.5, 3.0) var pitch_high: float = 1.0
## One syllable at the start of each word, then one each this many letters:
## more letters per syllable, a slower voice.
@export_range(1, 12) var letters_per_syllable: int = 3
## Loudness of the voice, on the Voices bus.
@export_range(-30.0, 12.0) var volume_db: float = 0.0
