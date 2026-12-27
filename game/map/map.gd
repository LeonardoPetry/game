# The map of the region (card #54; docs/brainstorm.md, "Mapa"): what is written over the
# sheet the player holds (card #137; map_sheet.gd). It only shows what the core answers:
# the points the player has seen, the roads known, where the carriage stands and the rumors
# heard as notes, and hands the sheet what to draw of them. The words are here, on the
# interface, because on the sheet the world's pixels would eat them.
# Since card #170 it is a thing of the cabin (docs/hud.md, section 10): it hangs from a nail
# by the door (game/carriage/map_on_nail.gd), is taken in both hands, needs light to be read
# and takes the carriage nowhere. That is the ropes' (game/carriage/window_rope.gd), and what
# setting out asks is game/map/departure.gd's.
# Whether a rumor is true is never asked: the note reads the same either way.
# Left out on purpose: the oil each road burns, which only the cabin's flame shows (#57);
# and a choice among regions, since the prototype has one (docs/prototipo.md): at the refuge
# the map shows the first region in id order.
extends Control

## The parchment as the lamps show it, and the ink of what is written on it.
const PARCHMENT := Color("#a5815f")
const INK := Color("#1a0d09")
const ICONS := {
	&"finds": preload("res://assets/graphics/map/road_finds.png"),
	&"people": preload("res://assets/graphics/map/road_people.png"),
	&"early_return": preload("res://assets/graphics/map/road_early_return.png"),
	&"dark": preload("res://assets/graphics/map/road_dark.png"),
	&"calm": preload("res://assets/graphics/map/road_calm.png"),
	&"siege": preload("res://assets/graphics/map/road_siege.png"),
}
const ICON_SIZE := Vector2(32, 32)
const NOTE_WIDTH := 80.0
const PIECE_HOLDS_KEY := "ui.map.piece_holds"
const TOO_DARK_KEY := "ui.map.too_dark"
const NOTE_MARGIN := 5.0

## The map in the player's hands, which this screen writes over. The main scene
## gives it; without one (the tests of this screen alone) the names stand where
## a sheet as large as the screen would have them.
var sheet: MapSheet:
	set(value):
		sheet = value
		_queue_refresh()

var _region := &""
# One rebuild per frame however many changes arrive in it (the rumors the main
# scene tells at the start come one command each).
var _refresh_queued := false

@onready var _region_name: Label = %RegionName
@onready var _places: Control = %Places
@onready var _note: Label = %Note


func _ready() -> void:
	hide()
	Game.state_changed.connect(_queue_refresh)
	visibility_changed.connect(_queue_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or (Game.rules != null and not Game.rules.state.incoming.is_empty()):
		return
	# Interact too: the key that took it from the nail hangs it back.
	for action: StringName in [&"leave_post", &"interact", &"ui_cancel"]:
		if event.is_action_pressed(action):
			hide()
			get_viewport().set_input_as_handled()
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


# What is written waits for the sheet to be up.
func _process(_delta: float) -> void:
	if sheet != null:
		sheet.raised = visible
		modulate.a = sheet.held_share()
		if visible and Game.rules != null and Game.rules.on_road() and Game.rules.light_to_read() and Game.content != null:
			sheet.carriage = _along_the_road(Game.rules)


# How many pixels of the screen one of the sheet's units takes around a point.
func _unit(at: Vector2) -> Vector2:
	return (_on_screen(at + Vector2(50.0, 50.0)) - _on_screen(at)) / 50.0


func _on_screen(at: Vector2) -> Vector2:
	return sheet.to_screen(at) if sheet != null else at / MapPaper.SHEET * size


# Deferred: a run told at once changes many times in one frame.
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
	for child: Node in _places.get_children():
		_places.remove_child(child)
		child.queue_free()
	_region_name.text = region.name_key if region != null else ""
	var dark := rules != null and not rules.light_to_read()
	_places.visible = not dark
	if sheet != null:
		sheet.lit = not dark
	var held := rules != null and rules.piece_holds_the_carriage()
	_note.text = TOO_DARK_KEY if dark else PIECE_HOLDS_KEY if held else ""
	_note.visible = _note.text != ""
	var map := rules.map_shown(_region) if rules != null else null
	if dark:
		_leave_blank()
	elif map != null:
		_show_map(rules, map)


# Without light the sheet is a parchment and no more.
func _leave_blank() -> void:
	if sheet == null:
		return
	var none: Array[Dictionary] = []
	var no_names: Array[Rect2] = []
	var unknown: Array[float] = []
	unknown.resize(ContentDB.MAP_DRAWINGS)
	unknown.fill(0.0)
	sheet.carriage = Vector2.INF
	sheet.paper.roads = none
	sheet.paper.slips = none
	sheet.paper.names = no_names
	sheet.paper.known = unknown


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
		names.append(_add_place_name(node))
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
		var bend := _bend(road)
		var middle := MapPaper.along(ends[0], bend, ends[1], 0.5)
		var ridden := taken.has(road_id)
		var icon := ICONS.get(road.kind) as Texture2D
		# Knowing the route does not mean the crowd is in sight yet.
		if road.kind == &"siege" and not ridden and not (rules.siege_ahead() and rules.state.road == road_id):
			icon = null
		roads.append({
			"id": road_id, "from": ends[0], "to": ends[1], "bend": bend, "ridden": ridden,
			"left": left.has(road_id), "icon": icon,
			"icon_rect": Rect2(middle + Vector2(road.icon_offset) - ICON_SIZE * 0.5, ICON_SIZE),
		})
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


# The place's name under its drawing: written on the parchment, not a plank (card #83).
# Measured once in the tree, where it has the theme's font. Returns where on the sheet it is
# written.
func _add_place_name(node: MapNodeDef) -> Rect2:
	var label := Label.new()
	label.name = String(node.id).replace(".", "_")
	label.text = node.name_key
	label.theme_type_variation = &"MapPlace"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_places.add_child(label)
	label.reset_size()
	var at := Vector2(node.position)
	label.position = _inside((_on_screen(at) - Vector2(label.size.x * 0.5, 0.0)).round(), label.size)
	var box := label.size / _unit(at)
	return Rect2(at - Vector2(box.x * 0.5, 0.0), box).grow_individual(0.0, -4.0, 0.0, -4.0)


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
