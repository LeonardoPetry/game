# What this run drew for one region (docs/arquitetura.md, sections 3 and 6): the
# RegionDef in content/ holds the map, which never changes; this holds the world
# drawn for the run the first time the carriage entered the region, by id only.
# Where the carriage has been and which rumors were heard live in the fact log
# (road_travelled, rumor_heard), not here, so there is one record of them.
# Left out on purpose: what each point holds, which the stops card (#55) draws
# into this same instance.
class_name RegionInstance
extends RefCounted

var region_id: StringName
## Whether each rumor of the region is true in this run. Only the rules read
## it, no query of RunRules hands it out, and the note on the map reads the
## same either way.
var rumor_truths: Dictionary[StringName, bool] = {}


func _init(id: StringName) -> void:
	region_id = id


func to_dict() -> Dictionary:
	var truths := {}
	for rumor: StringName in rumor_truths:
		truths[String(rumor)] = rumor_truths[rumor]
	return {"region_id": String(region_id), "rumor_truths": truths}


static func from_dict(data: Dictionary) -> RegionInstance:
	var region := RegionInstance.new(StringName(data["region_id"]))
	for rumor: String in data["rumor_truths"]:
		region.rumor_truths[StringName(rumor)] = data["rumor_truths"][rumor]
	return region
