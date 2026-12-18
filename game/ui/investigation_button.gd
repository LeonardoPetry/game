# The button of one investigation, made from its InvestigationDef, on the plaque
# of the door (#45) and on the one of a stop (#55). Its shortcut is the action's
# input_action. A button shortcut never takes a mouse button, so the button
# listens for those itself (review of #45, when the right click raised the
# periscope; since card #88 the periscope is a post, and no investigation has a
# mouse button, but an action given one would still answer it).
# Left out on purpose: when the action is offered, which each plaque decides.
class_name InvestigationButton
extends Button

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


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or _input_action == &"" or not event.is_action_pressed(_input_action):
		return
	if disabled or not is_visible_in_tree():
		return
	get_viewport().set_input_as_handled()
	pressed.emit()
