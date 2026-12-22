# The whole figure of a visitor (card #126), for where the player sees them from
# any side: on the bench, riding inside. The door keeps the portrait. Saved
# inside the visitor's .tres, as the voice is. The model comes from
# tools/blender/, with a skeleton and the animation SIT.
class_name BodyDef
extends Resource

## The model's animation that holds it seated.
const SIT := &"sit"

@export var model: PackedScene
## The paint, laid over the model without filtering.
@export var albedo: Texture2D
## The same paint with the eyelids down, the same size: the blink swaps them.
@export var eyes_closed: Texture2D
