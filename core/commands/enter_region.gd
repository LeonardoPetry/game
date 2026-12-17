# The carriage leaves the refuge for a region and stops at the map's entry. The
# first time in a run, the region's world is drawn whole (docs/arquitetura.md,
# section 6), so what a point holds never depends on the order of the visits.
class_name EnterRegion
extends Command

var region_id: StringName


func _init(id: StringName) -> void:
	region_id = id
