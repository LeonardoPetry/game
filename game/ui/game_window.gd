# The window (card #227): the whole screen without a border, on and off by the
# fullscreen action (F11, Alt+Enter) or by the options, and how much the 480×270
# picture is enlarged in it. One node of it sits in every scene the game opens
# (game/flow/start.tscn, game/main.tscn).
#
# The picture grows by whole numbers (docs/arquitetura.md, section 9), so every
# pixel of the grid is as wide as the next: 4 times on 1920×1080, 5 on 2560×1440,
# with what is left over black around it. On a small screen that leaves too much:
# 1366×768 holds 2 times, half the screen's area. There, and only there, the
# picture fills the screen's height or width by a fraction, and the final shader
# (game/shaders/final.gdshader) blends the seams between the grid's pixels.
# Never stretched and never cut: the window keeps 16:9 inside itself.
#
# Out of the whole screen the window opens as large as whole numbers fit in the
# screen it is on, so its frame is never past the edge.
# Left out on purpose: a list of resolutions, which on the desktop's own size
# has nothing to choose; the exclusive mode, whose only gain is a little latency,
# and which blinks when the player switches windows.
class_name GameWindow
extends Node

## Told when the whole screen goes on or off, for the options to say it.
signal changed

const PICTURE := Vector2i(480, 270)
## The share of the screen, along the side that limits the picture, a whole number
## must fill to be kept. 1600×900 gives 0.9, 1680×1050 gives 0.86, and
## 1280×720 0.75, 1366×768 0.7.
const ENOUGH := 0.85
## Room for the window's own title and border, which the usable area counts in.
const FRAME := Vector2i(16, 40)
const LARGEST_WINDOW := 3

## Whether the player wants the whole screen. An exported game opens in it (and
## project.godot opens its window so, for no small window to show first); from
## the editor it opens in a window.
static var fullscreen := OS.has_feature("template")


func _init() -> void:
	# The keys work in the pause too.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Before the interface and before the screens, which never see the key.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"fullscreen"):
		get_viewport().set_input_as_handled()
		set_fullscreen(not fullscreen)
		Options.save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	changed.emit()


## As the game opens: leaves alone a window that already is as the player wants it,
## of whatever size they gave it, unless it does not fit the screen.
func settle() -> void:
	var window := get_window()
	var room := DisplayServer.screen_get_usable_rect(window.current_screen).size
	var too_large := window.mode == Window.MODE_WINDOWED and (window.size.x > room.x or window.size.y > room.y)
	if fullscreen != (window.mode == Window.MODE_FULLSCREEN) or too_large:
		apply()


## Puts the window as the player wants it.
func apply() -> void:
	var window := get_window()
	if fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode == Window.MODE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		window.borderless = false
	if window.mode != Window.MODE_WINDOWED:
		return
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	if room.size.x <= 0:
		return
	window.size = windowed_size(room.size)
	window.position = room.position + (room.size - window.size) / 2 + Vector2i(0, FRAME.y / 4)


## The window's size on a screen with this much room: whole times the picture, up
## to the size the project opens with.
static func windowed_size(room: Vector2i) -> Vector2i:
	var fits := (room - FRAME) / PICTURE
	return PICTURE * clampi(mini(fits.x, fits.y), 1, LARGEST_WINDOW)


## Whether whole numbers fill enough of a window of this size.
static func whole_numbers_serve(size: Vector2i) -> bool:
	var exact := minf(float(size.x) / PICTURE.x, float(size.y) / PICTURE.y)
	return exact < 1.0 or floorf(exact) / exact >= ENOUGH


func _fit() -> void:
	var window := get_window()
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if whole_numbers_serve(window.size) \
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
