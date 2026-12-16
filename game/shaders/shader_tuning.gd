# Tuning scene of the final shader (card #40): one reference image drawn in the
# world, through the shader, and the same image untouched on the other side of a
# split, so the shader can be tuned against the concept boards it must match.
#
# The images are the three boards of arte/referencia/ (card #35) and a test ramp
# (brightness, hues and a red light on the accent layer). arte/ is out of the
# Godot import (.gdignore), so the boards are read from disk: this scene works
# only when run from the project folder, never in an exported game.
#
# Controls (built-in ui_* actions, so no key is checked directly):
#   ui_left / ui_right  previous / next image
#   ui_accept (Enter)   split -> all through the shader -> all untouched
#   ui_select (Space)   the image on the accent layer or not (red allowed or not)
#
# To open it: the scene game/shaders/shader_tuning.tscn, with F6 in the editor,
# or `godot --path . res://game/shaders/shader_tuning.tscn` from the project.
#
# Left out on purpose: on-screen text, which would need translation keys for a
# tool only the two of us use. The tuning numbers are the shader parameters of
# game/world_view.tscn, edited in the inspector while this scene runs.
extends Node

const BOARDS: Array[String] = [
	"arte/referencia/prancha_1_quadro_conceitual.png",
	"arte/referencia/prancha_2_painel_gotico.png",
	"arte/referencia/prancha_3_carruagem_viva.png",
]
const SPLIT_X := 240

enum Mode { SPLIT, SHADED, RAW }

@onready var _view: WorldView = $WorldView
@onready var _raw_clip: Control = $Interface/RawClip
@onready var _raw: TextureRect = $Interface/RawClip/Raw
@onready var _divider: ColorRect = $Interface/Divider

var _images: Array[Texture2D] = []
var _index := 0
var _mode := Mode.SPLIT
var _accent := true
var _shaded: TextureRect


func _ready() -> void:
	for path: String in BOARDS:
		_images.append(_load_board(path))
	_images.append(_test_ramp())
	_shaded = TextureRect.new()
	_view.world.add_child(_shaded)
	_show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_right"):
		_index = (_index + 1) % _images.size()
	elif event.is_action_pressed(&"ui_left"):
		_index = (_index + _images.size() - 1) % _images.size()
	# ui_select first: Space is in both actions by default, Enter only in ui_accept.
	elif event.is_action_pressed(&"ui_select"):
		_accent = not _accent
	elif event.is_action_pressed(&"ui_accept"):
		_mode = ((_mode + 1) % Mode.size()) as Mode
	else:
		return
	_show()


## Shows image `index` in `mode`, as the controls would.
func show_image(index: int, mode: Mode, accent: bool) -> void:
	_index = index
	_mode = mode
	_accent = accent
	_show()


func image_count() -> int:
	return _images.size()


func _show() -> void:
	var texture := _images[_index]
	var at := (Vector2(WorldView.WORLD_SIZE) - texture.get_size()) / 2.0
	# A TextureRect keeps its size when the texture changes: set it, or a board
	# shown after the wider ramp comes out stretched.
	for rect: TextureRect in [_shaded, _raw]:
		rect.texture = texture
		rect.stretch_mode = TextureRect.STRETCH_KEEP
		rect.size = texture.get_size()
	_shaded.position = at
	# Set, not WorldView.mark_accent(): the toggle must also take the mark away,
	# and _shaded is a direct child of the World, so no parent needs the layer.
	_shaded.visibility_layer = WorldView.ACCENT_LAYER if _accent else 1
	var raw_from := SPLIT_X
	match _mode:
		Mode.SHADED:
			raw_from = WorldView.WORLD_SIZE.x
		Mode.RAW:
			raw_from = 0
	_raw_clip.position = Vector2(raw_from, 0)
	_raw_clip.size = Vector2(WorldView.WORLD_SIZE.x - raw_from, WorldView.WORLD_SIZE.y)
	_raw.position = at - _raw_clip.position
	_divider.visible = _mode == Mode.SPLIT


## A board scaled to the world's height, with an area-like filter: shrinking by
## halves first keeps the fine grain the boards have instead of aliasing it.
func _load_board(path: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://").path_join(path))
	image.convert(Image.FORMAT_RGB8)
	var height := WorldView.WORLD_SIZE.y
	while image.get_height() >= height * 2:
		image.shrink_x2()
	var width := roundi(float(image.get_width()) * height / image.get_height())
	image.resize(width, height, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(image)


## Brightness ramp on top, hues in the middle, and a red light at the bottom.
func _test_ramp() -> Texture2D:
	var size := WorldView.WORLD_SIZE
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for y: int in size.y:
		for x: int in size.x:
			var t := float(x) / (size.x - 1)
			var c: Color
			if y < 90:
				c = Color(t, t, t)
			elif y < 180:
				c = Color.from_hsv(t, 0.6, 0.3 + 0.5 * float(y - 90) / 90.0)
			else:
				var light := clampf(1.0 - Vector2(x - 240, y - 225).length() / 40.0, 0.0, 1.0)
				c = Color8(40, 25, 20).lerp(Color8(188, 79, 61), light)
			image.set_pixel(x, y, c)
	return ImageTexture.create_from_image(image)
