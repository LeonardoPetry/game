# Who holds the step (card #96; docs/brainstorm.md, "Dentro e fora"): one figure
# for each one the core says travels on the step, hanging on to the carriage's
# right side by the window, so the right window sees them at the left edge
# of the stop's view, half behind the window's post, and the stop stays in
# sight. Each is the visitor's body, on their feet with the hands on a rail
# (card #229, game/carriage/step_figure.gd), their face to the window; whoever has no
# model yet is the portrait of the door, cut at the waist. A road loses them as the
# carriage arrives (card #156), when the player may be at the window: the human falls
# out of sight, and the impostor, who lets go without a sound, is gone once nobody
# looks, so the player notices only by looking again.
# Whoever climbs from the door comes along the step once the door's portrait has gone
# (Portrait.departure_seconds), or the same person would be in two places. If someone is
# at the rail, in the way, they go over to the strap meanwhile and leave it free: past
# them there is no room.
# It reconciles with the core on every state change (RunRules.travellers), not
# on facts, so a run loaded or started anew shows what its state says; the fact only
# says that someone has just climbed.
# Decoration (docs/arquitetura.md, section 6): it touches no rule and draws from
# no generator of the run.
# Left out on purpose: the periscope, whose aim is held to the stop's painting
# (StopView.lens_limits) and never turns down to the carriage's side; the portraits'
# breath and blink (game/door/portrait.gd does them for the one at the
# door); and the step at the refuge, where nobody rides and the camp keeps the
# carriage it knows.
class_name StepRiders
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const Exterior := preload("res://game/carriage/carriage_exterior.gd")
## Where the feet of each one are, in the cabin's space (the right wall is at x 1.225,
## its outer side at 1.4 and the back wheel's at 1.56, under the step): the first
## behind the window's front edge, at the rail; the second at the board's edge,
## hanging out over the road on a strap from the rail. So both are seen, and they
## stand before no more of what the player is there to find than the portraits did
## (tests/game/test_window_framing.gd). Two, as BalanceDef.step_room holds
## today; a bigger step shows only the first two.
const FEET: Array[Vector3] = [Vector3(1.86, 0.02, -0.82), Vector3(2.0, 0.02, -0.35)]
## Which way the chest looks: to the wall, and a little to the window.
const CHEST: Array[Vector3] = [Vector3(-1.0, 0.0, 0.8), Vector3(-1.0, 0.0, 0.3)]
const HANGS_OUT: Array[float] = [0.0, StepFigure.HANGING]
## What the hands of each one hold, the left and the right: the rail, and the strap,
## which the short hold as much lower (TALL is who the places were measured with).
const HOLDS: Array[Array] = [
	[Vector3(1.5, 1.0, -0.62), Vector3(1.5, 1.0, -0.94)],
	[Vector3(2.01, 1.0, -0.28), Vector3(1.96, 1.0, -0.4)],
]
const TALL := 1.45
## Where the strap of the second is tied to the rail.
const STRAP_FROM := Vector3(1.5, 1.0, -0.39)
## The rail, from end to end, and the board under the feet: its middle and size.
const RAIL_FROM := Vector3(1.5, 1.0, -1.2)
const RAIL_TO := Vector3(1.5, 1.0, -0.33)
const RAIL_RADIUS := 0.014
const BOARD := AABB(Vector3(1.62, -0.03, -1.15), Vector3(0.48, 0.05, 1.0))
const WALL := 1.38
## The same for a portrait, at the height the door's stands at: the second further
## out, smaller and seen past the first, clear of the page the wind leaves (card #212).
const SPOTS: Array[Vector3] = [Vector3(1.6, 0.45, -0.42), Vector3(2.8, 0.45, -0.8)]
## What they turn their faces to: the right window (Cabin/WindowSpot).
const FACING := Vector3(1.0, 1.2, 0.42)
## The night's light on a portrait, a little under the stop painting's:
## brighter, they stood out of the painting like cut-outs.
const NIGHT := Color(0.5, 0.5, 0.55)
## From where, along the step, whoever climbs comes to their place, and in how long.
const COMES_FROM := Vector3(0.0, 0.0, -1.1)
const COMES_SECONDS := 1.4
## How long who is at the rail takes to go over to the strap: by this share of it the
## left hand has the strap, and only then the right lets go of the rail.
const MOVES_SECONDS := 1.6
const TAKES_STRAP := 0.35
## How long whoever falls takes to be gone from the window, in seconds.
const FALL_SECONDS := 0.7
## Metres per second, each second.
const FALL_SPEED_UP := 9.8
const LETS_GO := -1.0
## The Apresentador has them (card #160): gone with the light, looked at or not.
const TAKEN := -2.0

## The stage, which knows how fast the carriage rides.
@export var stage: Node3D

var _shown: Array[StringName] = []
var _figures: Dictionary[StringName, Node3D] = {}
# The place each one has on the step, and the seconds until whoever climbed is at it.
var _places: Dictionary[StringName, int] = {}
var _coming: Dictionary[StringName, float] = {}
# The seconds until whoever goes over to the strap is on it.
var _moves: Dictionary[StringName, float] = {}
# Who climbed with this screen watching, until they are shown.
var _climbed: Array[StringName] = []
# Those lost in sight: the figure to the seconds it has been falling, or to
# LETS_GO for one who waits for the player to look away, or to TAKEN.
var _lost: Dictionary[Node3D, float] = {}
var _run: RunRules
var _strap: StepStrap


func _ready() -> void:
	_build_step()
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	var pace: float = stage.pace() if stage != null else 0.0
	for visitor_id: StringName in _figures:
		if _coming.has(visitor_id) or _moves.has(visitor_id):
			_come(visitor_id, delta)
		var body := _figures[visitor_id] as StepFigure
		if body != null and body.visible:
			body.advance(delta, pace)
	for figure: Node3D in _lost.keys():
		var body := figure as StepFigure
		if _lost[figure] >= 0.0:
			var before := _lost[figure]
			_lost[figure] += delta
			figure.position.y -= FALL_SPEED_UP * 0.5 * (pow(_lost[figure], 2.0) - pow(before, 2.0))
			if body != null:
				body.fall(delta)
		elif body != null:
			body.advance(delta, pace)
		var in_the_dark := _lost[figure] == TAKEN and owner != null and bool(owner.get(&"blackout"))
		if _lost[figure] >= FALL_SECONDS or in_the_dark or not _in_view(figure):
			_lost.erase(figure)
			figure.queue_free()
	_strap.advance(delta, _hands_on_the_strap())


## Who is shown holding the step, in the core's order.
func shown() -> Array[StringName]:
	return _shown.duplicate()


## The figure of one shown on the step, or null: a StepFigure, or a flat portrait.
func figure_of(visitor_id: StringName) -> Node3D:
	return _figures.get(visitor_id)


## Whether anyone is there to be seen on the step, one just lost too.
func anyone() -> bool:
	return not (_figures.is_empty() and _lost.is_empty())


# The fact comes before its state_changed.
func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.VISITOR_CLIMBED:
		_climbed.append(StringName(fact.args["visitor"]))


func _refresh() -> void:
	# The portraits, made for the window's view and cut at the waist, would float
	# beside the carriage from the refuge's camp (card #97).
	visible = Game.rules == null or Game.rules.current_region() != &""
	var riding: Array[StringName] = []
	if Game.rules != null:
		riding = Game.rules.travellers(VisitorInstance.ON_STEP)
	var climbed := _climbed.duplicate()
	_climbed.clear()
	if riding == _shown and _run == Game.rules:
		return
	if _run != Game.rules or not visible:
		_clear()
	_run = Game.rules
	for visitor_id: StringName in _figures.keys():
		if visitor_id in riding:
			continue
		var figure := _figures[visitor_id]
		var unseen := not figure.visible
		_figures.erase(visitor_id)
		_places.erase(visitor_id)
		_coming.erase(visitor_id)
		_moves.erase(visitor_id)
		var visitor: VisitorInstance = Game.rules.state.visitors.get(visitor_id)
		if visitor != null and visitor.place == VisitorInstance.LOST and not unseen and _in_view(figure):
			var fell := Game.rules.state.facts.count(FactTypes.VISITOR_FELL, {"visitor": visitor_id}) > 0
			var taken := Game.rules.state.facts.count(FactTypes.RINGMASTER_TOOK, {"visitor": visitor_id}) > 0
			_lost[figure] = TAKEN if taken else 0.0 if fell else LETS_GO
		else:
			figure.queue_free()
	_shown = riding
	# Whoever is there keeps their place, whoever else goes or comes.
	for visitor_id: StringName in riding:
		if not _figures.has(visitor_id):
			_put(visitor_id, visitor_id in climbed)


func _put(visitor_id: StringName, just_climbed: bool) -> void:
	var free := range(FEET.size()).filter(func(index: int) -> bool: return not _places.values().has(index))
	if free.is_empty():
		return
	var place: int = free[0]
	var body := BenchRiders.body_of(visitor_id)
	var wait := Portrait.departure_seconds(Game.rules, visitor_id) if just_climbed else 0.0
	if just_climbed and place > 0:
		place = 0
		var before: StringName = _places.find_key(0)
		_places[before] = 1
		_moves[before] = MOVES_SECONDS
		wait = maxf(wait, MOVES_SECONDS + _coming.get(before, 0.0))
	var figure: Node3D = _body(body, place) if body != null else _portrait(visitor_id, SPOTS[place])
	if figure == null:
		return
	figure.name = String(visitor_id).replace(".", "_")
	_figures[visitor_id] = figure
	_places[visitor_id] = place
	add_child(figure)
	if body != null:
		(figure as StepFigure).pose()
	if just_climbed:
		_coming[visitor_id] = wait + COMES_SECONDS
		_come(visitor_id, 0.0)
	elif place == 1:
		# Found there, by a run loaded: the strap is theirs already.
		_strap.advance(StepStrap.PULL_SECONDS, _hands_on_the_strap())


# On the way from the door, or from the rail to the strap.
func _come(visitor_id: StringName, delta: float) -> void:
	var figure := _figures[visitor_id]
	var offset := Vector3.ZERO
	if _coming.has(visitor_id):
		_coming[visitor_id] -= delta
		figure.visible = _coming[visitor_id] < COMES_SECONDS
		offset = COMES_FROM * smoothstep(0.0, 1.0, clampf(_coming[visitor_id] / COMES_SECONDS, 0.0, 1.0))
		if _coming[visitor_id] <= 0.0:
			_coming.erase(visitor_id)
	var over := float(_places[visitor_id])
	if _moves.has(visitor_id):
		_moves[visitor_id] -= delta
		over = 1.0 - clampf(_moves[visitor_id] / MOVES_SECONDS, 0.0, 1.0)
		if _moves[visitor_id] <= 0.0:
			_moves.erase(visitor_id)
	if figure is StepFigure:
		_stand(figure as StepFigure, over, offset)
	else:
		var spot := SPOTS[0].lerp(SPOTS[1], smoothstep(0.0, 1.0, over)) + offset
		figure.position = Vector3(spot.x, figure.position.y, spot.z)
		figure.rotation.y = atan2(FACING.x - spot.x, FACING.z - spot.z)


# What each hand on the strap holds of it, the left first; none with nobody there. One
# who falls lets go; one gone only once nobody looks still has it, or it would tell.
func _hands_on_the_strap() -> Array[Vector3]:
	var hands: Array[Vector3] = []
	for figure: Node3D in _figures.values() + _lost.keys():
		var body := figure as StepFigure
		if body == null or not body.visible or body.over < TAKES_STRAP or _lost.get(figure, LETS_GO) >= 0.0 or not hands.is_empty():
			continue
		hands.append(body.holds[0])
		if body.grips(1) and body.over >= 1.0:
			hands.append(body.holds[1])
	return hands


func _clear() -> void:
	for figure: Node3D in _figures.values() + _lost.keys():
		figure.queue_free()
	_figures.clear()
	_lost.clear()
	_places.clear()
	_coming.clear()
	_moves.clear()
	_shown.clear()


func _in_view(figure: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var points: Array[Vector3] = [Vector3.ZERO]
	if figure is StepFigure:
		points = (figure as StepFigure).ends()
	else:
		var half := ((figure as MeshInstance3D).mesh as QuadMesh).size * 0.5
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			points.append(Vector3(corner.x * half.x, corner.y * half.y, 0.0))
	for point: Vector3 in points:
		if camera.is_position_in_frustum(figure.global_transform * point):
			return true
	return false


func _body(body: BodyDef, place: int) -> StepFigure:
	var figure := StepFigure.of(body)
	figure.looks_at = FACING
	_stand(figure, float(place), Vector3.ZERO)
	return figure


# On the step, this far over from the rail to the strap, and this far from there: the
# hands go along with them. The left hand goes first, and takes the strap by the rail.
func _stand(figure: StepFigure, over: float, offset: Vector3) -> void:
	figure.over = over
	var share := smoothstep(0.0, 1.0, over)
	var way := CHEST[0].normalized().slerp(CHEST[1].normalized(), share)
	figure.position = FEET[0].lerp(FEET[1], share) + offset
	# The models face -Z.
	figure.rotation.y = atan2(-way.x, -way.z)
	figure.hangs_out = lerpf(HANGS_OUT[0], HANGS_OUT[1], smoothstep(TAKES_STRAP, 1.0, over))
	for side: int in 2:
		var from: Vector3 = HOLDS[0][side]
		var to: Vector3 = HOLDS[1][side]
		to.y *= figure.tall / TALL
		var gone := smoothstep(TAKES_STRAP, 1.0, over)
		if side == 0:
			from = from.lerp(_strap.top(), smoothstep(0.0, TAKES_STRAP, over))
		figure.holds[side] = from.lerp(to, gone) + offset


func _portrait(visitor_id: StringName, spot: Vector3) -> MeshInstance3D:
	var def := Game.content.visitor(visitor_id) if Game.content != null else null
	if def == null or def.portrait == null or def.portrait.texture == null:
		return null
	var size := Vector2(def.portrait.texture.get_size()) * Portrait.PIXEL_SIZE
	var mesh := QuadMesh.new()
	mesh.size = size
	var figure := MeshInstance3D.new()
	figure.mesh = mesh
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.material_override = Stage.panel_material(def.portrait.texture, NIGHT, null)
	figure.position = spot + Vector3(0.0, size.y * 0.5, 0.0)
	var toward := FACING - spot
	figure.rotation.y = atan2(toward.x, toward.z)
	return figure


# The board they stand on, hung over the wheel from the wall by two irons, and the rail.
func _build_step() -> void:
	var step := Node3D.new()
	step.name = "Step"
	add_child(step)
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = preload("res://assets/graphics/cabin/surface_wood.png")
	wood.albedo_color = Color(0.42, 0.34, 0.28)
	wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wood.uv1_triplanar = true
	wood.roughness = 1.0
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.13, 0.12, 0.12)
	iron.roughness = 0.8
	var plank := BoxMesh.new()
	plank.size = Vector3(BOARD.size.x * 0.48, BOARD.size.y, BOARD.size.z)
	for side: float in [0.25, 0.75]:
		_part(step, plank, wood, Transform3D(Basis.IDENTITY, BOARD.position + BOARD.size * Vector3(side, 0.5, 0.5)))
	_strap = StepStrap.on(STRAP_FROM, RAIL_RADIUS)
	_strap.layers = Exterior.SHELL_LAYER
	step.add_child(_strap)
	WorldView.cover_accent(_strap)
	_bar(step, RAIL_FROM, RAIL_TO, iron)
	var outer := BOARD.end.x + RAIL_RADIUS
	for z: float in [BOARD.position.z + 0.08, BOARD.end.z - 0.08]:
		var top := RAIL_FROM.y - 0.35
		_bar(step, Vector3(WALL, top, z), Vector3(outer, top - 0.06, z), iron)
		_bar(step, Vector3(outer, top - 0.06, z), Vector3(outer, BOARD.position.y, z), iron)
		_bar(step, Vector3(outer, BOARD.position.y, z), Vector3(BOARD.position.x, BOARD.position.y, z), iron)
	for z: float in [RAIL_FROM.z, RAIL_TO.z]:
		_bar(step, Vector3(WALL - 0.02, RAIL_FROM.y, z), Vector3(RAIL_FROM.x, RAIL_FROM.y, z), iron)


func _bar(step: Node3D, from: Vector3, to: Vector3, iron: Material) -> void:
	var bar := CylinderMesh.new()
	bar.top_radius = RAIL_RADIUS
	bar.bottom_radius = RAIL_RADIUS
	bar.height = from.distance_to(to)
	bar.radial_segments = 6
	bar.rings = 0
	_part(step, bar, iron, Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5))


func _part(step: Node3D, mesh: Mesh, material: Material, at: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.layers = Exterior.SHELL_LAYER
	part.transform = at
	step.add_child(part)
	WorldView.cover_accent(part)
