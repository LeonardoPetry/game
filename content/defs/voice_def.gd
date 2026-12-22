# How a visitor sounds at the door (cards #46 and #111; docs/brainstorm.md, "Som
# e vozes"): no real voices, a murmur without pauses while the line is spelled.
# What makes each one (pitch, throat, glide, breath) is already in the sound,
# which python tools/audio_pipeline murmur makes from the recorded syllables; the
# commands of each character are in som/silabas/LEIAME.md.
# Saved inside the visitor's .tres, as the questions are: a voice belongs to one
# visitor.
class_name VoiceDef
extends Resource

## The sound that repeats while they speak. Its .import must loop it.
@export var murmur: AudioStream
## Loudness of the voice, on the Voices bus.
@export_range(-30.0, 12.0) var volume_db: float = 0.0
