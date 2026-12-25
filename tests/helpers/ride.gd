# Takes a road to its end for the tests about what happens at the other side
# (card #156): since the carriage spends time on the road, TravelRoad alone only
# sets off. It goes through the same two commands the game does, so no test
# reaches a point in a way the player cannot.
# Not a test script: GUT only runs files that start with test_.
class_name Ride
extends RefCounted


## Sends TravelRoad and lets the rest of the road pass. `through` is the RunRules
## or the Game autoload. False, with no time passed, when the road was refused.
static func take(through: Object, road_id: StringName) -> bool:
	if not through.call(&"submit", TravelRoad.new(road_id)):
		return false
	arrive(through)
	return true


## Lets the rest of the road under way pass.
static func arrive(through: Object) -> void:
	var rules: RunRules = through if through is RunRules else through.get(&"rules")
	through.call(&"submit", PassTime.new(rules.state.road_left))
