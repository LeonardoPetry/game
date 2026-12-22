# The map of the region (card #54; docs/brainstorm.md, "Mapa"), over the world
# on the interface layer (docs/arquitetura.md, section 9). It only shows what
# the core answers: the points the player has seen, the roads known, where the
# carriage stands and the rumors heard as notes. Picking a point a road away
# hands TravelRoad to the core; at the refuge, setting out hands EnterRegion.
# Each time the carriage moves the map closes, so the ride on the stage behind
# it shows (card #48).
# Whether a rumor is true is never asked: the note reads the same either way.
#
# Since card #103 (docs/hud.md, section 3) the lower right corner says the keys:
# "[M] Fechar", and the key of interact beside the planks while one of them has
# the focus: interact presses the focused button, which may be a road's point.
# Left out on purpose: the woodcut art of card #59, not approved yet, so the
# map is drawn here in plain shapes on the same 480×270 grid as its points; the
# oil each road burns, which only the cabin's flame shows (#57); and a choice
# among regions, since the prototype has one (docs/prototipo.md): at the refuge
# the map shows the first region in id order.
extends Control

# Opaque: the door's plaque under the map would read through it.
const PARCHMENT := Color(0.176471, 0.0980392, 0.0784314)
const INK := Color(0.337255, 0.235294, 0.192157)
const MARK := Color(0.54902, 0.411765, 0.329412)
# Radius of a point and of the ring around the carriage, in pixels of the grid.
const POINT_RADIUS := 3.0
const CARRIAGE_RADIUS := 6.0
const NOTE_WIDTH := 110.0

## The player is down at the refuge's camp (card #97): the carriage waits for
## them, and the main scene says it as the map opens.
var player_outside := false:
	set(value):
		if value != player_outside:
			player_outside = value
			_queue_refresh()

var _region := &""
# One rebuild per frame however many changes arrive in it (the rumors the main
# scene tells at the start come one command each).
var _refresh_queued := false
# What _draw draws, gathered by _refresh: each known road as its two ends, each
# seen point, and the carriage's point (or no carriage at the refuge).
var _roads: Array[PackedVector2Array] = []
var _points: Array[Vector2] = []
var _carriage := Vector2.INF

@onready var _region_name: Label = %RegionName
@onready var _places: Control = %Places
@onready var _set_out: Button = %SetOutButton
@onready var _set_out_why: Label = %SetOutWhy
@onready var _return: Button = %ReturnButton
@onready var _plank_key: KeyCap = $Actions/Planks/Key


func _ready() -> void:
	hide()
	_set_out.pressed.connect(_on_set_out)
	_return.pressed.connect(_on_return)
	# The planks (set out, return) show the focus by the woodcut pointer, as
	# at the door; the place names by their own frame (card #83).
	add_child(PlaquePointer.new())
	for plank: Button in [_set_out, _return]:
		plank.focus_entered.connect(_on_focus_changed)
		plank.focus_exited.connect(_on_focus_changed)
	_on_focus_changed()
	Game.state_changed.connect(_queue_refresh)
	visibility_changed.connect(_queue_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map_toggle"):
		visible = not visible
	elif visible and event.is_action_pressed(&"ui_cancel"):
		hide()
	elif visible and event.is_action_pressed(&"interact"):
		# The project's ui_accept has no controller button, so interact (A on a
		# controller) takes the focused point (review of #54).
		var focused := get_viewport().gui_get_focus_owner()
		if not (focused is Button and is_ancestor_of(focused) and not (focused as Button).disabled):
			return
		(focused as Button).pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PARCHMENT)
	for road: PackedVector2Array in _roads:
		draw_dashed_line(road[0], road[1], INK, 1.0, 3.0)
	for point: Vector2 in _points:
		draw_circle(point, POINT_RADIUS, INK)
	if _carriage != Vector2.INF:
		draw_arc(_carriage, CARRIAGE_RADIUS, 0.0, TAU, 16, MARK, 1.0)


# Deferred: a point's button sends the command that rebuilds the buttons, and
# is not taken out of the tree while it still handles its own press.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if not visible or not is_node_ready():
		return
	var rules := Game.rules
	_region = _region_shown()
	var region := Game.content.region(_region) if Game.content != null else null
	_roads.clear()
	_points.clear()
	_carriage = Vector2.INF
	# A lightning rebuilds the points too (card #90): the focus goes back to the
	# point it was on, or A would take a road the player did not pick.
	var focused := get_viewport().gui_get_focus_owner()
	var kept := focused.name if focused != null and _places.is_ancestor_of(focused) else &""
	for child: Node in _places.get_children():
		_places.remove_child(child)
		child.queue_free()
	var at_refuge := rules == null or rules.current_region() == &""
	_region_name.text = region.name_key if region != null else ""
	_set_out.visible = at_refuge and region != null
	# Greyed out with the reason beside it, as the door's full cabin is.
	var why := _why_not_set_out() if _set_out.visible else ""
	_set_out.disabled = why != ""
	_set_out.focus_mode = Control.FOCUS_NONE if _set_out.disabled else Control.FOCUS_ALL
	_set_out_why.text = why
	_set_out_why.visible = why != ""
	_return.visible = not at_refuge
	_return.disabled = rules == null or not rules.can_return_to_refuge()
	_return.focus_mode = Control.FOCUS_NONE if _return.disabled else Control.FOCUS_ALL
	if region != null and region.map != null and rules != null:
		_show_map(rules, region.map)
	queue_redraw()
	_keep_focus.call_deferred(kept)


func _show_map(rules: RunRules, map: MapDef) -> void:
	var revealed := rules.revealed_nodes(_region)
	for road_id: StringName in rules.known_roads(_region):
		var road := Game.content.road(road_id)
		_roads.append(PackedVector2Array([Vector2(road.from.position), Vector2(road.to.position)]))
	for node: MapNodeDef in map.nodes:
		if node == null or not revealed.has(node.id):
			continue
		_points.append(Vector2(node.position))
		_add_place_button(rules, node)
		if node.id == rules.carriage_node():
			_carriage = Vector2(node.position)
	for rumor_id: StringName in rules.heard_rumors(_region):
		_add_note(Game.content.rumor(rumor_id))


# The point's name under its dot, as a button: a point a road away is the only
# kind that can be picked, so a controller moves the focus between the next
# stretches only. Measured once in the tree, where it has the theme's font.
# Not a plank (card #83): a name written on the parchment, in light ink, with a
# frame around the focused one, so the controller sees where it will go.
func _add_place_button(rules: RunRules, node: MapNodeDef) -> void:
	var button := Button.new()
	button.name = String(node.id).replace(".", "_")
	button.text = node.name_key
	button.flat = true
	button.theme_type_variation = &"MapPlace"
	var road_id := rules.road_to(node.id)
	button.disabled = road_id == &""
	# A disabled button still takes the focus by arrows or d-pad (review of #54).
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.pressed.connect(_on_travel.bind(node.id))
	_places.add_child(button)
	button.reset_size()
	button.position = _inside(Vector2(node.position) + Vector2(-button.size.x / 2.0, POINT_RADIUS + 1.0), button.size)


# Above the point it names, since the name sits under it, and on the side with
# room for it.
func _add_note(rumor: RumorDef) -> void:
	var label := Label.new()
	label.name = String(rumor.id).replace(".", "_")
	label.text = rumor.note_key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = NOTE_WIDTH
	label.add_theme_color_override(&"font_color", MARK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_places.add_child(label)
	label.reset_size()
	var at := Vector2(rumor.node.position)
	var right := at.x + CARRIAGE_RADIUS + label.size.x <= size.x
	var x := at.x + CARRIAGE_RADIUS if right else at.x - CARRIAGE_RADIUS - label.size.x
	label.position = _inside(Vector2(x, at.y - POINT_RADIUS - label.size.y), label.size)


func _inside(at: Vector2, box: Vector2) -> Vector2:
	return at.clamp(Vector2.ZERO, (size - box).max(Vector2.ZERO))


func _region_shown() -> StringName:
	if Game.rules != null and Game.rules.current_region() != &"":
		return Game.rules.current_region()
	if Game.content == null or Game.content.regions().is_empty():
		return &""
	return Game.content.regions()[0].id


# Asked again at the press, not taken from when the button was made: a second
# press before the map rebuilds would take the same road back (checklist of
# #54), and there the carriage already stands on the point, with no road to it.
func _on_travel(node_id: StringName) -> void:
	var road_id := Game.rules.road_to(node_id) if Game.rules != null else &""
	if road_id != &"":
		_move(TravelRoad.new(road_id))


func _on_focus_changed() -> void:
	_plank_key.wanted = _set_out.has_focus() or _return.has_focus()


# The translation key of what keeps the carriage at the refuge, or "".
func _why_not_set_out() -> String:
	if Game.rules != null and not Game.rules.can_set_out():
		return "ui.map.no_more_expeditions"
	return "ui.map.go_inside" if player_outside else ""


func _on_set_out() -> void:
	if Game.rules != null and _region != &"" and _why_not_set_out() == "":
		_move(EnterRegion.new(_region))


func _on_return() -> void:
	if Game.rules != null:
		_move(ReturnToRefuge.new())


func _move(command: Command) -> void:
	if Game.submit(command):
		hide()


# A controller moves through focus, so an enabled button always holds it while
# the map is open: the first point a road away, else setting out or going back.
func _keep_focus(kept := &"") -> void:
	if not visible:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is Button and is_ancestor_of(focused) and not (focused as Button).disabled:
		return
	var again := _places.get_node_or_null(NodePath(kept)) as Button if kept != &"" else null
	if again != null and not again.disabled:
		again.grab_focus()
		return
	for child: Node in _places.get_children():
		if child is Button and not (child as Button).disabled:
			(child as Button).grab_focus()
			return
	for button: Button in [_set_out, _return]:
		if button.visible and not button.disabled:
			button.grab_focus()
			return
