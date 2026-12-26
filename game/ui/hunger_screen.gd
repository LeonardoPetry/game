# A first meal at the threshold, then a choice that may wait until departure.
class_name HungerScreen
extends CenterContainer

signal grafted

const LESSON_SECONDS := 5.0
## How long the buttons take no press as the screen comes up: a rope brings it, and the
## second press of a quick double one would choose for the rest of the run (card #170).
const GUARD_SECONDS := 0.4

var _shown: Fact
@onready var _rows := VBoxContainer.new()
@onready var _scroll := ScrollContainer.new()
var _person := ""
# When it came up, in the engine's milliseconds.
var _opened_at := 0
var _lesson := 0.0
var _warning := false
var _offered_to: RunRules


func _ready() -> void:
	name = "Hunger"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://game/ui/plaque_theme.tres")
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"TalkBox"
	add_child(panel)
	panel.add_child(_scroll)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_rows)
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.minimum_size_changed.connect(_fit)
	add_child(PlaquePointer.new())
	Game.state_changed.connect(_refresh, CONNECT_DEFERRED)
	_refresh()


func _fit() -> void:
	_scroll.custom_minimum_size = Vector2(368, minf(204, _rows.get_combined_minimum_size().y))


func _refresh() -> void:
	if _offered_to != null and _offered_to != Game.rules:
		_offered_to = null
		hide()
	var due: Fact = Game.rules.hunger if Game.rules != null else null
	if due == _shown:
		return
	_shown = due
	_person = ""
	_warning = false
	_lesson = 0.0
	if due == null:
		hide()
		return
	if due.args["expedition"] == "1":
		_lesson = LESSON_SECONDS
	_opened_at = Time.get_ticks_msec()
	_draw_meals()


func _process(delta: float) -> void:
	if _lesson > 0.0:
		_lesson = maxf(0.0, _lesson - delta)
		if _lesson == 0.0:
			_give("keepsake", false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and not event.is_action(&"pause"):
		PlaqueInput.press_focused(self, event)
		get_viewport().set_input_as_handled()


func warn() -> void:
	_warning = true
	_opened_at = Time.get_ticks_msec()
	_draw_meals()


func _ask_about(offer: String) -> void:
	_person = offer
	_draw_meals()


func _choose() -> void:
	_person = ""
	_warning = false
	_draw_meals()


func offer_grafts() -> void:
	_offered_to = Game.rules
	_opened_at = Time.get_ticks_msec()
	_clear_rows()
	show()
	_line(tr("graft.offer"))
	for token: StringName in ChooseGraft.OPTIONS:
		_button(tr("graft." + String(token)), _graft.bind(token))
	(_rows.get_child(1) as Button).grab_focus()


func _graft(token: StringName) -> void:
	if _offered_to == Game.rules and Game.submit(ChooseGraft.new(token)):
		_offered_to = null
		hide()
		grafted.emit()


func _clear_rows() -> void:
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()


func _draw_meals() -> void:
	_clear_rows()
	show()
	var rules := Game.rules
	var people := rules.at_fire()
	_line(tr("hunger.door"))
	if not people.is_empty():
		_line(tr("hunger.voice") % tr(Game.content.visitor(people[0]).name_key))
	if _lesson > 0.0:
		_line(tr("hunger.page" if _shown.args["place"] == "camp" else "hunger.threshold"))
		_line(tr("hunger.lesson") % tr(_shown.args["keepsake"]))
		return
	var offers := rules.meals()
	if offers.is_empty():
		_line(tr("hunger.empty"))
		_button(tr("hunger.accept"), _give.bind("", true))
	elif not _person.is_empty():
		_line(tr("hunger.loss") % _name_of(_person))
		_button(tr("hunger.back"), _choose)
		_button(tr("hunger.give") % _name_of(_person), _give.bind(_person, false))
	elif _warning:
		_line(tr("hunger.warning") % _name_of(offers[0]))
		_button(tr("hunger.back"), _choose)
		_button(tr("hunger.confirm"), _give.bind(offers[0], true))
	else:
		for offer: String in offers:
			var action := _ask_about.bind(offer) if offer.begins_with("visitor:") else _give.bind(offer, false)
			_button(tr("hunger.give") % _name_of(offer), action)
		_button(tr("hunger.later"), hide)
	(_rows.find_children("*", "Button", false, false)[0] as Button).grab_focus()


func _name_of(offer: String) -> String:
	if offer == "keepsake":
		var owner := Game.content.visitor(StringName(_shown.args["owner"]))
		var where := "hunger.bench" if _shown.args["place"] == VisitorInstance.INSIDE else "hunger.step"
		return tr(where) % [tr(_shown.args["keepsake"]), tr(owner.name_key) if owner != null else tr("hunger.unknown")]
	if offer.begins_with("visitor:"):
		return tr(Game.content.visitor(StringName(offer.trim_prefix("visitor:"))).name_key)
	var item: Dictionary = Game.rules.state.cargo[offer.get_slice(":", 1).to_int()]
	return tr(Game.content.find(StringName(item["find"])).cargo_name_key)


func _line(copy: String) -> void:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(label)


func _button(copy: String, action: Callable) -> void:
	var button := Button.new()
	button.text = copy
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - _opened_at >= GUARD_SECONDS * 1000.0:
			action.call()
	)
	_rows.add_child(button)


func _give(offer: String, confirmed: bool) -> void:
	if _shown == null or Game.rules == null or Game.rules.hunger != _shown:
		return
	if Game.submit(FeedCarriage.new(_shown.args["expedition"], offer, confirmed)):
		hide()
