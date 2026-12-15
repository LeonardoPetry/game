# The world as the player sees it (docs/arquitetura.md, section 9): the 480×270
# World viewport drawn through the final shader (game/shaders/final.gdshader),
# plus the AccentMask viewport that tells the shader where red may appear.
#
# AccentMask shares the World's 2D canvas and 3D world and draws only what is on
# the accent layer (render layer 20, named "accent" in the project settings), on
# a transparent background. Content opts in by setting its layer: CanvasItem.
# visibility_layer for 2D, VisualInstance3D.layers for 3D, both to ACCENT_LAYER.
# The mask camera copies the World's cameras every frame, so the mask lines up
# with what the World shows.
#
# AccentMask lives inside World on purpose: a SubViewportContainer draws every
# SubViewport child it has, and the mask must not be drawn on screen.
class_name WorldView
extends SubViewportContainer

const WORLD_SIZE := Vector2i(480, 270)
## Render layer 20 ("accent"), as a bit mask, for 2D and 3D alike.
const ACCENT_LAYER := 1 << 19

## Seconds between two grain patterns; 0 keeps the grain still, like paper.
@export var grain_interval := 0.0

@onready var world: SubViewport = $World
@onready var _mask: SubViewport = $World/AccentMask
@onready var _mask_camera: Camera3D = $World/AccentMask/Camera

var _grain_clock := 0.0


func _ready() -> void:
	# After the content's own _process, so the mask copies where the cameras
	# are in this frame, not where they were in the last one.
	process_priority = 1000
	_mask.world_2d = world.world_2d
	_mask.canvas_cull_mask = ACCENT_LAYER
	_mask_camera.cull_mask = ACCENT_LAYER
	# The camera's own environment keeps the World's sky and fog out of the mask:
	# a sky would mark every pixel as accent.
	var clear := Environment.new()
	clear.background_mode = Environment.BG_CLEAR_COLOR
	_mask_camera.environment = clear
	(material as ShaderMaterial).set_shader_parameter(&"accent_mask", _mask.get_texture())


func _process(delta: float) -> void:
	_follow_world()
	if grain_interval > 0.0:
		_grain_clock += delta
		if _grain_clock >= grain_interval:
			_grain_clock = 0.0
			var material_ := material as ShaderMaterial
			material_.set_shader_parameter(
				&"grain_seed", fmod(float(material_.get_shader_parameter(&"grain_seed")) + 17.0, 997.0)
			)


func _follow_world() -> void:
	_mask.size = world.size
	_mask.canvas_transform = world.canvas_transform
	_mask.global_canvas_transform = world.global_canvas_transform
	var camera := world.get_camera_3d()
	if camera == null or camera == _mask_camera:
		return
	_mask_camera.global_transform = camera.global_transform
	_mask_camera.projection = camera.projection
	_mask_camera.fov = camera.fov
	_mask_camera.size = camera.size
	_mask_camera.near = camera.near
	_mask_camera.far = camera.far
	_mask_camera.keep_aspect = camera.keep_aspect
	_mask_camera.h_offset = camera.h_offset
	_mask_camera.v_offset = camera.v_offset
	_mask_camera.current = true
