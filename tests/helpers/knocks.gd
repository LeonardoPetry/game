# Puts visitors at the door for the tests about what happens there, now that the
# knocks come from the roads (card #94): only the first visitor knocks at the
# start of a run. Each helper brings back how the door was before, so those
# tests keep the state they were written for.
# Not a test script: GUT only runs files that start with test_.
class_name Knocks
extends RefCounted


## Every visitor out in the world knocks, as all did at the start of a run
## before #94. Returns the same rules, to wrap RunRules.start.
static func everyone(rules: RunRules) -> RunRules:
	for visitor: VisitorInstance in rules.state.visitors.values():
		if visitor.place == VisitorInstance.AWAY:
			visitor.knock_again()
	return rules


## Whoever is not travelling with the carriage starts a new encounter at the
## door, as the next day brought before #94. Whoever was lost from the step
## (card #96) is gone for the run.
static func again(rules: RunRules) -> void:
	for visitor: VisitorInstance in rules.state.visitors.values():
		if visitor.place == VisitorInstance.OUTSIDE or visitor.place == VisitorInstance.AWAY:
			visitor.knock_again()
