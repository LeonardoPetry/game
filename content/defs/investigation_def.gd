# An investigation action at the door (docs/brainstorm.md, "Investigar custa
# caro"): ask, open the gap, look through the periscope, raise the lantern, wait
# for lightning. Each one costs the visitor's patience. The price is never shown
# (card #45, decided on 15/12): the player reads it from how the visitor reacts.
# Left out on purpose: the costs to the region, to the player and to the grafts,
# which arrive with the Feira (#49), sanity and grafts.
class_name InvestigationDef
extends Resource

## Stable id, "investigation." prefix.
@export var id: StringName
@export var name_key: String
## Patience this action takes from the visitor, before insistence.
@export_range(0, 10) var patience_cost: int = 1
## The InputMap action that takes this investigation from the keyboard or a
## controller (docs/arquitetura.md, section 11). Empty: only the button.
@export var input_action: StringName
## The visitor answers one question of their script (card #79): the screen
## offers the list, and the command names the question. A visitor with no
## questions answers the action alone.
@export var asks_question := false
## Whether it also searches a stop (docs/brainstorm.md, "Paradas"), where it
## costs no patience: nobody is waiting.
@export var searches_stop: bool = false
