# What this run drew for one region (docs/arquitetura.md, sections 3 and 6): the
# RegionDef in content/ holds the map, which never changes; this holds the world
# drawn for the run the first time the carriage entered the region, by id only.
# Where the carriage has been and which rumors were heard live in the fact log
# (road_travelled, rumor_heard), not here, so there is one record of them.
class_name RegionInstance
extends RefCounted

var region_id: StringName
## Whether each rumor of the region is true in this run. Only the rules read
## it, no query of RunRules hands it out, and the note on the map reads the
## same either way.
var rumor_truths: Dictionary[StringName, bool] = {}
## Whether each find of each stop lies there in this run: stop id -> {find id:
## bool}. The absent ones are kept too, so a find the content adds later is told
## apart from one the draw left out. Only the rules read it.
var finds: Dictionary[StringName, Dictionary] = {}
## The stop the crowd besieges the first time the carriage arrives there (card
## #49), for a region whose mechanic is a SiegeDef; &"" for any other. Drawn
## once, the first time the region is drawn after it has a siege.
var siege_stop: StringName = &""


func _init(id: StringName) -> void:
	region_id = id


func to_dict() -> Dictionary:
	var truths := {}
	for rumor: StringName in rumor_truths:
		truths[String(rumor)] = rumor_truths[rumor]
	var lying := {}
	for stop: StringName in finds:
		lying[String(stop)] = {}
		for find: StringName in finds[stop]:
			lying[String(stop)][String(find)] = finds[stop][find]
	return {"region_id": String(region_id), "rumor_truths": truths, "finds": lying, "siege_stop": String(siege_stop)}


static func from_dict(data: Dictionary) -> RegionInstance:
	var region := RegionInstance.new(StringName(data["region_id"]))
	for rumor: String in data["rumor_truths"]:
		region.rumor_truths[StringName(rumor)] = data["rumor_truths"][rumor]
	for stop: String in data["finds"]:
		region.finds[StringName(stop)] = {}
		for find: String in data["finds"][stop]:
			region.finds[StringName(stop)][StringName(find)] = data["finds"][stop][find]
	region.siege_stop = StringName(data["siege_stop"])
	return region
