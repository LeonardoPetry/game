# The carriage seen from outside (card #118): the model Tripo generated and
# tools/blender/exterior.py reshaped, with the lantern lit. Nothing instances
# it yet: the player never leaves the carriage (docs/brainstorm.md, "Onde se
# anda"), and around today's 2 x 2 m cabin its walls would close the side
# windows. It is ready for whoever needs the carriage seen from outside (the
# refuge's campfire, #97, or the body around a cabin that has grown).
#
# The model's origin is the middle of the cabin's floor, as in carriage.tscn,
# with its door wall at the cabin's door (-Z): put where the cabin is, it wraps
# it. Its wheels stand GROUND_BELOW_FLOOR under that origin, deeper than the
# stage's ground of today (game/stage/stage.gd, GROUND_HEIGHT).
#
# Only the lantern's glass is red, and only it is marked as accent
# (docs/arquitetura.md, section 9): the rest wears the palette's base tones.
#
# Left out on purpose: collision (the scene that places it decides), the door
# as a piece that opens, and the lantern's flame, which belongs to the oil of
# the cabin's lantern (card #57).
extends Node3D

## How far below the origin (the cabin's floor) the wheels touch the ground.
const GROUND_BELOW_FLOOR := 1.35

@onready var _glass: MeshInstance3D = $Model/lantern_glass
@onready var _light: OmniLight3D = %LanternLight


func _ready() -> void:
	WorldView.mark_accent(_glass)
	# The light burns inside the glass: a glass that cast shadows would hold it
	# in, as the cabin's lantern did (card #117).
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placed from the glass and not by hand, so a model generated again keeps
	# its light where its lantern is.
	_light.position = to_local(_glass.global_transform * _glass.get_aabb().get_center())
