# Renders the world view (game/world_view.tscn) off screen and reads back the
# pixels the player would see, for the render tests in tests/render/.
#
# Why a fixture: the final shader only runs with a real renderer, so these tests
# need a window (tools/test.sh runs them in a second, windowed pass). Each test
# builds the world view inside its own SubViewport, at a known scale, puts content
# in the World viewport and reads the result after the frame is drawn.
#
# Left out on purpose: comparing against stored screenshots. The tests check
# properties (every pixel is a palette tone, red only where marked), which stay
# true when the tuning numbers change.
extends RefCounted

const WORLD_VIEW := "res://game/world_view.tscn"
const PALETTE := "res://assets/graphics/palette/palette.png"
const PALETTE_ACCENT := "res://assets/graphics/palette/palette_accent.png"

var screen: SubViewport
var view: WorldView
var world: SubViewport


## Builds the world view at `scale` screen pixels per world pixel, under `parent`.
func build(parent: Node, scale: int = 1) -> void:
	screen = SubViewport.new()
	screen.size = WorldView.WORLD_SIZE * scale
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view = (load(WORLD_VIEW) as PackedScene).instantiate()
	# Anchored to the whole screen viewport, so it takes the screen's size.
	view.stretch_shrink = scale
	screen.add_child(view)
	parent.add_child(screen)
	world = view.world


## Waits until the content added to the world is on the screen image.
func render(tree: SceneTree) -> Image:
	for i: int in 3:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	var image := screen.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


func free_all() -> void:
	if is_instance_valid(screen):
		screen.queue_free()


## A flat rectangle of `color` covering `rect` (world pixels), on the accent
## layer when `accent` is true.
func add_rect(rect: Rect2, color: Color, accent: bool = false) -> ColorRect:
	var shape := ColorRect.new()
	shape.position = rect.position
	shape.size = rect.size
	shape.color = color
	if accent:
		shape.visibility_layer = WorldView.ACCENT_LAYER
	world.add_child(shape)
	return shape


static func tones(path: String) -> Array[Color]:
	var image: Image = (load(path) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGB8)
	var out: Array[Color] = []
	for x: int in image.get_width():
		out.append(image.get_pixel(x, 0))
	return out


## Distinct colors of `image`, as a dictionary color -> pixel count.
static func histogram(image: Image, rect: Rect2i = Rect2i()) -> Dictionary:
	if rect.size == Vector2i.ZERO:
		rect = Rect2i(Vector2i.ZERO, image.get_size())
	var counts := {}
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var c := image.get_pixel(x, y)
			counts[c] = int(counts.get(c, 0)) + 1
	return counts
