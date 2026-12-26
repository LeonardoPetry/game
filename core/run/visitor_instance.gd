# What this run drew and lived for one visitor (docs/arquitetura.md, section 3).
# The VisitorDef in content/ holds what never changes; this holds the nature
# and tells drawn for the run (once more for a copy, card #196), where the visitor is now and how much it has
# been investigated, by id only. The tells already seen live in the
# fact log (tell_seen), not here, so there is one record of them.
class_name VisitorInstance
extends RefCounted

const HUMAN := &"human"
const IMPOSTOR := &"impostor"

## Knocking at the door: the only place where the visitor can be answered.
const OUTSIDE := &"outside"
## Knocking too, beside the one at the gap (card #196): seen, and answered only once the
## player turns to them. Never without somebody OUTSIDE.
const BESIDE := &"beside"
## Let in through the door: travels inside the carriage (card #94).
const INSIDE := &"inside"
## Let climb onto the step: travels outside the carriage, holding on, where
## the carriage does not keep them safe (card #94).
const ON_STEP := &"on_step"
## Held off, ignored, gone out of patience, or not come yet: every visitor
## starts here. A road's knock brings them, and one turned away only in a later
## expedition (card #94).
const AWAY := &"away"
## Lost from the step on a road (card #96): a human who fell, an impostor who
## let go. Or gone on the last night (card #50): an impostor, and whom they took.
## Gone for the run: they never knock again, and the fogueira (#97)
## keeps their place empty. Coming back later, hostile, dead or saved by
## someone, is left for a card of its own.
const LOST := &"lost"

## Climbed onto the roof unseen instead of leaving (card #99): the stowaway. They
## ride along until the player calls them to the door, the carriage is back at the
## refuge or a new day begins.
const ON_ROOF := &"on_roof"

const NATURES: Array[StringName] = [HUMAN, IMPOSTOR]
const PLACES: Array[StringName] = [OUTSIDE, INSIDE, ON_STEP, AWAY, LOST, ON_ROOF, BESIDE]

var visitor_id: StringName
var nature: StringName
var place: StringName
## The creature tells this impostor shows, drawn at the start of the run, or
## when a human turned away comes back copied (card #196, RunRules._come_back); empty
## for a human, whose only tells are the quirks of the VisitorDef.
var tells: Array[StringName] = []
## Investigation actions in the current encounter, which set the insistence.
var actions_taken: int = 0
## Patience spent in the whole run, against VisitorDef.patience. It does not
## come back with a new encounter, or holding the door and waiting a day would
## buy endless cheap actions (decided on 14/12, review of #43). Only a copy, who is
## somebody else, starts from zero (card #196).
var patience_spent: int = 0
## PassTime steps of waiting worn off the patience in the whole run (card #91),
## against VisitorDef.seconds_per_patience: whole steps, so the same wait wears
## the same at any frame rate. It stays worn, and starts over in a copy, like patience_spent.
var worn_steps: int = 0
## Where the current encounter begins in the fact log: the first fact about
## this visitor since they last knocked, or NOT_YET before one (card #89). The
## talk at the door may start with a choice that costs nothing, which is no
## investigation, so the encounter cannot be counted back by actions_taken.
## RunRules sets it as it records; a mark in the log, not a copy of a fact.
var encounter_from: int = NOT_YET

const NOT_YET := -1


func _init(id: StringName, drawn_nature: StringName, current_place: StringName) -> void:
	visitor_id = id
	nature = drawn_nature
	place = current_place


## A new encounter at the door: the insistence and the talk start over, the
## patience spent stays spent.
func knock_again() -> void:
	place = OUTSIDE
	actions_taken = 0
	encounter_from = NOT_YET


func to_dict() -> Dictionary:
	var tell_ids: Array[String] = []
	for tell: StringName in tells:
		tell_ids.append(String(tell))
	return {
		"visitor_id": String(visitor_id),
		"nature": String(nature),
		"place": String(place),
		"tells": tell_ids,
		"actions_taken": actions_taken,
		"patience_spent": patience_spent,
		"worn_steps": worn_steps,
		"encounter_from": encounter_from,
	}


static func from_dict(data: Dictionary) -> VisitorInstance:
	var visitor := VisitorInstance.new(
		StringName(data["visitor_id"]), StringName(data["nature"]), StringName(data["place"])
	)
	for tell: String in data["tells"]:
		visitor.tells.append(StringName(tell))
	visitor.actions_taken = data["actions_taken"]
	visitor.patience_spent = data["patience_spent"]
	visitor.worn_steps = data["worn_steps"]
	visitor.encounter_from = data["encounter_from"]
	return visitor
