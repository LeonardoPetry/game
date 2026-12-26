# Something the player can find at a stop (docs/brainstorm.md, "O que se
# encontra"): a thing painted into the view, never a glowing icon. Where it
# may lie, and what shows it there, belongs to each stop (StopFindDef), so the
# same can of oil can lie at two of them.
# Cargo is independent of its layout in the hold (#177).
class_name FindDef
extends Resource

## Stable id, "find." prefix.
@export var id: StringName
## Empty for supplies. A stage prop stays on the playbill across expeditions.
@export var show_piece: StringName
@export var cargo_name_key: String
@export var feeds_carriage := false
@export var heals_hand := false
## Only bonus reserves beyond normal reach have a cost. The rest stays accessible.
@export_range(0, 10) var arm_keeps := 0
@export var oil_gain := 0
## A page offer, available only while carrying this find.
@export var page_trade: ChoiceDef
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
