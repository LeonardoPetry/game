# The carriage takes a road from the point where it stands to the other end,
# burning the lantern's oil for its length (#57).
# Left out on purpose: the road itself, in first person (#48); the core moves
# the carriage when the player picks the road.
class_name TravelRoad
extends Command

var road_id: StringName


func _init(id: StringName) -> void:
	road_id = id
