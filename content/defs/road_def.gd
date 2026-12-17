# A road between two points of a map (docs/brainstorm.md, "Estradas"). It runs
# both ways: the way back is the way out (docs/brainstorm.md, "Pressão").
# Left out on purpose: how long and how dangerous it is, which the oil (#57)
# and the roads (#48) cards add.
class_name RoadDef
extends Resource

## Stable id, "road." prefix.
@export var id: StringName
@export var from: MapNodeDef
@export var to: MapNodeDef
