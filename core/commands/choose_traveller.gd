# At the fogueira, before an expedition, the player chooses where one who went
# in rides: inside the carriage, on its step, or not at all, staying at the
# refuge (card #97; docs/brainstorm.md, "Dentro e fora": "Quem vai em cada
# saída"). Whoever goes helps and runs the road's risk; whoever stays is safe.
# The door's choice holds only until the carriage comes back.
class_name ChooseTraveller
extends Command

## The place for one left at the refuge for the next expedition.
const STAYS := &"stays"

var visitor_id: StringName
## VisitorInstance.INSIDE, VisitorInstance.ON_STEP or STAYS.
var place: StringName


func _init(id: StringName, chosen_place: StringName) -> void:
	visitor_id = id
	place = chosen_place
