# The pause (docs/brainstorm.md, "Andar pela cabine e os postos": Esc opens the
# pause, and only the pause stops the clock). Esc or Start stops the tree, which
# stops the clock and everything under Main, frees the cursor and shows the
# volume of the whole mix (asked by Matheus in card #38, after hearing the
# ambience in the game).
#
# It sits before the interface in Main, and the unhandled input goes from the
# last node to the first, so an Esc reaches it last: an open map, the door and
# the hook's aim each take Esc first to close or to step back, and only an Esc
# nobody used pauses. Its own layer draws it above the interface.
# The slider is the Master bus (docs/arquitetura.md, section 12), from silence to
# twice the mix: Matheus wanted to turn it up as well as down. The ambience goes
# on under the pause (its process_mode), so the slider is heard while it moves.
# The cursor needs nothing on the way back: the cabin's posts catch it again on
# their next frame where the mouse looks. The focus does: the slider takes it, and
# the door and the map only look for one when their state changes, so the pause
# hands it back to what had it, or a controller would be left on nothing
# (review of card #38).
#
# Under it, a slider for the Music bus alone (card #186): the piano goes on under
# the pause too. Under both, whether the sight trembles with the player's fear
# (card #187): it can make some people sick.
#
# Since card #103 (docs/hud.md, sections 3 and 5) the slider wears the theme of
# the plaques, and under it is the list of every control, with the keys of the
# device in use (game/ui/key_cap.gd): the HUD shows only what serves now, so
# this is where a player looks the rest up.
# Left out on purpose: keeping the volume between sessions (section 8 has the
# run save and the profile, no settings file yet), a slider for the other
# buses, the other options and leaving the game.
class_name PauseScreen
extends CanvasLayer

const MASTER := &"Master"
const MUSIC := &"Music"
## The controls listed, in the order of docs/hud.md, section 5: each intention
## and the translation key of its name.
const CONTROLS: Array[StringName] = [
	&"move", &"look", &"interact", &"leave_post", &"crouch", &"door_open", &"door_climb", &"door_hold",
	&"door_ignore", &"lantern", &"hook_aim", &"hook_pull", &"map_toggle", &"pause",
]

@onready var _slider: HSlider = %VolumeSlider
@onready var _value: Label = %VolumeValue
@onready var _music_slider: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _tremble: Button = %TrembleButton
@onready var _resume: Button = %ResumeButton
@onready var _controls: GridContainer = %Controls

# What had the focus when the pause opened; null if nothing did.
var _focus_before: Control


func _ready() -> void:
	hide()
	_follow(_slider, MASTER)
	_follow(_music_slider, MUSIC)
	_tremble.pressed.connect(_on_tremble_pressed)
	_resume.pressed.connect(close)
	_show_value()
	_show_tremble()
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
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_value()


func open() -> void:
	_focus_before = get_viewport().gui_get_focus_owner()
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_slider.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false
	var back := _focus_before
	_focus_before = null
	if is_instance_valid(back) and back.is_visible_in_tree():
		back.grab_focus()


# The slider starts where the bus is, and moves it.
func _follow(slider: HSlider, bus: StringName) -> void:
	slider.value = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
	slider.value_changed.connect(_on_volume_changed.bind(bus))


func _on_volume_changed(value: float, bus: StringName) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), value)
	_show_value()


func _on_tremble_pressed() -> void:
	Nerves.trembles = not Nerves.trembles
	_show_tremble()


func _show_tremble() -> void:
	_tremble.text = "ui.pause.on" if Nerves.trembles else "ui.pause.off"


func _show_value() -> void:
	_value.text = _percent(_slider)
	_music_value.text = _percent(_music_slider)


func _percent(slider: HSlider) -> String:
	return tr("ui.pause.volume_value").format({"percent": roundi(slider.value * 100.0)})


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
