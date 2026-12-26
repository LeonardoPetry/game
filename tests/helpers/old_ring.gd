# The Feira as it was until card #167: one ring of five points, its roads both ways and its
# siege drawn. For the tests about what happens at a stop, which only need a way to get there
# at once; the maps of the game are tested in tests/core/test_branch_maps.gd.
# Not a test script: GUT only runs files that start with test_.
class_name OldRing
extends RefCounted

const FEIRA := &"region.feira"
const ROADS := {
	&"road.feira.gate_mask_theater": ["gate", "mask_theater"],
	&"road.feira.gate_camp": ["gate", "camp"],
	&"road.feira.mask_theater_carousel": ["mask_theater", "carousel"],
	&"road.feira.carousel_ferris_wheel": ["carousel", "ferris_wheel"],
	&"road.feira.ferris_wheel_camp": ["ferris_wheel", "camp"],
}


## The real catalog with the ring in the place of its maps. The region is a copy: the files
## loaded are shared by every test.
static func content() -> ContentDB:
	var db := ContentDB.load_dir()
	var region := db.region(FEIRA).duplicate() as RegionDef
	var by_name := {}
	for node: MapNodeDef in region.every_node():
		by_name[String(node.id).get_slice(".", 2)] = node
	var map := MapDef.new()
	map.id = &"map.feira.ring"
	map.entry = by_name["gate"]
	for id: StringName in ROADS:
		var road := RoadDef.new()
		road.id = id
		road.from = by_name[ROADS[id][0]]
		road.to = by_name[ROADS[id][1]]
		map.roads.append(road)
		db._by_id[id] = road
		if not map.nodes.has(road.to):
			map.nodes.append(road.to)
	map.nodes.append(map.entry)
	region.map = map
	region.later_maps = []
	db._by_id[FEIRA] = region
	return db
