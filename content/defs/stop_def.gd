# A stop (docs/brainstorm.md, "Paradas"; card #55): the fixed view the carriage
# halts in front of at a point of the map, and what may be found in it. The sky
# and the background come from the region's StageDef, which its stops share
# ("Custo de arte"), so a stop only brings its own foreground.
# Left out on purpose: a sky of its own (card #67 decides which stop gets which)
# and anything the hook does here (#56).
class_name StopDef
extends Resource

## Stable id, "stop." prefix.
@export var id: StringName
## The place, the nearest painted layers. The finds lie on the first.
@export var layers: Array[StageLayerDef] = []
## What may be found here, each find at most once.
@export var finds: Array[StopFindDef] = []
