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
# their next frame if the player walks. The focus does: the slider takes it, and
# the door and the map only look for one when their state changes, so the pause
# hands it back to what had it, or a controller would be left on nothing
# (review of card #38).
#
# Left out on purpose: keeping the volume between sessions (section 8 has the
# run save and the profile, no settings file yet), a slider per bus, the other
# options and leaving the game.
class_name PauseScreen
extends CanvasLayer

const MASTER := &"Master"

@onready var _slider: HSlider = %VolumeSlider
@onready var _value: Label = %VolumeValue
@onready var _resume: Button = %ResumeButton

# What had the focus when the pause opened; null if nothing did.
var _focus_before: Control


func _ready() -> void:
	hide()
	_slider.value = AudioServer.get_bus_volume_linear(_master())
	_slider.value_changed.connect(_on_volume_changed)
	_resume.pressed.connect(close)
	_show_value()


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


func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_linear(_master(), value)
	_show_value()


func _show_value() -> void:
	_value.text = tr("ui.pause.volume_value").format({"percent": roundi(_slider.value * 100.0)})


func _master() -> int:
	return AudioServer.get_bus_index(MASTER)
