# The player picks one option of the conversation with the visitor at the door
# (card #89): a line, a silence, the end of the talk or a gift of oil. The core
# checks it is offered now (RunRules.choices_offered), charges its price and
# records it; the screen only shows the line and the options the core gives.
class_name Choose
extends VisitorCommand

## One of RunRules.choices_offered for the visitor.
var choice_id: StringName


func _init(id: StringName, choice: StringName) -> void:
	super(id)
	choice_id = choice
