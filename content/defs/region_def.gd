# A region as content defines it (docs/arquitetura.md, section 5): a chapter of
# the expedition, with its maps and the stage seen from its roads (#48). What
# each of its points holds and which of its rumors are true is drawn per run
# into a RegionInstance, the first time the carriage enters it (section 6).
# Left out on purpose: the visitors of the region, which all belong to the Feira
# while it is the only one.
class_name RegionDef
extends Resource

## Stable id, "region." prefix.
@export var id: StringName
@export var name_key: String
## The map of the first expedition, and of all of them without later ones.
@export var map: MapDef
## Those of the second expedition on, in order (card #167); the last serves the rest.
@export var later_maps: Array[MapDef] = []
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


## The map of this expedition of the run, from 1.
func map_for(expedition: int) -> MapDef:
	if later_maps.is_empty() or expedition <= 1:
		return map
	return later_maps[mini(expedition - 2, later_maps.size() - 1)]


## Every map of the region, in the order of its expeditions.
func every_map() -> Array[MapDef]:
	var maps: Array[MapDef] = []
	for each: MapDef in [map] + later_maps:
		if each != null and not maps.has(each):
			maps.append(each)
	return maps


## Every point of its maps, each once.
func every_node() -> Array[MapNodeDef]:
	var nodes: Array[MapNodeDef] = []
	for each: MapDef in every_map():
		for node: MapNodeDef in each.nodes:
			if node != null and not nodes.has(node):
				nodes.append(node)
	return nodes
