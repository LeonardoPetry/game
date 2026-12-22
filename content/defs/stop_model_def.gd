# A stop in 3D (card #184), which stands in the place of its painting where the
# region's road is in 3D (StageDef.in_3d): its pieces, its small lights and the
# ground it needs. It lives inside its StopDef's file, so it has no id of its own.
# Every place is measured as the painting's is (game/stop/stop_view.gd): x along
# it, -z away from the carriage, heights from the ground up, in metres.
# Left out on purpose: where the finds hang, which is each find's own
# (StopFindDef.model_at).
class_name StopModelDef
extends Resource

@export var pieces: Array[StopPieceDef] = []
## The first one casts the shadows.
@export var lights: Array[StopLightDef] = []
## Where candles burn: the flames themselves, with no light of their own.
@export var flames: PackedVector3Array = PackedVector3Array()
## The ground the road's things leave free: x, z and radius of each circle.
@export var clearings: PackedVector3Array = PackedVector3Array()
