# How a visitor sounds at the door (cards #46, #111 and #149;
# docs/brainstorm.md, "Som e vozes"): no real voices, a murmur without pauses while the line is spelled.
# What makes each one (depth, rasp, whisper, pace) is already in the sound, which
# python tools/audio_pipeline voice makes from the bank recordings of som/vozes;
# the recipe of each character is in tools/audio_pipeline/bank_voice.py.
# Saved inside the visitor's .tres, as the questions are: a voice belongs to one
# visitor.
class_name VoiceDef
extends Resource

## The sound that repeats while they speak. Its .import must loop it.
@export var murmur: AudioStream
## Loudness of the voice, on the Voices bus.
@export_range(-30.0, 12.0) var volume_db: float = 0.0
