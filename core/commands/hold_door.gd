# The player holds the door shut against the visitor knocking. Against one who
# forces it (VisitorDef.held_reaction), the screen measures the contest as the
# presses the player made in it (card #94): skill measured on the screen, the
# outcome decided by the core (docs/arquitetura.md, section 2).
class_name HoldDoor
extends VisitorCommand

var presses: int = 0


func _init(id: StringName, presses_made := 0) -> void:
	super(id)
	presses = presses_made
