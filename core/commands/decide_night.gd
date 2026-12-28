# Before the last departure, the player decides for the one who asked it of them (card #196;
# docs/run.md, section 8): they stay with the others, or are asked to go. It may be changed
# until the carriage leaves (in a run saved before the show, until the last night). The core takes it only of who asks (RunRules.who_asks).
class_name DecideNight
extends Command

const STAYS := &"stays"
const GOES := &"goes"

var visitor_id: StringName
## STAYS or GOES.
var choice: StringName


func _init(id: StringName, chosen: StringName) -> void:
	visitor_id = id
	choice = chosen
