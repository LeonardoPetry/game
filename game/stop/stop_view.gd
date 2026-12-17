# The view of a stop (card #55; docs/brainstorm.md, "Paradas"): the painting the
# carriage halts in front of, with what lies there. It stands behind the
# carriage and to its right, turned toward the seat, so the same painting shows
# in the right window, in the gap of the door and in the periscope, which is a
# second camera on the roof with a narrow lens.
#
# It only shows what the core decided: the stop of the point the carriage is at,
# and the finds the core hands over, those in plain sight from the arrival and
# the others once their search has been made. A find of the lantern shows while
# the lantern is raised at the window, one of the lightning only in the flash,
# one of the periscope only through it. A find is a small thing painted into
# the view, with no glow and no mark.
#
# The painting rides in with the stage (stage.gd) and, when the carriage leaves,
# away behind it. It would cross the cabin and the layers beside the road on the
# way, so it thins out with the distance from its place, and those layers thin
# out as it arrives.
#
# The light outside, the flash and the periscope being up are only on the
# screen. The search itself is SearchStop, which game/stop/stop.gd hands to the
# core.
# Left out on purpose: the hook (#56), the red accent of the painting's lanterns
# (it waits for the mask per layer, as in stage.gd), the sound of the lightning.
class_name StopView
extends Node3D

## The periscope went up or came down.
signal periscope_moved

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const PERISCOPE := &"investigation.periscope"
const LANTERN := &"investigation.lantern"
const LIGHTNING := &"investigation.lightning"
## Which way the painting stands from the seat: halfway between the door and the
## right window.
const BEARING := -PI * 0.25
## Metres from its place where the painting is whole, and where it is gone. The
## far one keeps it out of the cabin, which it would reach at about 9 m.
const WHOLE_WITHIN := 1.5
const GONE_AT := 7.0
## The colour of the light on the painting: the night, what the raised lantern
## adds and what the lightning adds at its strongest.
const NIGHT := Color(0.64, 0.64, 0.68)
const LANTERN_LIGHT := Color(0.56, 0.42, 0.26)
const FLASH_LIGHT := Color(0.8, 0.85, 0.9)
## How quickly the lantern's light comes and goes, as the lantern moves.
const LIGHT_RATE := 6.0
## How far in front of the painting a find hangs, in metres.
const FIND_GAP := 0.02
const PERISCOPE_TURN_SPEED := 0.45
## The radius of the periscope's eyepiece (drawn by stop.gd), as a share of the
## window's height.
const EYEPIECE_RADIUS := 0.46

@export var stage: Node3D
## The camera the player looks through with the periscope down.
@export var seat: Camera3D

var periscope_up := false
## The lightning's light now, from 0 to 1.
var flash := 0.0

var _here: Painting
var _leaving: Array[Painting] = []
var _since_strike := INF
var _lantern := 0.0

@onready var _periscope: SeatedCamera = $Mount/Periscope


func _ready() -> void:
	($Mount as Node3D).rotation.y = BEARING
	_periscope.turn_speed = PERISCOPE_TURN_SPEED
	if stage != null:
		stage.moved.connect(_on_moved)
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	_arrive()
	_refresh()
	_lantern = 1.0 if _lantern_raised() else 0.0
	_place_all()


func _process(delta: float) -> void:
	_since_strike += delta
	flash = Portrait.flash_at(_since_strike)
	_lantern = lerpf(_lantern, 1.0 if _lantern_raised() else 0.0, 1.0 - exp(-LIGHT_RATE * delta))
	_place_all()


## Whether the carriage stands still in front of a stop.
func halted() -> bool:
	return _here != null and not (stage != null and stage.riding)


func raise_periscope() -> void:
	if periscope_up or not halted():
		return
	periscope_up = true
	_periscope.angles = Vector2.ZERO
	_periscope.make_current()
	periscope_moved.emit()


func lower_periscope() -> void:
	if not periscope_up:
		return
	periscope_up = false
	if seat != null:
		seat.make_current()
	else:
		_periscope.current = false
	periscope_moved.emit()


## How far a lens may turn and still look at a painting this size (pitch on x,
## yaw on y, away from facing its middle), from `eye` metres above the painting's
## foot. `lens` is half of the round view it sees. Every bit of the painting
## can be reached, and the view never leaves it whole.
static func lens_limits(size: Vector2, distance: float, eye: float, lens: float) -> Rect2:
	var down := atan(eye / distance) - lens
	var up := atan((size.y - eye) / distance) - lens
	var side := maxf(atan(size.x * 0.5 / distance) - lens, 0.0)
	if down + up < 0.0:
		down = (down - up) * 0.5
		up = -down
	return Rect2(-down, -side, down + up, 2.0 * side)


## How much of a painting stands `offset` metres along the road from its place.
static func presence_at(offset: float) -> float:
	return 1.0 - smoothstep(WHOLE_WITHIN, GONE_AT, absf(offset))


func _on_moved() -> void:
	lower_periscope()
	_arrive()


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.STOP_SEARCHED and fact.args.get("action") == LIGHTNING:
		_since_strike = 0.0


func _refresh() -> void:
	if Game.rules == null or not Game.rules.can_search_stop():
		lower_periscope()
	if _here == null or Game.rules == null or Game.rules.current_stop() != _here.stop.id:
		return
	for action: StringName in [PERISCOPE, LANTERN, LIGHTNING]:
		_here.add_finds(Game.rules.finds_shown_by(action), action)


# The painting of the point the carriage is at now comes in; the one that was
# here goes away behind it, or vanishes with the stage at the refuge.
func _arrive() -> void:
	var rules := Game.rules
	var region := Game.content.region(rules.current_region()) if rules != null and rules.current_region() != &"" else null
	var fog := region.stage if region != null else null
	if _here != null:
		_here.leave(stage)
		_leaving.append(_here)
		_here = null
	if fog == null:
		for old: Painting in _leaving:
			old.free_panels()
		_leaving.clear()
		return
	var stop := Game.content.stop(rules.current_stop()) if rules.current_stop() != &"" else null
	if stop == null or stop.layers.is_empty():
		return
	_here = Painting.new(stop, fog)
	add_child(_here.root, true)
	_here.add_finds(rules.finds_in_plain_sight(), &"")
	_aim_periscope(stop.layers[0])


func _aim_periscope(layer: StageLayerDef) -> void:
	var half := atan(tan(deg_to_rad(_periscope.fov) * 0.5) * 2.0 * EYEPIECE_RADIUS)
	var eye := ($Mount as Node3D).position.y + global_position.y - Stage.GROUND_HEIGHT - layer.rise
	_periscope.limits = lens_limits(Painting.size_of(layer), layer.distance, eye, half)


# At the window, as carriage.gd hangs it: not while it is raised at a visitor.
func _lantern_raised() -> bool:
	if Game.rules == null or not Game.rules.searched_this_visit(LANTERN):
		return false
	var visitor := Game.rules.visitor_at_door()
	return visitor == &"" or not Game.rules.investigated_this_encounter(visitor, LANTERN)


func _place_all() -> void:
	var reach := 0.0
	var room := 1.0
	for index: int in range(_leaving.size() - 1, -1, -1):
		var old := _leaving[index]
		var offset := old.offset(stage)
		if presence_at(offset) <= 0.0:
			old.free_panels()
			_leaving.remove_at(index)
			continue
		old.place(offset)
		old.light(NIGHT + FLASH_LIGHT * flash)
		reach = maxf(reach, old.reach)
		room = minf(room, 1.0 - presence_at(offset))
	if _here != null:
		var offset := _here.offset(stage)
		_here.place(offset)
		_here.light(NIGHT + LANTERN_LIGHT * _lantern + FLASH_LIGHT * flash)
		_here.show_finds({
			PERISCOPE: periscope_up,
			LANTERN: _lantern_raised(),
			LIGHTNING: flash > 0.0,
		})
		reach = maxf(reach, _here.reach)
		room = minf(room, 1.0 - presence_at(offset))
	if stage != null:
		stage.make_room(reach, room)
		stage.light_up(flash)


# A stop's painting on the stage: its layers and the finds shown on them.
class Painting:
	var stop: StopDef
	var root := Node3D.new()
	## How far to the right of the road the painting reaches, in metres.
	var reach := 0.0

	var _fog: StageDef
	var _materials: Array[ShaderMaterial] = []
	# find id -> its panel, and the searches that show it ("" for plain sight).
	var _finds: Dictionary[StringName, MeshInstance3D] = {}
	var _shown_by: Dictionary[StringName, Array] = {}
	var _left := false
	var _left_at := 0.0
	var _traveled_then := 0.0

	func _init(stop_def: StopDef, fog: StageDef) -> void:
		stop = stop_def
		_fog = fog
		root.name = "Painting"
		root.rotation.y = BEARING
		for index: int in stop.layers.size():
			var layer := stop.layers[index]
			var panel := _panel(layer.texture, size_of(layer))
			panel.name = "Layer%d" % index
			panel.position = Vector3(0.0, Stage.GROUND_HEIGHT + layer.rise + layer.height * 0.5, -layer.distance)
			root.add_child(panel)
			var side := size_of(layer).x * 0.5
			reach = maxf(reach, side * cos(BEARING) - layer.distance * sin(BEARING))

	static func size_of(layer: StageLayerDef) -> Vector2:
		return Vector2(layer.height * layer.texture.get_width() / float(layer.texture.get_height()), layer.height)

	func add_finds(ids: Array[StringName], action: StringName) -> void:
		for id: StringName in ids:
			if not _finds.has(id):
				_finds[id] = _find_panel(id)
				_shown_by[id] = []
				root.add_child(_finds[id])
			if not _shown_by[id].has(action):
				_shown_by[id].append(action)

	## Metres along the road from its place: ahead while the carriage rides to
	## it, behind once it has left.
	func offset(stage_node: Node3D) -> float:
		if stage_node == null:
			return 0.0
		return _left_at - (stage_node.traveled - _traveled_then) if _left else stage_node.ride_left()

	# Where it stands when the carriage leaves: its place, or on the way to it
	# when another road was taken mid-ride. The stage has already started the
	# new ride, so the last place it was drawn at tells.
	func leave(stage_node: Node3D) -> void:
		_left = true
		_left_at = root.position.z
		_traveled_then = stage_node.traveled if stage_node != null else 0.0
		for id: StringName in _finds:
			_finds[id].visible = _shown_by[id].has(&"")

	# The road runs along the world's z, and the view node has no turn of its own.
	func place(at: float) -> void:
		root.position.z = at
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"presence", StopView.presence_at(at))

	func light(color: Color) -> void:
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"tint", color)

	func show_finds(active: Dictionary) -> void:
		for id: StringName in _finds:
			_finds[id].visible = _shown_by[id].any(func(action: StringName) -> bool: return action == &"" or active[action])

	func free_panels() -> void:
		root.queue_free()

	func _find_panel(id: StringName) -> MeshInstance3D:
		var layer := stop.layers[0]
		var entry: StopFindDef = stop.finds.filter(func(e: StopFindDef) -> bool: return e != null and e.find != null and e.find.id == id)[0]
		var image := entry.find.texture
		var height := entry.find.height
		var panel := _panel(image, Vector2(height * image.get_width() / float(image.get_height()), height))
		panel.name = String(id).replace(".", "_")
		var size := size_of(layer)
		var share := Vector2(entry.at) / layer.texture.get_size() - Vector2.ONE * 0.5
		var foot := Stage.GROUND_HEIGHT + layer.rise + size.y * 0.5
		panel.position = Vector3(share.x * size.x, foot - share.y * size.y, -layer.distance + FIND_GAP)
		return panel

	func _panel(image: Texture2D, size: Vector2) -> MeshInstance3D:
		var mesh := QuadMesh.new()
		mesh.size = size
		var panel := MeshInstance3D.new()
		panel.mesh = mesh
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := Stage.panel_material(image, NIGHT, _fog)
		_materials.append(material)
		panel.material_override = material
		return panel
