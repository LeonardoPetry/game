# The syllables one person recorded for the voices (card #46; card #37 for the
# recordings): one short sound per syllable, cut and levelled by
# python tools/audio_pipeline syllables and listed here by
# python tools/audio_pipeline bank, which writes this file. Many voices draw
# from one bank, each at its own pitch and pace (VoiceDef). The whispered list
# of the same recording sits apart, for the voices that whisper.
# Left out on purpose: which syllable each sound is. A voice draws them at
# random, so the order only matters to the cut, which names the files.
class_name SyllableBankDef
extends Resource

## Stable id, "syllables." prefix: syllables.<who recorded>.
@export var id: StringName
@export var syllables: Array[AudioStream] = []
## The same syllables whispered, as many as the cut could part (python
## tools/audio_pipeline syllables --whisper).
@export var whispers: Array[AudioStream] = []
