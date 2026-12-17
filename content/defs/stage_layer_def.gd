# One painted layer of a stage (docs/brainstorm.md, "Como a imagem final é
# montada"): a cut-out panel standing beside the road at a distance, repeated
# along it so the carriage never reaches its end. It lives inside its
# StageDef's file, so it has no id of its own, like the conditions of a rule.
# Left out on purpose: a layer on one side of the road only. Every layer
# stands on both sides, the far one shifted by half a panel, until some region
# needs a side of its own.
class_name StageLayerDef
extends Resource

## The cut-out layer, from the art pipeline (python tools/art_pipeline process
## scenery).
@export var texture: Texture2D
## How far from the middle of the road the panel stands, in metres.
@export var distance: float = 10.0
## How tall the panel is, in metres; its width follows the image.
@export var height: float = 10.0
## How far the panel's bottom edge sits above the ground, in metres. Below zero
## it sinks the layer's own painted ground under the road's, or above zero lifts
## it: the lever card #65 (question 3) asked of the stage, should a far layer
## hide behind a nearer one.
@export var rise: float = 0.0
