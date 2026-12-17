# A point of a region's map (docs/brainstorm.md, "Mapa"): a place with a name
# and a spot in the drawing, with the stop the carriage makes there, if any. What
# the stop holds is drawn per run; the place itself never changes.
class_name MapNodeDef
extends Resource

## Stable id, "map_node." prefix.
@export var id: StringName
@export var name_key: String
## Where it is drawn, in pixels of the 480×270 interface (docs/arquitetura.md,
## section 9), so the map art can be laid under the points as they are.
@export var position: Vector2i
## What the carriage halts in front of here. None at the edge of the region.
@export var stop: StopDef
