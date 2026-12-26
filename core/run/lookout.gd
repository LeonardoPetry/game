# Who rides inside and keeps watch on the road behind (card #162; docs/run.md,
# section 4; docs/arquitetura.md, section 17). A piece of RunState apart, like the
# Pursuit: it counts the steps to the next look, or to the word of one who tells
# late, and RunRules decides who may, what they see and what they get wrong.
# Left out on purpose: whether what they told was wrong. Nobody in the run knows
# it, so the state does not keep it and no screen can show it.
class_name Lookout
extends RefCounted

## What they tell of the road: nobody, someone far behind, or someone near.
const NOBODY := &"nobody"
const SOMEONE := &"someone"
const NEAR := &"near"
const SIGHTS: Array[StringName] = [NOBODY, SOMEONE, NEAR]

## Who keeps watch, or &"".
var visitor: StringName = &""
## The steps to the next look, or with `saw` to the word about it. It runs on with
## nobody at it, so asking again brings no look sooner.
var left: int = 0
## What a late one saw and has not told yet, or &"".
var saw: StringName = &""


## This one keeps watch from now on, or nobody with &"": what the one before saw
## goes untold. The first look comes in `first` steps at the soonest.
func post(visitor_id: StringName, first: int) -> void:
	visitor = visitor_id
	saw = &""
	if visitor != &"":
		left = maxi(left, first)


## The road is covered, or something louder happened: what they saw is old, and
## they need this long to look again.
func hold(first: int) -> void:
	if visitor != &"":
		post(visitor, first)


func to_dict() -> Dictionary:
	return {"visitor": String(visitor), "left": left, "saw": String(saw)}


static func from_dict(data: Dictionary) -> Lookout:
	var lookout := Lookout.new()
	lookout.visitor = StringName(data["visitor"])
	lookout.left = int(data["left"])
	lookout.saw = StringName(data["saw"])
	return lookout
