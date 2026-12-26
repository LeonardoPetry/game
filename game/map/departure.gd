# Setting out from the refuge (card #170; docs/hud.md, section 10): the rope by a window
# asks for it (game/carriage/posts.gd), and this says what still has to be answered before
# the carriage leaves, over the cabin. With nothing to answer it leaves at once and nothing
# shows.
# What comes first, one at a time: the carriage's hunger, the graft offered, and who goes
# (card #133, game/map/who_goes.gd), which the plank answers.
# After the last expedition the same rope spends the last night (card #50), which ends the
# run for good, so the plank always asks it.
# Until #170 this was the map's, which now only shows (game/map/map.gd).
# Left out on purpose: a choice among regions, since the prototype has one
# (docs/prototipo.md): the carriage goes to the first in id order.
class_name Departure
extends Control

signal hunger_warning
signal graft_offered

## How long the plank takes no press as it comes up, so the second press of a quick double
## one on the rope does not answer for the player.
const GUARD_SECONDS := 0.4

# When this came up, or its question did, in the engine's milliseconds.
var _asked_at := 0

@onready var _set_out: Button = %SetOutButton
@onready var _who_goes: WhoGoes = %WhoGoes
@onready var _plank_key: KeyCap = $Actions/Planks/Key


func _ready() -> void:
	hide()
	_set_out.pressed.connect(_on_set_out)
	add_child(PlaquePointer.new())
	_set_out.focus_entered.connect(_on_focus_changed)
	_set_out.focus_exited.connect(_on_focus_changed)
	_on_focus_changed()
	Game.state_changed.connect(_on_state_changed)
	visibility_changed.connect(_on_visibility_changed)


## The rope was pulled at the refuge.
func ask() -> void:
	var rules := Game.rules
	if rules == null or visible or rules.current_region() != &"" or rules.run_ended():
		return
	if rules.hunger != null:
		hunger_warning.emit()
		return
	var night := rules.can_spend_last_night()
	if not night and rules.can_graft():
		graft_offered.emit()
		return
	if not night and not WhoGoes.needed():
		Game.submit(EnterRegion.new(_region()))
		return
	_set_out.text = "ui.map.end_journey" if night else "ui.map.set_out"
	show()
	_ask_who()


# The box and the planks take every click over them, so the button that leaves is heard
# before they do.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.is_action_pressed(&"leave_post"):
		hide()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"leave_post"):
		hide()
	elif not PlaqueInput.press_focused(self, event):
		return
	get_viewport().set_input_as_handled()


func _ask_who() -> void:
	_asked_at = Time.get_ticks_msec()
	if WhoGoes.needed():
		_who_goes.open()
	else:
		_set_out.grab_focus()


func _on_set_out() -> void:
	if not visible or Time.get_ticks_msec() - _asked_at < GUARD_SECONDS * 1000.0:
		return
	var night := Game.rules.can_spend_last_night()
	if Game.submit(SpendLastNight.new() if night else EnterRegion.new(_region())):
		hide()


# Another run, or the carriage gone: nothing is left to ask. The list closes by itself when
# the last of them is gone, and the plank takes the focus it leaves.
func _on_state_changed() -> void:
	if not visible:
		return
	if Game.rules == null or Game.rules.current_region() != &"" or Game.rules.run_ended():
		hide()
	elif not WhoGoes.needed():
		_set_out.grab_focus()


func _on_visibility_changed() -> void:
	if not visible:
		_who_goes.hide()


func _on_focus_changed() -> void:
	_plank_key.wanted = _set_out.has_focus()


func _region() -> StringName:
	return Game.content.regions()[0].id
