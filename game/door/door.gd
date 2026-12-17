# The door (cards #34 and #45): shows who knocks and turns the choices into
# commands for the core. It only asks the core what the player perceives: who
# is at the door and how they bear the investigation, never the nature nor the
# price. The price of an action is never shown (decided by Matheus on 15/12):
# the player deduces it from the visitor's reaction, a line under the greeting.
# The investigations come from content, one button each, so a new one needs no
# change here; each shortcut is the action's input_action.
# Text is set as translation keys, which the controls translate on their own
# and again when the language changes.
# The full-screen root lets the mouse through to the world, but the plaque
# catches it: it sits in the camera's edge bands, and a cursor resting on it
# must not turn the view away from the door (SeatedCamera.cursor_turns).
# The visitor's portrait, with the tells seen on it, is drawn in the world by
# game/door/portrait.tscn (card #44), not on this plaque.
# Left out on purpose: voice and sound, which carry the reaction in card #46;
# the woodcut finish of the plaques. The fact list is
# a debug aid, shown only when running from the editor so a playtest build
# never reveals facts.
extends Control

const Portrait := preload("res://game/door/portrait.gd")
const NOBODY_KEY := "ui.door.nobody"
const MOOD_KEYS := {
	RunRules.MOOD_UNEASY: "ui.door.mood.uneasy",
	RunRules.MOOD_IMPATIENT: "ui.door.mood.impatient",
	RunRules.MOOD_AT_LIMIT: "ui.door.mood.at_limit",
}

# The visitor the screen shows: a choice answers this one, even if the door
# changed between the last refresh and the click.
var _shown_visitor := &""
var _investigation_buttons: Array[Button] = []
# Seconds left of the flash of a visitor the lightning sent away (card #74): the
# portrait still shows them, so the plaque keeps them and offers no choice, or
# a quick key would answer whoever comes next before the player saw them.
var _flash_left := 0.0

@onready var _visitor_name: Label = %VisitorName
@onready var _greeting: Label = %Greeting
@onready var _mood: Label = %Mood
@onready var _sore_point: Label = %SorePoint
@onready var _open: Button = %OpenButton
@onready var _hold: Button = %HoldButton
@onready var _ignore: Button = %IgnoreButton
@onready var _return: Button = %ReturnButton
@onready var _investigations: Container = %Investigations
@onready var _facts: Label = %Facts


func _ready() -> void:
	set_process(false)
	_open.pressed.connect(_answer.bind(OpenDoor))
	_hold.pressed.connect(_answer.bind(HoldDoor))
	_ignore.pressed.connect(_answer.bind(IgnoreVisitor))
	_return.pressed.connect(_return_to_refuge)
	_make_investigation_buttons()
	Game.state_changed.connect(_refresh)
	# Shown again when the map (#54) closes: the focus left with the map.
	visibility_changed.connect(_keep_focus)
	_facts.visible = OS.has_feature("editor")
	_refresh()


# Made once, from the catalog the game started with.
func _make_investigation_buttons() -> void:
	if Game.content == null:
		return
	for action: InvestigationDef in Game.content.investigations():
		var button := Button.new()
		button.name = String(action.id).replace(".", "_")
		button.text = action.name_key
		button.set_meta(&"action", action.id)
		if action.input_action != &"":
			var event := InputEventAction.new()
			event.action = action.input_action
			button.shortcut = Shortcut.new()
			button.shortcut.events = [event]
			# Godot would show the shortcut in a tooltip, in English and with
			# the action's first event, a right click for the periscope, which
			# a button shortcut never takes.
			button.shortcut_in_tooltip = false
		button.pressed.connect(_investigate.bind(action.id))
		_investigations.add_child(button)
		_investigation_buttons.append(button)


func _answer(command_type: GDScript) -> void:
	if Game.rules != null and _shown_visitor != &"":
		Game.submit(command_type.new(_shown_visitor) as Command)


# An action already taken this encounter is not offered again: a second press
# would pay patience for nothing new the player can see.
func _investigate(action_id: StringName) -> void:
	if Game.rules != null and _shown_visitor != &"" and not _showing(action_id):
		Game.submit(Investigate.new(_shown_visitor, action_id))


func _showing(action_id: StringName) -> bool:
	return Game.rules.investigated_this_encounter(_shown_visitor, action_id)


func _return_to_refuge() -> void:
	if Game.rules != null:
		Game.submit(ReturnToRefuge.new())


func _process(delta: float) -> void:
	_flash_left -= delta
	if _flash_left <= 0.0:
		set_process(false)
		_shown_visitor = &""
		_refresh()


func _refresh() -> void:
	if _flash_left > 0.0:
		return
	var has_run := Game.rules != null
	var at_door := Game.rules.visitor_at_door() if has_run else &""
	if at_door != _shown_visitor and Portrait.goes_in_a_flash(Game.rules, _shown_visitor):
		_wait_for_the_flash()
		return
	_shown_visitor = at_door
	var def: VisitorDef = Game.content.visitor(_shown_visitor) if _shown_visitor != &"" else null
	_visitor_name.text = def.name_key if def != null else NOBODY_KEY
	_greeting.text = def.greeting_key if def != null else ""
	var mood := Game.rules.visitor_mood(_shown_visitor) if def != null else &""
	_mood.text = MOOD_KEYS.get(mood, "")
	_mood.visible = _mood.text != ""
	_sore_point.visible = def != null and Game.rules.last_action_hit_sore_point(_shown_visitor)
	for button: Button in [_open, _hold, _ignore]:
		button.disabled = def == null
	for button: Button in _investigation_buttons:
		button.disabled = def == null or _showing(button.get_meta(&"action"))
	# Away from the map's entry the way back is road by road, on the map (#54).
	_return.disabled = not has_run or not Game.rules.can_return_to_refuge()
	_keep_focus()
	_facts.text = _fact_lines() if has_run and _facts.visible else ""


func _wait_for_the_flash() -> void:
	_flash_left = Portrait.FLASH_STEPS[-1].x
	set_process(true)
	for button: Button in [_open, _hold, _ignore, _return]:
		button.disabled = true
	for button: Button in _investigation_buttons:
		button.disabled = true


# A controller moves between buttons through focus, so one enabled button
# always holds it; a disabled one would leave the controller stuck.
func _keep_focus() -> void:
	if not is_visible_in_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is Button and is_ancestor_of(focused) and not (focused as Button).disabled:
		return
	for button: Button in [_open, _return]:
		if not button.disabled:
			button.grab_focus.call_deferred()
			return


func _fact_lines() -> String:
	var lines := PackedStringArray()
	for fact: Fact in Game.rules.state.facts.entries():
		lines.append("%d %s %s" % [fact.day, fact.type, fact.args])
	return "\n".join(lines)
