# The raw door of card #34: shows who knocks and turns the three choices into
# commands for the core. It only asks the core what the player perceives (who
# is at the door), never the nature. Text is set as translation keys, which the
# controls translate on their own and again when the language changes.
# The gap and lantern buttons stand in for the door's signs of #45, so the cabin
# of #42 can be played: they send the investigation, and the cabin shows it.
# Left out on purpose: portrait, the other investigations, the price before
# acting and sound, which come with the door cards; the fact list is a debug aid of this raw scene, shown
# only when running from the editor so a playtest build never reveals facts.
extends Control

const NOBODY_KEY := "ui.door.nobody"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"

# The visitor the screen shows: a choice answers this one, even if the door
# changed between the last refresh and the click.
var _shown_visitor := &""

@onready var _visitor_name: Label = %VisitorName
@onready var _greeting: Label = %Greeting
@onready var _open: Button = %OpenButton
@onready var _hold: Button = %HoldButton
@onready var _ignore: Button = %IgnoreButton
@onready var _gap: Button = %GapButton
@onready var _lantern: Button = %LanternButton
@onready var _return: Button = %ReturnButton
@onready var _facts: Label = %Facts


func _ready() -> void:
	_open.pressed.connect(_answer.bind(OpenDoor))
	_hold.pressed.connect(_answer.bind(HoldDoor))
	_ignore.pressed.connect(_answer.bind(IgnoreVisitor))
	_gap.pressed.connect(_investigate.bind(DOOR_GAP))
	_lantern.pressed.connect(_investigate.bind(LANTERN))
	_return.pressed.connect(_return_to_refuge)
	Game.state_changed.connect(_refresh)
	_facts.visible = OS.has_feature("editor")
	_refresh()


func _answer(command_type: GDScript) -> void:
	if Game.rules != null and _shown_visitor != &"":
		Game.submit(command_type.new(_shown_visitor) as Command)


# An action already showing (the gap open, the lantern raised) is not offered
# again: a second press would pay patience for nothing the player can see.
func _investigate(action_id: StringName) -> void:
	if Game.rules != null and _shown_visitor != &"" and not _showing(action_id):
		Game.submit(Investigate.new(_shown_visitor, action_id))


func _showing(action_id: StringName) -> bool:
	return Game.rules.investigated_this_encounter(_shown_visitor, action_id)


func _return_to_refuge() -> void:
	if Game.rules != null:
		Game.submit(ReturnToRefuge.new())


func _refresh() -> void:
	var has_run := Game.rules != null
	_shown_visitor = Game.rules.visitor_at_door() if has_run else &""
	var def: VisitorDef = Game.content.visitor(_shown_visitor) if _shown_visitor != &"" else null
	_visitor_name.text = def.name_key if def != null else NOBODY_KEY
	_greeting.text = def.greeting_key if def != null else ""
	for button: Button in [_open, _hold, _ignore]:
		button.disabled = def == null
	_gap.disabled = def == null or _showing(DOOR_GAP)
	_lantern.disabled = def == null or _showing(LANTERN)
	_return.disabled = not has_run
	_keep_focus()
	_facts.text = _fact_lines() if has_run and _facts.visible else ""


# A controller moves between buttons through focus, so one enabled button
# always holds it; a disabled one would leave the controller stuck.
func _keep_focus() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused is Button and not (focused as Button).disabled:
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
