# The morning after the last night (card #50; docs/brainstorm.md, "A última
# noite"): the screen the run ends on. All goes dark, and then one row for each
# one the carriage took in says what became of them, with the scene an impostor
# left behind under theirs. It shows what the core answers (RunRules.morning) and
# keeps nothing; the main scene starts the next run when asked.
# When the Apresentador took the player (card #160) it is the same page with one
# line and nobody's fate: a defeat tells no nature.
# After the curtain (card #180) it waits for what is seen of it falling (curtain_call.gd):
# with the show ended it tells the same fates, and with the player replaced only a line.
# It stops the tree as the pause does, since nothing of the run is left to play,
# and takes every key while it is up, so neither the pause nor the map opens over
# it.
# Left out on purpose: the endings and the journal, which the prototype leaves out
# (docs/prototipo.md): this page is not kept. And the natures of whoever was
# never let in: the player is not told whether they were right.
class_name MorningScreen
extends CanvasLayer

## The player asked for another run.
signal again
## The player asked for the start screen, to leave the game from there (card #227);
## anyway, when the page already said the file of this run could not be erased.
signal leave_asked(anyway: bool)

const FATE_KEYS: Dictionary[StringName, String] = {
	&"": "ui.morning.stayed",
	FactTypes.IMPOSTOR_REVEALED: "ui.morning.impostor",
	FactTypes.VISITOR_TAKEN: "ui.morning.taken",
	FactTypes.VISITOR_FELL: "ui.morning.fell",
	FactTypes.VISITOR_FLED: "ui.morning.fled",
	FactTypes.RINGMASTER_TOOK: "ui.morning.given",
	FactTypes.CARRIAGE_ATE: "hunger.absent",
	FactTypes.NIGHT_DECIDED: "ui.morning.sent_off",
	FactTypes.TRAVELLER_CHOSEN: "ui.morning.waited",
}
const TITLES: Dictionary[StringName, String] = {
	FactTypes.PLAYER_TAKEN: "ui.defeat.taken",
	FactTypes.CURTAIN: "ui.ending.curtain",
	FactTypes.REPLACED: "ui.ending.replaced",
}
## The ends that tell nobody's fate, only one line.
const LINES: Dictionary[StringName, String] = {
	FactTypes.PLAYER_TAKEN: "ui.defeat.taken_line",
	FactTypes.REPLACED: "ui.ending.replaced_line",
}
## How long the dark lasts alone, and what is written takes to come up after it.
const DARK_SECONDS := 1.5
const WORDS_SECONDS := 0.8
## The rows' room between the title and the plank. More people than fit in it
## scroll, by the wheel or by up and down (review of #192).
const ROWS_HEIGHT := 184.0
const SCROLL_RATE := 120.0
## The tones of the talk box (game/map/map.tscn, WhoGoes): names in the lighter.
const NAME_TONE := Color("#dab491")
const TEXT_TONE := Color("#b68f75")

var _tween: Tween
var _scrolled := 0.0
# When the page said the run is still in its file, in the engine's milliseconds; 0
# when it has not.
var _told_at := 0

## What is seen of the curtain falling before the page (card #180).
@export var curtain_call: CurtainCall

@onready var _page: Control = %Page
@onready var _title: Label = %Title
@onready var _rows: VBoxContainer = %Rows
@onready var _scroll: ScrollContainer = %Scroll
@onready var _again: Button = %AgainButton
@onready var _key: KeyCap = %Key
@onready var _leave: Button = %LeaveButton


func _ready() -> void:
	hide()
	_again.pressed.connect(func() -> void: again.emit())
	_leave.pressed.connect(_on_leave_pressed)
	# Opened straight, the game has no start screen to go back to.
	_leave.visible = RunKeeper.keeps()
	_page.add_child(PlaquePointer.new())
	# As tall as its rows, whose texts wrap only once they have their width.
	_rows.minimum_size_changed.connect(_fit)
	_scroll.get_v_scroll_bar().modulate = TEXT_TONE
	Game.state_changed.connect(_refresh)
	if curtain_call != null:
		curtain_call.playing_changed.connect(_refresh)
	# A run loaded after its end opens on this page.
	_refresh()


## The file of the run that ended could not be erased: says so on the plank, and the
## next press leaves.
func tell_not_erased() -> void:
	_told_at = Time.get_ticks_msec()
	_leave.text = "ui.morning.leave_anyway"


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Before the press: the main scene reloads on it, and this leaves the tree.
	get_viewport().set_input_as_handled()
	# ui_accept has no controller button, so interact presses it.
	# Never the mouse, whose left button is interact too: it clicks the plank.
	PlaqueInput.press_focused(_page, event)


func _on_leave_pressed() -> void:
	if RunKeeper.was_read(_told_at):
		leave_asked.emit(_told_at > 0)


func _process(delta: float) -> void:
	if visible:
		_scrolled += Input.get_axis(&"ui_up", &"ui_down") * SCROLL_RATE * delta
		# Whole pixels at a time, and the rest waits: a scroll only takes integers.
		_scroll.scroll_vertical += int(_scrolled)
		_scrolled -= int(_scrolled)


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, ROWS_HEIGHT)


func _refresh() -> void:
	var ended := Game.rules != null and Game.rules.run_ended() and not (curtain_call != null and curtain_call.playing())
	if ended == visible:
		return
	visible = ended
	get_tree().paused = ended
	if _tween != null:
		_tween.kill()
	if not ended:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_write()
	# Off until it can be read, so the press that spent the night does not leave it.
	_again.disabled = true
	_leave.disabled = true
	_leave.text = "ui.morning.leave"
	_told_at = 0
	_key.wanted = false
	_page.modulate.a = 0.0
	_tween = create_tween()
	# Dark at once: whoever sat at the fire is already gone from it, and a dark
	# still closing would show who before the page tells.
	_tween.tween_interval(DARK_SECONDS)
	_tween.tween_property(_page, ^"modulate:a", 1.0, WORDS_SECONDS)
	_tween.tween_callback(_let_leave)


func _let_leave() -> void:
	_again.disabled = false
	_leave.disabled = false
	_key.wanted = true
	_again.grab_focus()


func _write() -> void:
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	if Game.rules.ending() == FactTypes.STARVED:
		_title.text = "hunger.end"
		_rows.add_child(_label("hunger.end_line", TEXT_TONE))
		return
	var end := Game.rules.ending()
	_title.text = TITLES.get(end, "ui.morning.title")
	if LINES.has(end):
		var line := _label(LINES[end], TEXT_TONE)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rows.add_child(line)
		return
	var fates := Game.rules.morning()
	if fates.is_empty():
		_rows.add_child(_label("ui.ending.curtain_alone" if end == FactTypes.CURTAIN else "ui.morning.nobody", TEXT_TONE))
	for entry: Array in fates:
		var def := Game.content.visitor(entry[0])
		if def == null:
			continue
		# The scene stands closer to its own name than to the next one's.
		var person := VBoxContainer.new()
		person.name = String(def.id).replace(".", "_")
		person.add_theme_constant_override(&"separation", 0)
		var row := HBoxContainer.new()
		var who := _label(def.name_key, NAME_TONE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(_label(FATE_KEYS[entry[1]], TEXT_TONE))
		person.add_child(row)
		_rows.add_child(person)
		# What they left by the fire: after the curtain nobody was at the refuge to see it.
		if entry[1] == FactTypes.IMPOSTOR_REVEALED and end == FactTypes.LAST_NIGHT and def.morning_key != "":
			var scene := _label(def.morning_key, TEXT_TONE)
			scene.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			person.add_child(scene)


func _label(key: String, tone: Color) -> Label:
	var label := Label.new()
	label.text = key
	label.add_theme_color_override(&"font_color", tone)
	return label
