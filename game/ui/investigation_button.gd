# The button of one investigation, made from its InvestigationDef, on the plaque
# of the door (#45) and on the one of a stop (#55). Its shortcut is the action's
# input_action. A button shortcut never takes a mouse button, so the button
# listens for those itself (review of #45, when the right click raised the
# periscope; since card #88 the periscope is a post, and no investigation has a
# mouse button, but an action given one would still answer it).
# Since card #103 (docs/hud.md) it stands in a row with its key beside it
# (row): the key's box names the action for the device in use, and the woodcut
# pointer points at the row, beyond the key (game/ui/plaque_pointer.gd).
# Left out on purpose: when the action is offered, which each plaque decides.
class_name InvestigationButton
extends Button

## The width of a plank, in pixels of the 480×270 grid.
const WIDTH := 100.0

var action_id: StringName
var _input_action: StringName


static func make(action: InvestigationDef) -> InvestigationButton:
	var button := InvestigationButton.new()
	button.name = String(action.id).replace(".", "_")
	button.text = action.name_key
	button.action_id = action.id
	button._input_action = action.input_action
	if action.input_action != &"":
		var event := InputEventAction.new()
		event.action = action.input_action
		button.shortcut = Shortcut.new()
		button.shortcut.events = [event]
		# Godot would show the shortcut in a tooltip, in English and with the
		# action's first event.
		button.shortcut_in_tooltip = false
	return button


## The row of this button on a plaque: the plank and, after it, the key of its
## action, when it has one. Its width is the plaques' own (docs/hud.md, section
## 4).
static func row(button: InvestigationButton) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "%sRow" % button.name
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 4)
	line.set_meta(&"plaque_row", true)
	button.custom_minimum_size.x = WIDTH
	line.add_child(button)
	if button._input_action != &"":
		var key := KeyCap.new()
		key.name = "Key"
		key.action = button._input_action
		line.add_child(key)
	return line


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or _input_action == &"" or not event.is_action_pressed(_input_action):
		return
	if disabled or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	pressed.emit()
