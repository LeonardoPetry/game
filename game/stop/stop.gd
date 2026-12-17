# The plaque of a stop (card #55): the name of the place and the searches the
# player can make there, with the periscope's eyepiece around the view while it
# is up. It turns each choice into SearchStop for the core, and raises and
# lowers the periscope on the view (game/stop/stop_view.gd), which shows what
# came of it.
#
# It stands in the corner, not across the bottom: the cursor near the window's
# edge turns the camera, and the player must be able to look down at the ground
# of the painting. It shows only while the carriage stands at a stop with
# nobody at the door; a knock lowers the periscope and gives the screen back to
# the door. Its searches are wooden plaques with the woodcut pointer beside the
# chosen one, as at the door (card #83, game/ui/plaque_pointer.gd).
#
# Its last button takes the hook out (card #56). While the hook is out the
# searches rest, and that button puts it away or lets go of what holds the rope;
# the throw and the pull are hook_pull, anywhere on the view. A note says what
# the player feels: the hurt hand, the hook that is gone.
# The periscope sees by the lantern's light (card #57): once the lantern is out
# the eyepiece shows nothing, but for the lightning's flash. What a search
# burns shows only on the cabin's flame, never on the plaque.
extends Control

const DoorScreen := preload("res://game/door/door.gd")
const LOWER_KEY := "ui.stop.lower_periscope"
const HOOK_KEY := "ui.stop.hook"
const PUT_AWAY_KEY := "ui.stop.put_hook_away"
const LET_GO_KEY := "ui.stop.let_go"
const HURT_KEY := "ui.stop.hand_hurt"
const HOOK_LOST_KEY := "ui.stop.hook_lost"
const EYEPIECE := Color(0.02, 0.018, 0.016)

@export var view: StopView
## The door's plaque, which keeps the screen while it still shows a visitor.
@export var door: Control

var _buttons: Array[InvestigationButton] = []
var _can_search := false
var _can_throw := false
var _periscope_sees := true
var _blind := false

@onready var _plaque: Control = %Plaque
@onready var _place: Label = %Place
@onready var _searches: Container = %Searches
@onready var _eyepiece: Control = %Eyepiece
@onready var _hook_button: Button = %Hook
@onready var _note: Label = %Note
@onready var _hook: HookView = view.hook()


func _ready() -> void:
	if Game.content != null:
		for action: InvestigationDef in Game.content.investigations():
			if action.searches_stop:
				var button := InvestigationButton.make(action)
				button.pressed.connect(_search.bind(action.id))
				_searches.add_child(button)
				_buttons.append(button)
	_eyepiece.draw.connect(_draw_eyepiece)
	add_child(PlaquePointer.new())
	_eyepiece.resized.connect(_eyepiece.queue_redraw)
	view.periscope_moved.connect(_refresh)
	_hook_button.pressed.connect(_on_hook_pressed)
	_hook.changed.connect(_refresh)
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
	if _hook.is_out() and event.is_action_pressed(&"hook_pull"):
		_hook.pull()
	elif _hook.phase == HookView.Phase.AIM and event.is_action_pressed(&"ui_cancel"):
		# Only the plaque's button lets the rope go: Esc and B are reached for by
		# reflex, and letting go loses the find for the run.
		_hook.stop()
	elif view.periscope_up and event.is_action_pressed(&"ui_cancel"):
		view.lower_periscope()
	elif not PlaqueInput.press_focused(self, event):
		return
	get_viewport().set_input_as_handled()


## Whether the eyepiece shows nothing: the periscope is up with the lantern out
## and no flash lighting the stop.
func periscope_blind() -> bool:
	return _blind


func _search(action_id: StringName) -> void:
	if not _plaque.visible or _hook.is_out():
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


func _on_hook_pressed() -> void:
	if _hook.is_out():
		_hook.stop()
	else:
		_hook.take_out()


func _refresh() -> void:
	var rules := Game.rules
	_can_search = rules != null and rules.can_search_stop()
	_can_throw = rules != null and rules.can_throw_hook()
	_periscope_sees = rules == null or rules.search_sees(StopView.PERISCOPE)
	if _can_search:
		_note.text = HOOK_LOST_KEY if not rules.has_hook() else HURT_KEY
		_note.visible = not rules.has_hook() or rules.hand_is_hurt()
		var node := Game.content.map_node(rules.carriage_node())
		_place.text = node.name_key if node != null else ""
	_update()


func _update() -> void:
	var door_taken := door != null and (door as DoorScreen).shows_visitor()
	var shown := (_can_search or _hook.is_out()) and view.halted() and not door_taken
	_searches.visible = not _hook.is_out()
	for button: InvestigationButton in _buttons:
		match button.action_id:
			StopView.PERISCOPE:
				button.text = LOWER_KEY if view.periscope_up else Game.content.investigation(button.action_id).name_key
			StopView.LIGHTNING:
				button.disabled = view.flash > 0.0
			_:
				button.disabled = shown and Game.rules.searched_this_visit(button.action_id)
	match _hook.phase:
		HookView.Phase.AWAY:
			_hook_button.text = HOOK_KEY
		HookView.Phase.HELD:
			_hook_button.text = LET_GO_KEY
		_:
			_hook_button.text = PUT_AWAY_KEY
	_hook_button.disabled = not _hook.can_stop() if _hook.is_out() else not _can_throw
	_eyepiece.visible = view.periscope_up
	var blind := view.periscope_up and view.flash <= 0.0 and not _periscope_sees
	if blind != _blind:
		_blind = blind
		_eyepiece.queue_redraw()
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
	if focused == _hook_button and (_hook.is_out() or not _hook_button.disabled):
		return
	if focused is InvestigationButton and is_ancestor_of(focused) and focused.is_visible_in_tree():
		var button := focused as InvestigationButton
		if not button.disabled or button.action_id == StopView.LIGHTNING:
			return
	if _hook.is_out():
		_hook_button.grab_focus()
		return
	for button: InvestigationButton in _buttons:
		if not button.disabled:
			button.grab_focus()
			return


func _on_covered() -> void:
	_hook.covered = not is_visible_in_tree()
	if _hook.covered:
		view.lower_periscope()


# Everything but the opening: a thick ring, wide enough to reach the corners.
func _draw_eyepiece() -> void:
	var middle := _eyepiece.size * 0.5
	var radius := _eyepiece.size.y * StopView.EYEPIECE_RADIUS
	var width := middle.length() - radius + 2.0
	_eyepiece.draw_arc(middle, radius + width * 0.5, 0.0, TAU, 64, EYEPIECE, width)
	if _blind:
		_eyepiece.draw_circle(middle, radius + 1.0, EYEPIECE)
