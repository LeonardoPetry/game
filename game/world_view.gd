# The world as the player sees it (docs/arquitetura.md, section 9): the 480×270
# World viewport drawn through the final shader (game/shaders/final.gdshader),
# plus the AccentMask viewport that tells the shader where red may appear.
#
# AccentMask shares the World's 2D canvas and 3D world and draws only what is on
# the accent layer (render layer 20, named "accent" in the project settings), on
# a transparent background. Content opts in through mark_accent(), which adds
# ACCENT_LAYER to VisualInstance3D.layers in 3D and to CanvasItem.visibility_layer
# in 2D, there on every parent too: a viewport draws a 2D item only when the item
# and all its parents share a layer with its cull mask. The mask camera copies
# the World's cameras right before each frame is drawn, so the mask lines up with
# what the World shows.
#
# Not seen by the mask: 2D content inside a CanvasLayer (or a ParallaxBackground,
# which is one) under the World, since a CanvasLayer draws on a canvas of its own;
# mark_accent() reports it as an error. Parallax goes in Parallax2D instead.
# Nor occlusion, unless what is in front says so with cover_accent() (card #97):
# a marked thing behind an unmarked one still marks those pixels, and there the
# colour of what is in front decides (docs/arquitetura.md, 9).
#
# World picks physics objects under the cursor, for the click on the cabin's
# door (card #83).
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


## Puts `node` on the accent layer, where the final shader lets red through.
## In 2D its parents get the layer too (added, so they stay visible as before):
## a parent that draws something then has its own pixels marked as well.
static func mark_accent(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers |= ACCENT_LAYER
		return
	if node is Node3D:
		push_error("%s é um Node3D sem desenho: marque cada VisualInstance3D dele" % node.get_path())
		return
	var item := node
	while item is CanvasItem:
		(item as CanvasItem).visibility_layer |= ACCENT_LAYER
		item = item.get_parent()
	if item is CanvasLayer:
		push_error("%s está num CanvasLayer: a máscara de destaque não o vê" % node.get_path())


## Changes the layers of what may be lit already. Set directly, Godot 4.7.2
## (Forward+) leaves it paired with the lights that no longer reach it, and
## reports a "BUG, indexing did not unpair geometries from light" once they go;
## hidden, it leaves every pair first.
static func set_layers(node: VisualInstance3D, layers: int) -> void:
	if node.layers == layers:
		return
	var shown := node.visible
	node.visible = false
	node.layers = layers
	node.visible = shown


## Lets `node` cover the accent behind it: without this the mask sees through it,
## and a board near enough to red turned red where a marked thing stood behind.
## The cover is a child with the same shape that only the mask's camera draws.
## Call it on what is plain and may stand in front of marked things. What is
## drawn nearer than it is (its material's z_clip_scale) covers from there too.
static func cover_accent(node: MeshInstance3D, z_clip_scale := 1.0) -> MeshInstance3D:
	var cover := MeshInstance3D.new()
	cover.name = "AccentCover"
	cover.mesh = node.mesh
	cover.layers = ACCENT_LAYER
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material_ := cover_material()
	material_.set_shader_parameter(&"near_scale", z_clip_scale)
	cover.material_override = material_
	node.add_child(cover)
	return cover


## What a cover wears, for what is not one mesh (the camp's grass).
static func cover_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/shaders/accent_cover.gdshader")
	return material


func _ready() -> void:
	_mask.world_2d = world.world_2d
	_mask.canvas_cull_mask = ACCENT_LAYER
	_mask_camera.cull_mask = ACCENT_LAYER
	# The camera's own environment keeps the World's sky and fog out of the mask:
	# a sky would mark every pixel as accent.
	var clear := Environment.new()
	clear.background_mode = Environment.BG_CLEAR_COLOR
	_mask_camera.environment = clear
	(material as ShaderMaterial).set_shader_parameter(&"accent_mask", _mask.get_texture())


# Right before drawing, after every _process, Tween and Timer: copying the
# cameras in _process left the mask a frame behind a camera a Tween moved.
func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_world)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow_world):
		RenderingServer.frame_pre_draw.disconnect(_follow_world)


func _process(delta: float) -> void:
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
