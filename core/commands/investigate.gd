# The player investigates a visitor outside with one action (ask, the door
# gap, the lantern...), paying its price in the visitor's patience. The core
# reveals the tells that action reaches and records them as facts. Asking a
# visitor with a script names the question (card #79).
# Left out on purpose: checking the visitor against RunRules.visitor_at_door,
# like the three answers of #34. Who knocks first is a placeholder until the
# Feira (#49) decides how the queue at the door works.
class_name Investigate
extends VisitorCommand

var action_id: StringName
## One of RunRules.questions_offered when the action asks a question of a
## visitor with a script; &"" otherwise.
var question_id: StringName


func _init(id: StringName, action: StringName, question: StringName = &"") -> void:
	super(id)
	action_id = action
	question_id = question
