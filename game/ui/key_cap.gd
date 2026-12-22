# The box of a key on the HUD (card #103, docs/hud.md, section 4): the name of an
# action for the device in use (game/ui/input_prompts.gd), in a box with rounded
# corners, a light border of 1 px and a dark fill, or in a circle for a
# controller's one-letter buttons (A, B, X, Y). Drawn here on the 480×270 grid,
# as the sight is, with no text in an image (docs/arquitetura.md, section 10).
# It reads the name again when the device or the language changes and each time
# it comes on screen, so a key moved in the InputMap is told right (review of
# #102, the map's hint), and hides itself while the device has nothing for its
# action, so no empty box is left on the screen.
# While beating (the contest at the door) its colours swap a few times a second,
# with no meter: the price never shows (docs/brainstorm.md).
# Beside a plaque there is no room for a word as long as "Espaço" (card #144): a
# short cap draws the bar of the space key instead, still read from the InputMap.
# Left out on purpose: icons of the pad's buttons, until there is art for them;
# a box hidden for want of a key noticing a key given to its action while it is
# off screen (no options screen moves keys yet).
class_name KeyCap
extends Control

const BORDER := Color("#B68F75")
const FILL := Color("#110B08")
## Pixels between the name and the border: across, above the capitals and
## below the baseline, where the descenders (the ç of "Espaço") go.
const PAD_ACROSS := 3.0
const PAD_ABOVE := 2.0
const PAD_BELOW := 3.0
## The capitals' height as a share of the font size: Pixelify Sans draws them
## 700 units tall in 1000 (Godot gives no cap height), so the box hugs them
## instead of the font's whole line.
const CAP_SHARE := 0.7
const BEATS_PER_SECOND := 4.0
## The space bar as drawn, on the grid: how wide, and how tall its ends stand.
const BAR := Vector2(11.0, 3.0)

## The action whose key this box names (an intention of two axes, as "move",
## takes its four actions: InputPrompts.name_for).
@export var action: StringName:
	set(value):
		action = value
		_update()
## Twice the size: the key of the contest, in the middle of the screen.
@export var big := false:
	set(value):
		big = value
		_update()
## Draws the space key as its bar instead of its name, where a word is too wide.
@export var short := false:
	set(value):
		short = value
		_update()
## Hides while the device has no key for the action; off where the box keeps
## a place in a grid (the pause's list of controls), which hidden boxes shift.
@export var hides_when_unbound := true:
	set(value):
		hides_when_unbound = value
		_update()
## Off when the screen hides the box for a reason of its own (the focus on
## another button); the box still hides itself with no key.
var wanted := true:
	set(value):
		if value != wanted:
			wanted = value
			_update()
## The colours swap in time, asking for presses.
var beating := false:
	set(value):
		if value == beating:
			return
		beating = value
		_beat = 0.0
		set_process(value)
		queue_redraw()

var _name := ""
var _beat := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size_flags_vertical = SIZE_SHRINK_CENTER
	set_process(false)


func _ready() -> void:
	add_to_group(InputPrompts.GROUP)
	_update()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		_update()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_update()


func _on_input_device_changed() -> void:
	_update()


## The name the box shows now; "" while the device has no key for the action.
func key_name() -> String:
	return _name


## Whether the box shows the space bar's drawing instead of a name.
func draws_the_bar() -> bool:
	return short and _name != "" and _name == String(TranslationServer.translate(InputPrompts.KEY_NAME_KEYS[KEY_SPACE]))


func _process(delta: float) -> void:
	_beat += delta
	queue_redraw()


func _update() -> void:
	_name = InputPrompts.name_of(action) if action != &"" else ""
	visible = wanted and (_name != "" or not hides_when_unbound)
	var font := get_theme_font(&"font", &"Label")
	var font_size := _font_size()
	var line := _scale()
	var width := BAR.x * line if draws_the_bar() else font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var box := Vector2(
		ceilf(width + PAD_ACROSS * 2.0 * line + line * 2.0),
		_cap_height() + (PAD_ABOVE + PAD_BELOW) * line + line * 2.0,
	)
	if _round():
		box = Vector2.ONE * maxf(box.x, box.y)
	custom_minimum_size = box
	update_minimum_size()
	queue_redraw()


func _draw() -> void:
	if _name == "":
		return
	var lit := beating and fmod(_beat * BEATS_PER_SECOND, 1.0) < 0.5
	var fill := BORDER if lit else FILL
	var ink := FILL if lit else BORDER
	var box := Rect2(Vector2.ZERO, size.floor())
	var line := _scale()
	if _round():
		var middle := (box.size * 0.5).floor()
		var radius := floorf(minf(box.size.x, box.size.y) * 0.5)
		draw_circle(middle, radius, ink, true, -1.0, false)
		draw_circle(middle, radius - 1.0, fill, true, -1.0, false)
	else:
		# The corners are cut by one pixel: rounded on the 480×270 grid.
		draw_rect(Rect2(box.position + Vector2(line, 0.0), Vector2(box.size.x - line * 2.0, box.size.y)), ink)
		draw_rect(Rect2(box.position + Vector2(0.0, line), Vector2(box.size.x, box.size.y - line * 2.0)), ink)
		draw_rect(box.grow(-line), fill)
	if draws_the_bar():
		var bar := BAR * line
		var at := ((box.size - bar) * 0.5).floor()
		draw_rect(Rect2(at.x, at.y + bar.y - line, bar.x, line), ink)
		draw_rect(Rect2(at.x, at.y, line, bar.y), ink)
		draw_rect(Rect2(at.x + bar.x - line, at.y, line, bar.y), ink)
		return
	var font := get_theme_font(&"font", &"Label")
	var font_size := _font_size()
	var width := font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var baseline := floorf((box.size.y - _cap_height() - (PAD_ABOVE + PAD_BELOW) * line) * 0.5) + PAD_ABOVE * line + _cap_height()
	draw_string(font, Vector2(floorf((box.size.x - width) * 0.5), baseline), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func _font_size() -> int:
	return get_theme_font_size(&"font_size", &"Label") * (2 if big else 1)


func _cap_height() -> float:
	return ceilf(_font_size() * CAP_SHARE)


func _scale() -> float:
	return 2.0 if big else 1.0


# A controller's one-letter button reads as a round button, as on the pad.
func _round() -> bool:
	return InputPrompts.device == InputPrompts.Device.PAD and _name.length() == 1
