# A region as content defines it (docs/arquitetura.md, section 5): a chapter of
# the expedition, with its map and the stage seen from its roads (#48). What
# each of its points holds and which of its rumors are true is drawn per run
# into a RegionInstance, the first time the carriage enters it (section 6).
# Left out on purpose: the visitors of the region, which all belong to the Feira
# while it is the only one.
class_name RegionDef
extends Resource

## Stable id, "region." prefix.
@export var id: StringName
@export var name_key: String
@export var map: MapDef
## What the carriage rides through on this region's roads.
@export var stage: StageDef
## What the region does to the expedition beyond its map: the Feira's siege
## (SiegeDef, card #49). None: the region only has its roads and stops.
@export var mechanic: RoadMechanicDef
