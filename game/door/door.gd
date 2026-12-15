# The raw door of card #34: shows who knocks and turns the three choices into
# commands for the core. It only asks the core what the player perceives (who
# is at the door), never the nature. Text is set as translation keys, which the
# controls translate on their own and again when the language changes.
# Left out on purpose: portrait, investigation, door gap and sound, which come
# with the door cards; the fact list is a debug aid of this raw scene.
extends Control

const NOBODY_KEY := "ui.door.nobody"

@onready var _visitor_name: Label = %VisitorName
@onready var _greeting: Label = %Greeting
@onready var _open: Button = %OpenButton
@onready var _hold: Button = %HoldButton
@onready var _ignore: Button = %IgnoreButton
@onready var _return: Button = %ReturnButton
@onready var _facts: Label = %Facts


func _ready() -> void:
	_open.pressed.connect(_answer.bind(OpenDoor))
	_hold.pressed.connect(_answer.bind(HoldDoor))
	_ignore.pressed.connect(_answer.bind(IgnoreVisitor))
	_return.pressed.connect(func() -> void: Game.submit(ReturnToRefuge.new()))
	Game.state_changed.connect(_refresh)
	_facts.visible = OS.is_debug_build()
	_refresh()


func _answer(command_type: GDScript) -> void:
	var visitor_id := Game.rules.visitor_at_door()
	if visitor_id != &"":
		Game.submit(command_type.new(visitor_id) as Command)


func _refresh() -> void:
	if Game.rules == null:
		return
	var visitor_id := Game.rules.visitor_at_door()
	var def: VisitorDef = Game.content.visitor(visitor_id) if visitor_id != &"" else null
	_visitor_name.text = def.name_key if def != null else NOBODY_KEY
	_greeting.text = def.greeting_key if def != null else ""
	for button: Button in [_open, _hold, _ignore]:
		button.disabled = def == null
	var lines := PackedStringArray()
	for fact: Fact in Game.rules.state.facts.entries():
		lines.append("%d %s %s" % [fact.day, fact.type, fact.args])
	_facts.text = "\n".join(lines)
