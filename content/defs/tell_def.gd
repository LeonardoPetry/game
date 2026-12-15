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
## The investigation actions that can bring this tell to light; at least one.
@export var revealed_by: Array[InvestigationDef] = []
