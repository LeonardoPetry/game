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

@export_group("Dark")
## What the dark weighs here (card #92; docs/brainstorm.md, "O custo do
## escuro"): how many times faster the expedition's strain grows on a road and
## in the time with the lantern out, and what it multiplies the chance of a
## knock by. Below 1, the dark is the safer choice in this region.
@export_range(0.0, 5.0) var dark_strain_factor: float = 2.0
@export_range(0.0, 5.0) var dark_knock_factor: float = 1.5
