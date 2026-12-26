# A road between two points of a map (docs/brainstorm.md, "Estradas"). It runs
# both ways, but on a map that goes only forward (MapDef.forward_only).
# Left out on purpose: how dangerous it is, which the road mechanic of the
# region brings.
class_name RoadDef
extends Resource

## Stable id, "road." prefix.
@export var id: StringName
@export var from: MapNodeDef
@export var to: MapNodeDef
## Where it bends on the map's sheet, in its units; none, it runs straight.
@export var bend: Vector2i
## How long it is: each length burns BalanceDef.oil_per_length of the lantern's
## oil, on the way out and on the way back (card #57). Zero is the short stretch to a
## crossroads: no oil, no knock, nobody shaken off the step.
@export_range(0, 10) var length: int = 1
## How long the carriage takes on it, either way, in seconds (card #156). Apart
## from the length, which is what it costs. Proposal, for the playtest.
@export_range(1, 300) var seconds: int = 45
## Someone always knocks on it, if anyone is left to (card #167): the way of the people.
@export var sure_knock := false
