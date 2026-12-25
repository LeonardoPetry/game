# The carriage takes a road from the point where it stands to the other end,
# burning the lantern's oil for its length (#57). It only sets off (card #156): the
# time, PassTime, is what brings it there.
# Left out on purpose: the road itself, in first person (#48), which follows
# RunRules.road_progress on the screen.
class_name TravelRoad
extends Command

var road_id: StringName


func _init(id: StringName) -> void:
	road_id = id
