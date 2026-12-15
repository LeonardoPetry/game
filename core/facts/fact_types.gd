# The closed vocabulary of fact types (docs/arquitetura.md, section 4). Content
# rules count facts by these names, so a type may be added at any time but never
# renamed once content uses it. One line per type says what happened and which
# args the fact carries.
class_name FactTypes
extends RefCounted

## The player opened the door to a visitor. Args: visitor.
const DOOR_OPENED := &"door_opened"
## The player held the door shut against a visitor. Args: visitor.
const DOOR_HELD := &"door_held"
## The player let a visitor knock without answering. Args: visitor.
const VISITOR_IGNORED := &"visitor_ignored"
## The carriage came back to the refuge. No args.
const REFUGE_RETURNED := &"refuge_returned"
## A consequence rule's condition held at its checkpoint. Args: rule.
const RULE_FIRED := &"rule_fired"

const ALL: Array[StringName] = [DOOR_OPENED, DOOR_HELD, VISITOR_IGNORED, REFUGE_RETURNED, RULE_FIRED]

## The args each type carries, which the catalog checks condition filters
## against, so a misspelled key fails in CI instead of never matching.
const ARGS: Dictionary[StringName, Array] = {
	DOOR_OPENED: ["visitor"],
	DOOR_HELD: ["visitor"],
	VISITOR_IGNORED: ["visitor"],
	REFUGE_RETURNED: [],
	RULE_FIRED: ["rule"],
}


static func is_known(type: StringName) -> bool:
	return ALL.has(type)
