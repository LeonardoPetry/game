# A stop (docs/brainstorm.md, "Paradas"; card #55): the fixed view the carriage
# halts in front of at a point of the map, and what may be found in it. The sky
# and the background come from the region's StageDef, which its stops share
# ("Custo de arte"), so a stop only brings its own foreground.
# Left out on purpose: a sky of its own (card #67 decides which stop gets which).
class_name StopDef
extends Resource

## Stable id, "stop." prefix.
@export var id: StringName
## The place, the nearest painted layers. The finds lie on the first.
@export var layers: Array[StageLayerDef] = []
## The mean tone of the painted earth at the end the window looks at, the right
## one: the stage's ground takes it there, and the earth does not end in a cut
## (card #119). `python tools/art_pipeline ground-end` measures both.
@export var ground_color: Color = Color(0.1, 0.08, 0.07)
## How high the painted earth stands at that end, in metres: past it the stage
## carries it on, down to the ground.
@export var earth_height: float = 0.0
## The stop in 3D, shown instead of the painting on a road in 3D
## (StageDef.in_3d). Without it the painting stands there too.
@export var model: StopModelDef
## What may be found here, each find at most once.
@export var finds: Array[StopFindDef] = []
## A free flash after this many seconds watching. Zero leaves it to the weather.
@export var flash_after_seconds: int = 0
## Seconds of a whole turn of the pieces that turn (StopPieceDef.turns), which go round
## only with the lantern out (card #175). Zero is a stop that stands.
@export var turn_seconds: int = 0
## The show ends here (card #179): with its three pieces the carriage halts for good, and
## the rope lowers the curtain.
@export var ends_the_show := false
