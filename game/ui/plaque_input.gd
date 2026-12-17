# The interact action on a plaque, the door's (#45) and a stop's (#55): it takes
# the focused button. The project's ui_accept has no controller button, so
# without this the buttons with no shortcut of their own are out of a
# controller's reach.
# Left out on purpose: the mouse, whose left click is also interact: it lands on
# what it points at, not on what has the focus. The map (#54) has its own.
class_name PlaqueInput
extends RefCounted


## Presses the focused button of this plaque when the event is interact. Answers
## whether it did, for the plaque to mark the event as handled.
static func press_focused(plaque: Control, event: InputEvent) -> bool:
	if event is InputEventMouseButton or not event.is_action_pressed(&"interact"):
		return false
	var button := plaque.get_viewport().gui_get_focus_owner() as Button
	if button == null or not plaque.is_ancestor_of(button) or button.disabled or not button.is_visible_in_tree():
		return false
	button.pressed.emit()
	return true
