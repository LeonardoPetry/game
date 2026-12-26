# A map of a region (docs/brainstorm.md, "Mapa"; docs/run.md, section 3): the points
# and the roads between them, drawn the same in every run. A region has one for each
# expedition (RegionDef.map_for, card #167), and its maps share their points. The fog over
# it comes from what the run has done (RunRules.revealed_nodes), never from this file.
class_name MapDef
extends Resource

## Stable id, "map." prefix.
@export var id: StringName
## Where the carriage enters from the refuge and leaves back to it: the only
## point from which it returns (docs/brainstorm.md, "Pressão").
@export var entry: MapNodeDef
## Every point, the entry among them. A point may be on
## other maps of the same region.
@export var nodes: Array[MapNodeDef] = []
## Every road, each joining two points of this map; at most one road between
## the same two points, or one each way when it goes only forward.
@export var roads: Array[RoadDef] = []
## The roads go only from their first end to the last, and no point is left twice: what
## was not taken is left behind, struck out on the sheet (card #167). Off, every road
## runs both ways.
@export var forward_only := false
## Where the siege waits, on a map that goes only forward (card #176); none, it has none.
## On the others it is drawn (RunRules._draw_siege).
@export var besieged: MapNodeDef
## No other expedition can bring back a piece of the show left on this one: the carriage
## does not leave a stop where one still lies, and the rope never takes the hook.
@export var last_chance := false
