# Something the player can find at a stop (docs/brainstorm.md, "O que se
# encontra"): a thing painted into the view, never a glowing icon. Where it
# may lie, and what shows it there, belongs to each stop (StopFindDef), so the
# same can of oil can lie at two of them.
# Left out on purpose: its name and its shape in the hold (#58) and what it
# becomes at the refuge (#50).
class_name FindDef
extends Resource

## Stable id, "find." prefix.
@export var id: StringName
## Empty for supplies. A stage prop stays on the playbill across expeditions.
@export var show_piece: StringName
## The cut-out thing, from the art pipeline (python tools/art_pipeline process
## find), with as many pixels a metre as the stops' paintings (card #110).
@export var texture: Texture2D
## How tall the image stands in the world, in metres.
@export var height: float = 0.5
## The thing in 3D, for the stops in 3D (card #184), as large as the image and
## with its middle in the same place (tools/blender/finds.py).
@export var model: PackedScene
## The wind takes it (card #211): it beats in place, and one that shows with the
## carriage already there is dragged in.
@export var blown := false
