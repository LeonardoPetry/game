# A light of a stop in 3D (StopModelDef, card #184).
class_name StopLightDef
extends Resource

## How it burns, which gives each stop a mood of its own. FLICKER: a flame. ORBIT:
## carried slowly round its place, so what stands about it sweeps the ground with
## its shadow. DYING: a lamp at its last oil, which fails and comes back. EMBER:
## breathes. PASSED: someone crosses before it now and then.
enum Burn { FLICKER, ORBIT, DYING, EMBER, PASSED }

@export var color := Color.WHITE
@export var energy := 1.0
## How far it reaches, in metres.
@export var reach := 5.0
@export var at: Vector3
@export var burn := Burn.FLICKER
## It hangs on the piece that turns, and goes round with it.
@export var turns := false
