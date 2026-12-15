# The fixed points where consequence rules are checked (docs/arquitetura.md,
# section 4). A rule names one of these in its checkpoint; the catalog rejects
# any other name, so a typo in a .tres fails in CI instead of never firing.
class_name Checkpoints
extends RefCounted

## The carriage is back at the refuge.
const REFUGE_RETURN := &"refuge_return"
## The carriage enters a region.
const REGION_ENTER := &"region_enter"
## A new day begins.
const DAY_START := &"day_start"
## The carriage arrives at a stop.
const STOP_ARRIVE := &"stop_arrive"

const ALL: Array[StringName] = [REFUGE_RETURN, REGION_ENTER, DAY_START, STOP_ARRIVE]


static func is_known(checkpoint: StringName) -> bool:
	return ALL.has(checkpoint)
