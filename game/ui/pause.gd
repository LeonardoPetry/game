# The pause (docs/brainstorm.md, "Andar pela cabine e os postos": Esc opens the
# pause, and only the pause stops the clock). Esc or Start stops the tree, which
# stops the clock and everything under Main, frees the cursor and shows the
# options, the first of them the volume of the whole mix (asked by Matheus in card #38, after hearing the
# ambience in the game).
#
# It sits before the interface in Main, and the unhandled input goes from the
# last node to the first, so an Esc reaches it last: an open map, the door and
# the hook's aim each take Esc first to close or to step back, and only an Esc
# nobody used pauses. Its own layer draws it above the interface.
# The options are the rows of game/ui/option_rows.gd (card #227), the same as on
# the start screen. The ambience and the piano go on under the pause (their
# process_mode), so a slider is heard while it moves.
# The cursor needs nothing on the way back: the cabin's posts catch it again on
# their next frame where the mouse looks. The focus does: the slider takes it, and
# the door and the map only look for one when their state changes, so the pause
# hands it back to what had it, or a controller would be left on nothing
# (review of card #38).
#
# Leaving (card #227) is offered only while the run is being kept, when nothing
# is lost by it. Main does it (game/main.gd); when the run could not be written,
# the plaque says so and the next press leaves anyway.
#
# Since card #103 (docs/hud.md, sections 3 and 5) the options wear the theme of
# the plaques, and under them is the list of every control, with the keys of the
# device in use (game/ui/key_cap.gd): the HUD shows only what serves now, so
# this is where a player looks the rest up.
# Left out on purpose: changing the keys.
class_name PauseScreen
extends CanvasLayer

## The player asked to leave the run, kept, for the start screen; anyway, when the
## plaque already said it could not be.
signal leave_asked(anyway: bool)

## The controls listed, in the order of docs/hud.md, section 5: each intention
## and the translation key of its name.
const CONTROLS: Array[StringName] = [
	&"move", &"look", &"interact", &"leave_post", &"crouch", &"door_open", &"door_climb", &"door_hold",
	&"door_ignore", &"lantern", &"hook_aim", &"hook_pull", &"pause",
]

## The scene's own window, for the row of the whole screen.
@export var window: GameWindow

@onready var _screen: Control = $Screen
@onready var _options: OptionRows = %Options
@onready var _resume: Button = %ResumeButton
@onready var _leave: Button = %LeaveButton
@onready var _controls: GridContainer = %Controls

# What had the focus when the pause opened; null if nothing did.
var _focus_before: Control
# When the plaque said the run could not be kept, in the engine's milliseconds; 0 when
# it has not since this pause opened.
var _told_at := 0


func _ready() -> void:
	hide()
	_options.window = window
	_resume.pressed.connect(close)
	_leave.pressed.connect(_on_leave_pressed)
	_screen.add_child(PlaquePointer.new())
	_list_controls()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		close()
	else:
		if visible:
			PlaqueInput.press_focused(_screen, event)
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	_focus_before = get_viewport().gui_get_focus_owner()
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_leave.visible = RunKeeper.keeps()
	# The last scene plays on after the end, with nothing left to keep.
	_leave.text = "ui.morning.leave" if _ended() else "ui.pause.leave"
	_told_at = 0
	_options.refresh()
	_options.take_focus()


func close() -> void:
	hide()
	_options.write()
	get_tree().paused = false
	var back := _focus_before
	_focus_before = null
	if is_instance_valid(back) and back.is_visible_in_tree():
		back.grab_focus()


## The run could not be written, or erased if it ended: says so on the plaque, and
## the next press leaves.
func tell_not_kept() -> void:
	_leave.text = "ui.morning.leave_anyway" if _ended() else "ui.pause.leave_anyway"
	_told_at = Time.get_ticks_msec()
	# For the hand to point at it: the window's X may have opened this.
	_leave.grab_focus()


func _on_leave_pressed() -> void:
	if RunKeeper.was_read(_told_at):
		leave_asked.emit(_told_at > 0)


func _ended() -> bool:
	return Game.rules != null and Game.rules.run_ended()


# A name and its key per control; the key redraws itself when the device or the
# language changes.
func _list_controls() -> void:
	for action: StringName in CONTROLS:
		var label := Label.new()
		label.name = "%sName" % action
		label.text = "ui.control.%s" % action
		_controls.add_child(label)
		var key := KeyCap.new()
		key.name = "%sKey" % action
		key.action = action
		key.hides_when_unbound = false
		key.size_flags_horizontal = Control.SIZE_SHRINK_END
		_controls.add_child(key)
