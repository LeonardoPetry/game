# Who goes on the next expedition (card #133; docs/brainstorm.md, "O acampamento
# em 3D"): the step between Set out and the road, when somebody sits at the
# refuge's fire. One row for each recruit with where they ride (inside, on the
# step, or staying), and pressing it moves them on to the next place that has
# room. It shows what the core answers and hands it ChooseTraveller; Set out
# itself stays the plank's (game/map/departure.gd).
# It is here and not at the logs of the fire because interact there is the talk,
# and whoever has no model yet is not seen there (game/refuge/fire_circle.gd).
# The rows stay while the choices change, so the focus of a controller does too.
# Before the last departure one of them may ask another thing (card #196): the one who does
# not trust themselves says so under their name, and going away for good is one more place
# of their row (DecideNight). In a run saved before the show (card #179) it comes before
# the last night, with nobody going anywhere: they say it in the title, and their row is
# only whether they stay.
# Left out on purpose: what riding on the step risks, which the player learns on
# the road, and what each one does there, which has no rule yet (card #129).
class_name WhoGoes
extends PanelContainer

const PLACE_KEYS: Dictionary[StringName, String] = {
	VisitorInstance.INSIDE: "ui.who_goes.inside",
	VisitorInstance.ON_STEP: "ui.who_goes.on_step",
	ChooseTraveller.STAYS: "ui.who_goes.stays",
}
const NIGHT_KEYS: Dictionary[StringName, String] = {
	DecideNight.STAYS: "ui.who_goes.stays",
	DecideNight.GOES: "ui.who_goes.leaves",
}
const ROOM_KEYS: Dictionary[StringName, String] = {
	VisitorInstance.INSIDE: "ui.who_goes.room_inside",
	VisitorInstance.ON_STEP: "ui.who_goes.room_on_step",
}
## The order a press goes through.
const PLACES: Array[StringName] = [ChooseTraveller.STAYS, VisitorInstance.INSIDE, VisitorInstance.ON_STEP]

## The rows' room, clear of Set out below. More people than fit scroll, by the
## wheel or with the focus; the last row in sight is cut, so the rest is guessed.
const ROWS_HEIGHT := 138.0
const BAR_TONE := Color("#b68f75")

## Seconds the rows take no press as the box comes up: the first takes the focus, and the
## second press of a quick double one on the rope would move them, or send them off before
## the last night (review of #196).
const GUARD_SECONDS := 0.4

var _buttons: Dictionary[StringName, Button] = {}
var _opened_at := 0
# What the one who asks says, under their row.
var _words := Label.new()

@onready var _title: Label = $List/Title
@onready var _room: Control = $List/Room
@onready var _rows: VBoxContainer = %Rows
@onready var _scroll: ScrollContainer = %Scroll
@onready var _rooms: Dictionary[StringName, Label] = {VisitorInstance.INSIDE: %RoomInside, VisitorInstance.ON_STEP: %RoomOnStep}


func _ready() -> void:
	hide()
	_words.name = "Asks"
	_words.text = RunRules.ASKS_KEY
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	_words.add_theme_color_override(&"font_color", BAR_TONE)
	_rows.add_child(_words)
	_rows.minimum_size_changed.connect(_fit)
	_scroll.get_v_scroll_bar().modulate = BAR_TONE
	Game.state_changed.connect(_refresh)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


## Whether there is anybody to choose for.
static func needed() -> bool:
	return Game.rules != null and not _asked().is_empty()


# Whom the box is about: before the last night only who asks.
static func _asked() -> Array[StringName]:
	if not Game.rules.can_spend_last_night():
		return Game.rules.at_fire()
	var asking: Array[StringName] = []
	if Game.rules.who_asks() != &"":
		asking.append(Game.rules.who_asks())
	return asking


## Comes up with the focus on the first who can be moved.
func open() -> void:
	_opened_at = Time.get_ticks_msec()
	show()
	_refresh()
	for button: Button in _buttons.values():
		if not button.disabled:
			button.grab_focus()
			return


## Where a press takes this one: the next place with room, or &"" with none.
static func next_place(visitor_id: StringName) -> StringName:
	var at := PLACES.find(Game.rules.travel_place(visitor_id))
	for step: int in range(1, PLACES.size()):
		var place := PLACES[(at + step) % PLACES.size()]
		if Game.rules.can_choose_traveller(visitor_id, place):
			return place
	return &""


func _fit() -> void:
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, ROWS_HEIGHT)


func _refresh() -> void:
	if not visible:
		return
	# Set out, another run, or the last of them gone: nothing left to choose.
	if not needed():
		hide()
		return
	var night := Game.rules.can_spend_last_night()
	_title.text = RunRules.ASKS_KEY if night else "ui.who_goes.title"
	_room.visible = not night
	var sitting := _asked()
	for visitor_id: StringName in _buttons.keys():
		if not sitting.has(visitor_id):
			var row := _buttons[visitor_id].get_parent()
			_rows.remove_child(row)
			row.queue_free()
			_buttons.erase(visitor_id)
	for visitor_id: StringName in sitting:
		if not _buttons.has(visitor_id):
			_add_row(visitor_id)
		var button := _buttons[visitor_id]
		if night:
			button.text = NIGHT_KEYS[Game.rules.night_choice()]
			button.disabled = false
			button.focus_mode = Control.FOCUS_ALL
			continue
		var asks := Game.rules.who_asks() == visitor_id
		if asks:
			# Last first, or its own place would count in the row's.
			_rows.move_child(_words, -1)
			_rows.move_child(_words, button.get_parent().get_index() + 1)
		var leaves := asks and Game.rules.night_choice() == DecideNight.GOES
		button.text = NIGHT_KEYS[DecideNight.GOES] if leaves else PLACE_KEYS[Game.rules.travel_place(visitor_id)]
		# Off with both places full: there is nowhere to send them.
		button.disabled = not asks and next_place(visitor_id) == &""
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	_words.visible = not night and Game.rules.who_asks() != &""
	for place: StringName in _rooms:
		_rooms[place].text = tr(ROOM_KEYS[place]).format({
			"taken": Game.rules.travellers(place).size(), "room": Game.rules.room(place),
		})


func _add_row(visitor_id: StringName) -> void:
	var row := HBoxContainer.new()
	row.name = String(visitor_id).replace(".", "_")
	row.mouse_filter = MOUSE_FILTER_IGNORE
	# The pointing hand stands by the whole row (game/ui/plaque_pointer.gd).
	row.set_meta(&"plaque_row", true)
	var who := Label.new()
	who.text = Game.content.visitor(visitor_id).name_key
	who.size_flags_horizontal = SIZE_EXPAND_FILL
	who.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(who)
	var button := Button.new()
	button.name = "Place"
	button.custom_minimum_size.x = 80.0
	button.pressed.connect(_on_pressed.bind(visitor_id))
	row.add_child(button)
	_rows.add_child(row)
	_buttons[visitor_id] = button


# Asked at the press, not kept from the refresh: the core may have moved on.
func _on_pressed(visitor_id: StringName) -> void:
	if Time.get_ticks_msec() - _opened_at < GUARD_SECONDS * 1000.0:
		return
	var place := next_place(visitor_id) if Game.rules != null else &""
	if Game.rules != null and Game.rules.who_asks() == visitor_id:
		var stays := Game.rules.night_choice() == DecideNight.STAYS
		# Going away comes after the last place there is room in, and staying after it.
		if not stays or Game.rules.can_spend_last_night() or place == &"" or place == ChooseTraveller.STAYS:
			Game.submit(DecideNight.new(visitor_id, DecideNight.GOES if stays else DecideNight.STAYS))
			return
	if place != &"":
		Game.submit(ChooseTraveller.new(visitor_id, place))
