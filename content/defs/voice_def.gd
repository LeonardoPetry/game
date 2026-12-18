# How a visitor sounds at the door (card #46; docs/brainstorm.md, "Som e
# vozes"): no real voices, a murmur of recorded syllables, one each few letters
# of the line as it is spelled. Two people recorded, so the voices differ by
# pitch and pace: a pitch above 1 also plays faster, as a tape would.
# The game is horror: the voices are of people afraid at a stranger's door, so
# they whisper, tremble and stumble. Below 1 they darken; past about 1.3 the
# syllables turn comic (Matheus, card #46), which is why the visitors' ranges
# stay low, though the catalog takes up to 3.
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
## The chance each syllable comes whispered, from the bank's whispers.
@export_range(0.0, 1.0) var whisper_chance: float = 0.0
## How much the pitch shakes inside each syllable, as a share of it: a scared
## voice wavers.
@export_range(0.0, 0.2) var tremble: float = 0.0
## How unsteady the pace is, from 0 (each syllable on its letter) to 1: the
## syllables come late, some are swallowed and some stutter twice.
@export_range(0.0, 1.0) var nerves: float = 0.0
## Loudness of the voice, on the Voices bus.
@export_range(-30.0, 12.0) var volume_db: float = 0.0
