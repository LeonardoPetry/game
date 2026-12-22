# The carriage seen from outside (card #128): the model of
# tools/blender/exterior.py, built around the larger cabin. It stands in two
# places: around the cabin (carriage.tscn, around_cabin), where the windows show
# its frame, its ribs and its wheels, and alone, for whoever needs the carriage
# seen from outside (the refuge's campfire, #97), with its lantern lit and its
# openings closed. It replaces the model of card #118, reshaped from a mesh of
# Tripo's.
#
# The model's origin is the middle of the cabin's floor between the windows, as
# in carriage.tscn, with its door wall behind the cabin's door (-Z). Its wheels
# stand on the stage's ground (game/stage/stage.gd, GROUND_HEIGHT).
#
# Its meshes are on a render layer of their own (SHELL_LAYER): the periscope and
# the hook look at the stops from over the roof (game/stop/stop_view.tscn), and
# without it the eaves and the spikes stood in front of the paintings.
#
# Only the lantern's glass is red, and only it is marked as accent
# (docs/arquitetura.md, section 9). Around the cabin the lantern is out and the
# light, its glass and what closes the openings are taken away: the only flame
# there is the cabin's, where the oil is read (card #57).
#
# Left out on purpose: collision (the scene that places it decides), and the
# wheels turning on the road, which nobody sees yet.
extends Node3D

## Render layer 6, "shell", as a bit mask.
const SHELL_LAYER := 1 << 5

## The cabin stands inside: its own door and windows show in the openings.
@export var around_cabin := false

@onready var _glass: MeshInstance3D = $Model/lantern_glass
@onready var _light: OmniLight3D = %LanternLight


func _ready() -> void:
	for part: Node in $Model.find_children("*", "VisualInstance3D", true, false):
		(part as VisualInstance3D).layers = SHELL_LAYER
	if around_cabin:
		# Freed and not hidden: a second LanternLight in the tree would answer for
		# the cabin's to whoever looks it up by name.
		for part: Node in [$Model/door, $Model/panes, _glass, _light]:
			part.free()
		return
	WorldView.mark_accent(_glass)
	# The light burns inside the glass: a glass that cast shadows would hold it
	# in, as the cabin's lantern did (card #117).
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placed from the glass and not by hand, so a model made again keeps its
	# light where its lantern is.
	_light.position = to_local(_glass.global_transform * _glass.get_aabb().get_center())
