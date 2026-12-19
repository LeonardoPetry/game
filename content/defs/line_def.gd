# What a visitor says at one point of the conversation at the door (card #89):
# the line in pages, each shown until the player clicks on, and the options the
# player has once the last page is read. It lives inside its visitor's .tres,
# reached from VisitorDef.greeting through each choice's next line, so it has
# no id of its own (docs/arquitetura.md, section 5): where the talk stands is
# read from the choices made, which the facts record.
# Left out on purpose: a way back to a line already said. A .tres cannot hold a
# loop of resources, and the decided talk (card #100) goes on with new options
# until it ends; a choice may still be offered on several lines, and one already
# made is not offered again in the encounter.
class_name LineDef
extends Resource

## The line in parts, as translation keys: one page at a time.
@export var page_keys: Array[String] = []
## The options offered after the last page, in this order. Empty: the talk ends
## with this line.
@export var choices: Array[ChoiceDef] = []
