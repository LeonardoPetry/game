# Something the player can find at a stop (docs/brainstorm.md, "O que se
# encontra"): a thing painted into the view, never a glowing icon. Where it
# may lie, and what shows it there, belongs to each stop (StopFindDef), so the
# same can of oil can lie at two of them.
# Left out on purpose: its name and its shape in the hold (#58), what it becomes
# at the refuge (#50) and taking it with the hook (#56).
class_name FindDef
extends Resource

## Stable id, "find." prefix.
@export var id: StringName
## The cut-out thing, from the art pipeline (python tools/art_pipeline process
## item).
@export var texture: Texture2D
## How tall the image stands in the world, in metres.
@export var height: float = 0.5
