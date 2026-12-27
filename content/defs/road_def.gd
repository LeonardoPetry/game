# A road between two points of a map (docs/brainstorm.md, "Estradas"). It runs
# both ways, but on a map that goes only forward (MapDef.forward_only).
# Left out on purpose: how dangerous it is, which the road mechanic of the
# region brings.
class_name RoadDef
extends Resource

const KINDS: Array[StringName] = [&"finds", &"people", &"calm", &"dark", &"siege", &"early_return"]

## Stable id, "road." prefix.
@export var id: StringName
@export var from: MapNodeDef
@export var to: MapNodeDef
## Where it bends on the map's sheet, in its units; none, it runs straight.
@export var bend: Vector2i
## The branch marked on the sheet, empty for an unmarked stretch (card #169).
@export var kind: StringName
## From the middle of the curve, clear of the carriage and the cross.
@export var icon_offset: Vector2i
## How long it is: each length burns BalanceDef.oil_per_length of the lantern's
## oil, each time it is taken (card #57). Zero is the short stretch to a
## crossroads: no oil, no knock, nobody shaken off the step.
@export_range(0, 10) var length: int = 1
## How long the carriage takes on it, in seconds (card #156). Apart
## from the length, which is what it costs. Proposal, for the playtest.
@export_range(1, 300) var seconds: int = 45
## Someone always knocks on it, if anyone is left to (card #167): the way of the people.
@export var sure_knock := false
## What the side window shows of it from the crossroads it leaves (card #168): never a lie,
## unlike the map's sheet may be. Measured as a stop's model is, seen from its window.
@export var sign_model: StopModelDef
## What is heard with it, from its first light: never a clue the eyes do not have too.
@export var sign_sound: AudioStream
