# The Apresentador on foot around the broken cart (card #216, on trial): he walks to
# where the player is, and a look holds him in a bow. Each look holds him for less,
# as on the road (core/run/pursuit.gd), and staring does not hold him for ever, or
# the player would back away with their eyes on him and never be afraid.
# On the ground, in metres: x and z of the carriage's space.
# Left out on purpose: the core, whose pursuit counts time behind the carriage and
# not a place. If the trial passes, the rule goes there with facts and the save, and
# this file goes with the branch.
class_name TrialPursuer
extends RefCounted

## Metres per second, and how many times as fast while the player rummages.
const SPEED := 0.27
const NOISE := 1.35
## Seconds each look holds him; from there on, the last one.
const BOWS: Array[float] = [8.0, 6.5, 5.5, 4.5, 3.5, 2.5]
## Seconds unseen after which a look is a new one, and for him to straighten up.
const LOOK_AGAIN := 2.5
const STRAIGHTENS := 0.8
## How near he takes whoever he comes for.
const REACH := 1.1

var at: Vector2
var bows := 0
## What he goes round: x and z of its middle, and its radius.
var solids: Array[Vector3] = []

var _bow_left := 0.0
var _unseen := INF


func _init(from: Vector2) -> void:
	at = from


func advance(delta: float, toward: Vector2, seen: bool, noise := false) -> void:
	if seen:
		if _unseen >= LOOK_AGAIN:
			_bow_left = BOWS[mini(bows, BOWS.size() - 1)]
			bows += 1
		_unseen = 0.0
	else:
		_unseen += delta
		if _unseen >= STRAIGHTENS:
			_bow_left = 0.0
	if bowing():
		_bow_left -= delta
		return
	var stride := SPEED * (NOISE if noise else 1.0) * delta
	var way := (toward - at).limit_length(stride)
	at += way
	for solid: Vector3 in solids:
		var middle := Vector2(solid.x, solid.y)
		var off := at - middle
		if off.length() >= solid.z or toward.distance_to(middle) < solid.z:
			continue
		# Along its edge, the way that goes on toward them.
		var along := off.orthogonal().normalized()
		if along.dot(toward - at) < 0.0:
			along = -along
		at = middle + (off + along * stride).normalized() * solid.z


## Whether a look holds him now.
func bowing() -> bool:
	return _bow_left > 0.0001


func has_reached(whom: Vector2) -> bool:
	return not bowing() and at.distance_to(whom) <= REACH
