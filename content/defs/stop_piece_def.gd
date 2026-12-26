# A model that stands at a stop in 3D (StopModelDef, card #184). What it marks red
# is its "red_" meshes (tools/blender/stops.py).
class_name StopPieceDef
extends Resource

## What its red is: a lamp's glass, a cloth, or a lit window someone walks past.
enum Red { GLASS, CLOTH, WINDOW }

@export var model: PackedScene
## x along the stop and z, which is negative away from the carriage.
@export var at: Vector2
## In radians.
@export var turn := 0.0
@export var size := 1.0
@export var red := Red.GLASS
## It goes round its middle as its stop turns (StopDef.turn_seconds), but for these
## nodes of it, which stay where they lie.
@export var turns := false
@export var stays: Array[StringName] = []
