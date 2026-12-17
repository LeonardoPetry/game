# A find at a stop (docs/brainstorm.md, "Paradas"): where it lies in the
# painting, whether the run puts it there and which searches show it. It lives
# inside its StopDef's file, so it has no id of its own: the run and the facts
# name it by its stop and its find.
# Left out on purpose: how many of the find lie there (the hold, #58).
class_name StopFindDef
extends Resource

@export var find: FindDef
## The middle of the find, in pixels of the stop's first layer.
@export var at: Vector2i
## Chance of lying there in a run. A rumor about it (RumorDef.find) decides
## instead.
@export_range(0.0, 1.0) var chance: float = 0.5
## The searches that show it, the only way it counts as seen.
@export var revealed_by: Array[InvestigationDef] = []
## Painted from the moment the carriage arrives, too small to make out from the
## window: the periscope only brings it close. Off, it stays in the dark until
## one of the searches shows it.
@export var in_plain_sight: bool = false
