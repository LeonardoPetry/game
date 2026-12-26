# A find at a stop (docs/brainstorm.md, "Paradas"): where it lies in the
# painting, whether the run puts it there and which searches show it. It lives
# inside its StopDef's file, so it has no id of its own: the run and the facts
# name it by its stop and its find.
# Left out on purpose: how many of the find lie there (the hold, #58).
class_name StopFindDef
extends Resource

@export var find: FindDef
## The first caller at this stop carries the prop and offers this exchange.
@export var trade: ChoiceDef
## The middle of the find, in pixels of the stop's first layer.
@export var at: Vector2i
## Where its middle hangs on the stop in 3D (StopDef.model), in metres: along the
## stop, and up from the ground. It stays on the plane the hook and the periscope
## aim at, so the search is the same on both.
@export var model_at := Vector2.INF
## Chance of lying there in a run. A rumor about it (RumorDef.find) decides
## instead.
@export_range(0.0, 1.0) var chance: float = 0.5
## It lies here only from this expedition of the run on: a piece of the show left behind,
## found again before the carousel (card #171). Zero lies from the start.
@export_range(0, 99) var from_expedition := 0
## The searches that show it. With the lightning (shown_by_lightning), the only
## ways it counts as seen; one of the two at least.
@export var revealed_by: Array[InvestigationDef] = []
## The flash of a lightning shows it, when one falls while the player looks at the
## stop from the window or the periscope (card #90).
@export var shown_by_lightning := false
## Painted from the moment the carriage arrives, too small to make out from the
## window: the periscope only brings it close. Off, it stays in the dark until
## one of the searches shows it.
@export var in_plain_sight: bool = false
## It goes round with the stop (StopDef.turn_seconds): in plain sight, but the hook
## reaches it only with the lantern out, when it comes by (card #175).
@export var turns_in_the_dark := false
## In 3D, the node of the turning piece it is tied to, and where from that node's foot.
@export var tied_to: StringName = &""
@export var tied_at := Vector3.ZERO
