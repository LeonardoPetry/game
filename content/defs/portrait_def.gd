# A portrait at the door (card #44; docs/brainstorm.md, "Movimento a partir de
# uma imagem só"): one image moved by the shader, plus the eyes-closed variant
# for blinking and a normal map for the lantern. The three come from the art
# pipeline (python tools/art_pipeline portrait), which also prints the eye box
# and points; they are kept here, so they can be adjusted by hand.
# Left out on purpose: a breathing mask image. The shader breathes inside the
# figure's own outline, stretching what is above `shoulders` down to the waist.
class_name PortraitDef
extends Resource

## Stable id, "portrait." prefix.
@export var id: StringName
@export var texture: Texture2D
## The same portrait with the eyes closed, cut with the base's frame: only
## eye_rect of it is ever drawn, over the base.
@export var eyes_closed: Texture2D
## Relief for the lantern, green up as Godot reads it.
@export var normal_map: Texture2D
## Where the eyes close, in pixels of the portrait.
@export var eye_rect: Rect2i
## The middle of the left and the right eye, where the shine shows when an eye
## catches the lantern.
@export var eye_points: PackedVector2Array
## How far down the shoulders are, as a fraction of the portrait's height: what
## is above rises whole with each breath, and the chest stretches from here to
## the waist at the bottom.
@export_range(0.0, 1.0) var shoulders: float = 0.45
