# The map of the region (card #54; docs/brainstorm.md, "Mapa"): what is written
# and pressed over the sheet the player holds (card #137; map_sheet.gd). It only
# shows what the core answers: the points the player has seen, the roads known,
# where the carriage stands and the rumors heard as notes, and hands the sheet
# what to draw of them. The words are here, on the interface, because on the
# sheet the world's pixels would eat them. Picking a point a road away
# hands TravelRoad to the core; at the refuge, setting out hands EnterRegion.
# On a road (card #156) nothing can be picked, and the carriage's ring goes along
# it as the core does.
# Each time the carriage leaves the map closes, so the ride on the stage behind
# it shows (card #48).
# Whether a rumor is true is never asked: the note reads the same either way.
#
# Since card #103 (docs/hud.md, section 3) the lower right corner says the keys:
# "[M] Fechar", and the key of interact beside the planks while one of them has
# the focus: interact presses the focused button, which may be a road's point.
# Setting out with somebody at the refuge's fire asks who goes first (card #133,
# game/map/who_goes.gd): the second press of the same plank leaves.
# After the last expedition the same plank spends the last night (card #50): the
# first press turns it into "End the journey", and the second ends the run on the morning's page (game/refuge/morning.gd).
# Left out on purpose: the oil each road burns, which only the cabin's flame
# shows (#57); and a choice among regions, since the prototype has one (docs/prototipo.md): at the refuge
# the map shows the first region in id order.
extends Control

signal hunger_warning
signal graft_offered

## The parchment as the lamps show it, and the ink of what is written on it.
const PARCHMENT := Color("#a5815f")
const INK := Color("#1a0d09")
const NOTE_WIDTH := 80.0
const PIECE_HOLDS_KEY := "ui.map.piece_holds"
const NOTE_MARGIN := 5.0
## How much of what is written on the sheet shows under the list of who goes.
const DIMMED := 0.3
## How long Set out waits after opening the question before it answers it, so the
## second click of a double click does not leave with everybody staying.
const SET_OUT_GUARD_SECONDS := 0.4

## The map in the player's hands, which this screen writes over. The main scene
## gives it; without one (the tests of this screen alone) the names stand where
## a sheet as large as the screen would have them.
var sheet: MapSheet:
	set(value):
		sheet = value
		_queue_refresh()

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

# The plank asked to spend the last night (card #50): the next press does it.
var _ending := false

# When the question of who goes, or of the last night, came up, in the engine's milliseconds.
var _asked_at := 0

@onready var _region_name: Label = %RegionName
@onready var _places: Control = %Places
@onready var _set_out: Button = %SetOutButton
@onready var _set_out_why: Label = %SetOutWhy
@onready var _return: Button = %ReturnButton
@onready var _who_goes: WhoGoes = %WhoGoes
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
	visibility_changed.connect(_on_visibility_changed)
	_who_goes.visibility_changed.connect(func() -> void: _places.modulate.a = DIMMED if _who_goes.visible else 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if Game.rules != null and not Game.rules.state.incoming.is_empty():
		return
	if event.is_action_pressed(&"map_toggle"):
		visible = not visible
	elif visible and event.is_action_pressed(&"ui_cancel"):
		if _who_goes.visible:
			_who_goes.hide()
			_set_out.grab_focus()
		else:
			hide()
	elif visible and event.is_action_pressed(&"interact"):
		# The project's ui_accept has no controller button, so interact (A on a
		# controller) takes the focused point (review of #54).
		var focused := get_viewport().gui_get_focus_owner()
		if not (focused is Button and is_ancestor_of(focused) and not (focused as Button).disabled):
			return
		if _in_sight():
			(focused as Button).pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


# What is written waits for the sheet to be up.
func _process(_delta: float) -> void:
	if sheet != null:
		sheet.raised = visible
		modulate.a = sheet.held_share()
		if visible and Game.rules != null and Game.rules.on_road() and Game.content != null:
			sheet.carriage = _along_the_road(Game.rules)


# Closed with the question open, the map does not come back up asking it.
func _on_visibility_changed() -> void:
	if not visible:
		_who_goes.hide()
		_ending = false
	_queue_refresh()


# Whether the player sees what they would pick: the sheet takes a moment to come
# up, and a press in it took a road nobody had seen (review of #137).
func _in_sight() -> bool:
	return sheet == null or sheet.held_share() >= 0.5


# How many pixels of the screen one of the sheet's units takes around a point.
func _unit(at: Vector2) -> Vector2:
	return (_on_screen(at + Vector2(50.0, 50.0)) - _on_screen(at)) / 50.0


func _on_screen(at: Vector2) -> Vector2:
	return sheet.to_screen(at) if sheet != null else at / MapPaper.SHEET * size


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
	# With no expedition left, the same plank spends the last night (card #50).
	var night := _set_out.visible and rules != null and rules.can_spend_last_night()
	_set_out.text = "ui.map.set_out" if not night else "ui.map.end_journey" if _ending else "ui.map.last_night"
	_set_out.disabled = why != ""
	_set_out.focus_mode = Control.FOCUS_NONE if _set_out.disabled else Control.FOCUS_ALL
	_set_out_why.text = why
	_set_out_why.visible = why != ""
	_return.visible = not at_refuge
	_return.disabled = rules == null or not rules.can_return_to_refuge()
	_return.focus_mode = Control.FOCUS_NONE if _return.disabled else Control.FOCUS_ALL
	if not at_refuge and rules.piece_holds_the_carriage():
		_set_out_why.text = PIECE_HOLDS_KEY
		_set_out_why.visible = true
	var map := rules.map_shown(_region) if rules != null else null
	if map != null:
		_show_map(rules, map)
	_keep_focus.call_deferred(kept)


func _show_map(rules: RunRules, map: MapDef) -> void:
	var revealed := rules.revealed_nodes(_region)
	var reached := rules.reached_nodes(_region)
	var known: Array[float] = []
	known.resize(ContentDB.MAP_DRAWINGS)
	known.fill(0.0)
	var carriage := Vector2.INF
	var names: Array[Rect2] = []
	for node: MapNodeDef in map.nodes:
		if node == null or not revealed.has(node.id):
			continue
		# The game only logs what the catalog refuses: a drawing the sheet does not
		# have still gets here.
		if node.drawing >= 0 and node.drawing < known.size():
			known[node.drawing] = 2.0 if reached.has(node.id) else 1.0
		names.append(_add_place_button(rules, node))
		if node.id == rules.carriage_node():
			carriage = _stand(node)
	var slips: Array[Dictionary] = []
	for rumor_id: StringName in rules.heard_rumors(_region):
		# The slip waits for the expedition whose sheet has the place (card #167).
		if map.nodes.has(Game.content.rumor(rumor_id).node):
			slips.append(_add_note(Game.content.rumor(rumor_id)))
	if sheet == null:
		return
	var roads: Array[Dictionary] = []
	var taken := rules.roads_taken(_region)
	var left := rules.roads_left_behind(_region)
	for road_id: StringName in rules.known_roads(_region):
		var road := Game.content.road(road_id)
		var ends := [_stand(road.from), _stand(road.to)]
		roads.append({"from": ends[0], "to": ends[1], "bend": _bend(road), "ridden": taken.has(road_id), "left": left.has(road_id)})
	sheet.carriage = _along_the_road(rules) if rules.on_road() else carriage
	sheet.paper.roads = roads
	sheet.paper.slips = slips
	sheet.paper.names = names
	sheet.paper.known = known


# Where on the sheet the carriage is while it rides, to the unit: the ring is made
# again each time it moves.
func _along_the_road(rules: RunRules) -> Vector2:
	var road := Game.content.road(rules.state.road)
	if road == null or road.from == null or road.to == null:
		return Vector2.INF
	var share := rules.road_progress()
	if road.from.id != rules.carriage_node():
		share = 1.0 - share
	var ends := [_stand(road.from), _stand(road.to)]
	return MapPaper.along(ends[0], _bend(road), ends[1], share).round()


func _bend(road: RoadDef) -> Vector2:
	return Vector2(road.bend) if road.bend != Vector2i.ZERO else (_stand(road.from) + _stand(road.to)) * 0.5


# Where the carriage stands at a place, and its roads end: between the drawing
# and the name.
func _stand(node: MapNodeDef) -> Vector2:
	return Vector2(node.position) - Vector2(0.0, 12.0)


# The place's name under its drawing, as a button: a point a road away is the only
# kind that can be picked, so a controller moves the focus between the next
# stretches only. Measured once in the tree, where it has the theme's font.
# Not a plank (card #83): a name written on the parchment, in light ink, with a
# frame around the focused one, so the controller sees where it will go.
# Returns where on the sheet it is written.
func _add_place_button(rules: RunRules, node: MapNodeDef) -> Rect2:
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
	if not button.disabled:
		button.gui_input.connect(_on_place_input.bind(button))
	_places.add_child(button)
	button.reset_size()
	var at := Vector2(node.position)
	button.position = _inside((_on_screen(at) - Vector2(button.size.x * 0.5, 0.0)).round(), button.size)
	var box := button.size / _unit(at)
	# The words alone: a road may run along the empty rim of the button.
	return Rect2(at - Vector2(box.x * 0.5, 0.0), box).grow_individual(-8.0, -4.0, -8.0, -4.0)


# The mouse moves the focus, whose frame shows which place would be picked. Only
# as it moves: resting where the map is rebuilt (a lightning), it would take the
# focus from a controller, and A would ride to a place nobody picked.
func _on_place_input(event: InputEvent, button: Button) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.relative != Vector2.ZERO and not button.has_focus():
		button.grab_focus()


# What the rumor's slip of paper says, and the slip the sheet draws under it.
func _add_note(rumor: RumorDef) -> Dictionary:
	var label := Label.new()
	label.name = String(rumor.id).replace(".", "_")
	label.text = rumor.note_key
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = NOTE_WIDTH
	label.add_theme_color_override(&"font_color", INK)
	label.add_theme_constant_override(&"outline_size", 0)
	label.add_theme_constant_override(&"line_spacing", -2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_places.add_child(label)
	label.reset_size()
	var corner := Vector2(rumor.node.note_position)
	label.position = _inside(_on_screen(corner).round(), label.size)
	var box := Rect2(corner, label.size / _unit(corner)).grow(NOTE_MARGIN)
	return {"rect": box, "about": Vector2(rumor.node.position) - Vector2(0.0, 70.0)}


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
	if Game.rules != null and Game.rules.hunger != null:
		return ""
	# The last night needs no carriage (card #50): it is spent from anywhere.
	if Game.rules != null and Game.rules.can_spend_last_night():
		return ""
	return "ui.map.go_inside" if player_outside else ""


func _on_set_out() -> void:
	if not _in_sight():
		return
	if Game.rules != null and Game.rules.hunger != null:
		hide()
		hunger_warning.emit()
		return
	if Game.rules != null and Game.rules.can_spend_last_night():
		# It ends the run for good, and the plank has the focus as the map opens:
		# the first press only says so.
		# Whoever asks to be decided for is asked about there (card #196).
		var asks := WhoGoes.needed() and not _who_goes.visible
		if not _ending or asks:
			_ending = true
			_asked_at = Time.get_ticks_msec()
			_refresh()
			if asks:
				_who_goes.open()
		elif not _just_asked():
			_move(SpendLastNight.new())
		return
	if Game.rules == null or _region == &"" or _why_not_set_out() != "" or not _in_sight():
		return
	if Game.rules.can_graft():
		hide()
		graft_offered.emit()
		return
	if WhoGoes.needed() and not _who_goes.visible:
		_who_goes.open()
		_asked_at = Time.get_ticks_msec()
		return
	if _who_goes.visible and _just_asked():
		return
	_move(EnterRegion.new(_region))


func _just_asked() -> bool:
	return Time.get_ticks_msec() - _asked_at < SET_OUT_GUARD_SECONDS * 1000.0


func _on_return() -> void:
	if Game.rules != null:
		_move(ReturnToRefuge.new())


func _move(command: Command) -> void:
	if _in_sight() and Game.submit(command):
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
