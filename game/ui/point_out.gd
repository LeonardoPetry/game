# Whom the Apresentador takes (card #160; docs/run.md, section 4): from the moment
# he reaches the carriage until whoever goes is gone, this screen has the player.
# It gets them up from their post, puts the map away and shows who rides, each with
# where; a press points at one, and nobody pointed at means the player. The list,
# the rule and the time are the core's (RunRules.within_his_reach, PointOut); the
# hand at the door shows how much of the time is gone (TakenScene.ask).
# Then the first one of the run is taken before the player's eyes (TakenScene), and
# the others in a moment of dark. It starts on the fact and not on the state, so a
# run loaded afterwards does not show it again; and the choice opens from the state,
# so a run loaded in the middle of it opens here.
# A press only counts after a moment with none (QUIET_SECONDS): he may come while the
# player hammers a key to hold the door, and that key would give somebody away.
# Left out on purpose: any number or bar of the time left (docs/hud.md, rule 8); a
# word on what anybody is; and the page of the player's own end, which is the
# morning's (game/refuge/morning.gd).
class_name PointOutScreen
extends Control

## It takes the player, or gives them back.
signal holding_changed

const QUIET_SECONDS := 0.5
## The list before a press counts.
const DIMMED := 0.45
## What a press may be made with, the plank's own keys among them.
const PRESSES: Array[StringName] = [&"interact", &"ui_accept", &"ui_select"]

@export var posts: CabinPosts
@export var scene: TakenScene
@export var clock: GameClock
@export var map: Control
@export var caption: JourneyCaption

var _quiet := 0.0
var _shown: Array[StringName] = []
# Who the scene under way is about.
var _going := &""

@onready var _list: Control = %List
@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	hide()
	add_child(PlaquePointer.new())
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_on_state_changed)
	scene.ended.connect(_on_scene_ended)


# The presses are followed before any button sees them.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	for action: StringName in PRESSES:
		if event.is_action(action):
			if _quiet > 0.0:
				_quiet = QUIET_SECONDS
			return


# Only the pause goes on to its screen: nothing under this one may answer a key.
func _unhandled_input(event: InputEvent) -> void:
	if not holding() or event.is_action(&"pause"):
		return
	if visible:
		PlaqueInput.press_focused(self, event)
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _waits():
		return
	if not visible:
		_open()
	_quiet = maxf(_quiet - delta, 0.0)
	_list.modulate.a = 1.0 if _quiet <= 0.0 else DIMMED
	scene.ask(1.0 - Game.rules.ringmaster_patience())


## Whether the player is his: choosing, or watching who goes.
func holding() -> bool:
	return visible or _going != &""


func _waits() -> bool:
	return Game.rules != null and Game.rules.ringmaster_waits()


# Not from the state's change, which comes in the middle of the time's command:
# getting up from a post is another one.
func _open() -> void:
	posts.leave(true)
	map.hide()
	caption.wait_for_him()
	_quiet = QUIET_SECONDS
	show()
	_write()
	holding_changed.emit()


func _on_state_changed() -> void:
	if not visible:
		return
	if _waits():
		# Another run, waiting too.
		if Game.rules.within_his_reach() != _shown:
			_write()
		return
	hide()
	scene.stop_asking()
	holding_changed.emit()


func _write() -> void:
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_shown = Game.rules.within_his_reach()
	for visitor_id: StringName in _shown:
		_rows.add_child(_row(visitor_id))
	if not _shown.is_empty():
		(_rows.get_child(0).get_child(0) as Button).grab_focus()


func _row(visitor_id: StringName) -> Control:
	var row := HBoxContainer.new()
	row.name = String(visitor_id).replace(".", "_")
	row.mouse_filter = MOUSE_FILTER_IGNORE
	# The pointing hand stands by the whole row (game/ui/plaque_pointer.gd).
	row.set_meta(&"plaque_row", true)
	var who := Button.new()
	who.name = "Who"
	who.text = Game.content.visitor(visitor_id).name_key
	who.size_flags_horizontal = SIZE_EXPAND_FILL
	# On the press: one made in the quiet moment and let go after it points at nobody.
	who.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	who.pressed.connect(_on_pressed.bind(visitor_id))
	row.add_child(who)
	var where := Label.new()
	where.text = WhoGoes.PLACE_KEYS[Game.rules.state.visitors[visitor_id].place]
	where.custom_minimum_size.x = 76.0
	where.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(where)
	return row


func _on_pressed(visitor_id: StringName) -> void:
	if _quiet <= 0.0:
		Game.submit(PointOut.new(visitor_id))


# On the fact: the bench must hold on to them before it hears of the change.
func _on_fact(fact: Fact) -> void:
	if fact.type != FactTypes.RINGMASTER_TOOK:
		return
	var visitor_id := StringName(fact.args["visitor"])
	var first := Game.rules.state.facts.count(FactTypes.RINGMASTER_TOOK) == 1
	var inside := StringName(fact.args["place"]) == VisitorInstance.INSIDE
	_going = visitor_id
	if first and (scene.play(visitor_id) if inside else scene.play_at_the_door(visitor_id)):
		clock.held = true
		posts.watching_scene = true
		return
	scene.dim()
	_let_go()


func _on_scene_ended() -> void:
	clock.held = false
	posts.watching_scene = false
	_let_go()
	holding_changed.emit()


func _let_go() -> void:
	caption.tell_taken(_going)
	_going = &""
