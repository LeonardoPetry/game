# An investigation action at the door (docs/brainstorm.md, "Investigar custa
# caro"): ask, open the gap, look through the periscope, raise the lantern, wait
# for lightning. Each one costs the visitor's patience, and the price is shown
# before the player acts.
# Left out on purpose: the costs to the region, to the player and to the grafts,
# which arrive with the Feira (#49), sanity and grafts.
class_name InvestigationDef
extends Resource

## Stable id, "investigation." prefix.
@export var id: StringName
@export var name_key: String
## Patience this action takes from the visitor, before insistence.
@export_range(0, 10) var patience_cost: int = 1
