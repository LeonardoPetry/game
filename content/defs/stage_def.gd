# The stage outside the carriage on a region's roads (docs/brainstorm.md, "Como
# a imagem final é montada"; card #48): the sky, the painted layers standing
# beside the road and the fog that hides where they begin and end. The region
# is data, not a scene made by hand: a new region is a new StageDef.
# Left out on purpose: a stage per road (every road of a region shares its
# stage until the roads differ, docs/brainstorm.md, "Estradas"). The view
# of a stop is its StopDef's, drawn on this same stage (#55).
class_name StageDef
extends Resource

## Stable id, "stage." prefix.
@export var id: StringName
## The sky, far behind every layer: it never moves while the carriage rides.
@export var sky: Texture2D
## The layers, each repeated along both sides of the road.
@export var layers: Array[StageLayerDef] = []
## The road in 3D (card #184, game/stage/road_view.gd): of the layers, only the ones
## past it stay, dark against the sky. Off, the road is the painted layers.
@export var in_3d := false
## The earth of the ground, in grey and repeated (tools/art_pipeline/ground.py).
## Without it the ground is flat.
@export var ground: Texture2D
## The tone of the ground of the road and between the panels.
@export var ground_color: Color = Color(0.1, 0.08, 0.07)
## What the fog turns things into, also where nothing stands.
@export var fog_color: Color = Color(0.13, 0.12, 0.12)
## How far from the eye the fog begins and where nothing shows through it, in
## metres.
@export var fog_begin: float = 6.0
@export var fog_end: float = 60.0
