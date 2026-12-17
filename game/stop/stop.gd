# The plaque of a stop (card #55): the name of the place and the searches the
# player can make there, with the periscope's eyepiece around the view while it
# is up. It turns each choice into SearchStop for the core, and raises and
# lowers the periscope on the view (game/stop/stop_view.gd), which shows what
# came of it.
#
# It stands in the corner, not across the bottom as the door's plaque does: the
# cursor near the window's edge turns the camera, and the player must be able to
# look down at the ground of the painting. It shows only while the carriage
# stands at a stop with nobody at the door; a knock lowers the periscope and
# gives the screen back to the door.
# Left out on purpose: the price of each search (the oil, #57) and the hook
# (#56); the woodcut finish of the plaques.
extends Control

const DoorScreen := preload("res://game/door/door.gd")
const LOWER_KEY := "ui.stop.lower_periscope"
const EYEPIECE := Color(0.02, 0.018, 0.016)

@export var view: StopView
## The door's plaque, which keeps the screen while it still shows a visitor.
@export var door: Control

var _buttons: Array[InvestigationButton] = []
var _can_search := false

@onready var _plaque: Control = %Plaque
@onready var _place: Label = %Place
@onready var _searches: Container = %Searches
@onready var _eyepiece: Control = %Eyepiece


func _ready() -> void:
	if Game.content != null:
		for action: InvestigationDef in Game.content.investigations():
			if action.searches_stop:
				var button := InvestigationButton.make(action)
				button.pressed.connect(_search.bind(action.id))
				_searches.add_child(button)
				_buttons.append(button)
	_eyepiece.draw.connect(_draw_eyepiece)
	_eyepiece.resized.connect(_eyepiece.queue_redraw)
	view.periscope_moved.connect(_refresh)
	Game.state_changed.connect(_refresh)
	# Under the map (#54) nobody looks through the periscope.
	visibility_changed.connect(_on_covered)
	_refresh()


# The end of the ride and of the lightning come from the screen, not from the
# core, so they are watched here.
func _process(_delta: float) -> void:
	_update()


func _unhandled_input(event: InputEvent) -> void:
	if not _plaque.is_visible_in_tree():
		return
	if view.periscope_up and event.is_action_pressed(&"ui_cancel"):
		view.lower_periscope()
	elif event.is_action_pressed(&"interact") and not event is InputEventMouseButton:
		# As on the map: ui_accept has no controller button, so interact takes
		# the focused search. Never by mouse, whose click is not on it.
		var focused := get_viewport().gui_get_focus_owner()
		if not (focused is InvestigationButton and is_ancestor_of(focused) and not (focused as Button).disabled):
			return
		(focused as Button).pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _search(action_id: StringName) -> void:
	if not _plaque.visible:
		return
	if action_id == StopView.PERISCOPE and view.periscope_up:
		view.lower_periscope()
		return
	# Looking again through the periscope is the same search, the one of this
	# visit; waiting for another lightning is another.
	if action_id == StopView.LIGHTNING or not Game.rules.searched_this_visit(action_id):
		if not Game.submit(SearchStop.new(action_id)):
			return
	if action_id == StopView.PERISCOPE:
		view.raise_periscope()


func _refresh() -> void:
	var rules := Game.rules
	_can_search = rules != null and rules.can_search_stop()
	if _can_search:
		var node := Game.content.map_node(rules.carriage_node())
		_place.text = node.name_key if node != null else ""
	_update()


func _update() -> void:
	var door_taken := door != null and (door as DoorScreen).shows_visitor()
	var shown := _can_search and view.halted() and not door_taken
	for button: InvestigationButton in _buttons:
		match button.action_id:
			StopView.PERISCOPE:
				button.text = LOWER_KEY if view.periscope_up else Game.content.investigation(button.action_id).name_key
			StopView.LIGHTNING:
				button.disabled = view.flash > 0.0
			_:
				button.disabled = shown and Game.rules.searched_this_visit(button.action_id)
	_eyepiece.visible = view.periscope_up
	if _plaque.visible != shown:
		_plaque.visible = shown
	if shown:
		_keep_focus()


# A controller moves between buttons through focus, as on the door's plaque. The
# lightning keeps it while its flash turns the button off for a moment: moved to
# the next one, a second press would raise the lantern instead.
func _keep_focus() -> void:
	if not is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is InvestigationButton and is_ancestor_of(focused):
		var button := focused as InvestigationButton
		if not button.disabled or button.action_id == StopView.LIGHTNING:
			return
	for button: InvestigationButton in _buttons:
		if not button.disabled:
			button.grab_focus()
			return


func _on_covered() -> void:
	if not is_visible_in_tree():
		view.lower_periscope()


# Everything but the opening: a thick ring, wide enough to reach the corners.
func _draw_eyepiece() -> void:
	var middle := _eyepiece.size * 0.5
	var radius := _eyepiece.size.y * StopView.EYEPIECE_RADIUS
	var width := middle.length() - radius + 2.0
	_eyepiece.draw_arc(middle, radius + width * 0.5, 0.0, TAU, 64, EYEPIECE, width)
