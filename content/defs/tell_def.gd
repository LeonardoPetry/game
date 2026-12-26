# A tell (docs/brainstorm.md, "Sinais"): something at the door that can give an
# impostor away, such as not breathing or eyes that catch the lantern. The rules
# of the creatures are fixed between runs, so a tell means the same in every
# run; only who shows it is drawn. Humans show tells too, through their quirks,
# which is what keeps the door uncertain.
# Left out on purpose: how the tell looks or sounds, which the portrait and
# voice cards draw from the id.
class_name TellDef
extends Resource

## Stable id, "tell." prefix.
@export var id: StringName
## The investigation actions that can bring this tell to light; at least one,
## unless the lightning shows it.
@export var revealed_by: Array[InvestigationDef] = []
## Shows only on a day of rain or storm (card #90).
@export var needs_rain := false
## Shows when a lightning falls while the player sees the visitor: from the door
## with the gap open, or from the periscope (card #90). No action calls it.
@export var shown_by_lightning := false
## Only a specific reply can contradict an earlier statement.
@export var needs_dialogue_branch := false
## Choose at most one of the voice effects for a visitor.
@export var voice_variant := false
## How the gravedigger tells of this one as someone's mania (card #194), as a
## translation key. Optional: whoever has only manias without it is never accused.
@export var told_key: String
## How whoever knocks along with someone tells of it as their mania (card #196), standing
## beside them, as a translation key. Every mania told has one.
@export var beside_key: String


## Whether the weather decides if this tell can show: luck, which the player
## cannot bring about, so it never counts for N (docs/brainstorm.md, "Os sinais
## do clima e a regra N/M"). An impostor shows N tells without it.
func by_weather() -> bool:
	return needs_rain or shown_by_lightning


func counts_for_minimum() -> bool:
	return not by_weather() and not needs_dialogue_branch
