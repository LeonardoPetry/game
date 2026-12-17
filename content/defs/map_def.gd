# The map of a region (docs/brainstorm.md, "Mapa"): the points and the roads
# between them, drawn the same in every run. The fog over it comes from what
# the run has done (RunRules.revealed_nodes), never from this file.
class_name MapDef
extends Resource

## Stable id, "map." prefix.
@export var id: StringName
## Where the carriage enters from the refuge and leaves back to it: the only
## point from which it returns (docs/brainstorm.md, "Pressão").
@export var entry: MapNodeDef
## Every point, the entry among them. Each point belongs to one map only.
@export var nodes: Array[MapNodeDef] = []
## Every road, each joining two points of this map; at most one road between
## the same two points.
@export var roads: Array[RoadDef] = []
