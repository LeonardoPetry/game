# The siege's crowd on the stop's painting (card #49; docs/brainstorm.md, "A
# Feira: o cerco"): dark figures cut from the portraits the visitors already
# have, swaying in front of the painting, and the named visitors the core says
# are waiting (RunRules.crowd) standing among them, lit like the step's riders,
# where the player aims to call one to the door. No new art: the brainstorm's
# Proposta of 19/12.
# It lives in the painting's own space (StopView.Painting), so it rides in and
# away with the painting: riding off, the crowd stays behind.
# Decoration (docs/arquitetura.md, section 6): where each figure stands and how
# it sways come from a generator of the screen's own, never the run's.
# Left out on purpose: hands, which need art of their own, and the crowd
# pressing on the carriage's sides, which the window's faces stand for
# (game/carriage/window_crowd.gd).
class_name Crowd
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
## How many dark figures stand in front of the painting.
const SILHOUETTES := 14
## Where they stand across the painting, as shares of its width: all of it but
## its very edges, and the named ones in its middle, where the window looks.
const SPREAD := 0.3
const NAMED_SPREAD := 0.08
## How much bigger than at the door they stand, for the painting's scale (7 m
## tall at 8 m in the Feira): at the door's size they were specks.
const FIGURE_SCALE := 1.8
## How high over the ground the middle of each figure stands: just under the
## periscope's eye (4.1 m), whose narrow lens (20 degrees) would miss them lower
## on a near painting, and still in the window's wider view from 2.2 m. Seen in
## the game on 19/12: standing at the painting's foot, the crowd was under the
## periscope's eyepiece.
const STAND_HEIGHT := 3.8
## Metres in front of the painting: the dark ones, then the named ones nearer.
const SILHOUETTE_GAP := 0.03
const NAMED_GAP := 0.06
## The light on them, against the painting's: the dark ones nearly black, the
## one aimed at brighter than the rest.
const SILHOUETTE_SHADE := 0.12
const AIMED_SHADE := 1.6
## How they sway, in metres and in turns a second.
const SWAY := 0.04
const SWAY_RATE := 0.7
## The screen's generator for where they stand: the same crowd every time.
const LAYOUT_SEED := 49

var _layer: StageLayerDef
var _plane: float
var _fog: StageDef
var _named: Array[StringName] = []
var _figures: Dictionary[StringName, MeshInstance3D] = {}
var _dark: Array[MeshInstance3D] = []
var _rest: Dictionary[Node3D, Vector3] = {}
var _phases: Dictionary[Node3D, float] = {}
var _time := 0.0
var _light := Color.WHITE
var _aimed: StringName = &""


## The painting's first layer, the depth its finds hang at, and its fog.
func _init(layer: StageLayerDef, plane: float, fog: StageDef) -> void:
	name = "Crowd"
	_layer = layer
	_plane = plane
	_fog = fog
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	var textures := portraits()
	if textures.is_empty():
		return
	for index: int in SILHOUETTES:
		var share := lerpf(-SPREAD, SPREAD, (index + rng.randf()) / SILHOUETTES)
		var figure := _figure(textures[rng.randi_range(0, textures.size() - 1)], share, _plane + SILHOUETTE_GAP)
		figure.name = "Dark%d" % index
		_dark.append(figure)
		_place(figure, rng.randf() * TAU)


func _process(delta: float) -> void:
	_time += delta
	for figure: Node3D in _rest:
		var phase: float = _phases[figure]
		figure.position = _rest[figure] + Vector3(sin(_time * SWAY_RATE * TAU + phase) * SWAY, absf(sin(_time * SWAY_RATE * 2.0 * TAU + phase)) * SWAY * 0.5, 0.0)


## Shows these named visitors among the crowd, in this order, and only them.
func show_named(ids: Array[StringName]) -> void:
	if ids == _named:
		return
	# Out of the tree at once: a new figure for the same visitor takes its name.
	for figure: MeshInstance3D in _figures.values():
		_rest.erase(figure)
		_phases.erase(figure)
		remove_child(figure)
		figure.queue_free()
	_figures.clear()
	_named = ids.duplicate()
	for index: int in _named.size():
		var def := Game.content.visitor(_named[index]) if Game.content != null else null
		if def == null or def.portrait == null or def.portrait.texture == null:
			continue
		var share := lerpf(-NAMED_SPREAD, NAMED_SPREAD, (index + 0.5) / _named.size())
		var figure := _figure(def.portrait.texture, share, _plane + NAMED_GAP)
		figure.name = String(_named[index]).replace(".", "_")
		_figures[_named[index]] = figure
		_place(figure, index * 1.7)
	light(_light)


## The named visitor this ray meets first, or &"" when it meets none of them.
func named_at(origin: Vector3, direction: Vector3) -> StringName:
	var nearest := INF
	var hit: StringName = &""
	for id: StringName in _figures:
		var distance := distance_to(_figures[id], origin, direction)
		if distance < nearest:
			nearest = distance
			hit = id
	return hit


## How far along this ray a figure stands, or INF when the ray misses it.
static func distance_to(figure: MeshInstance3D, origin: Vector3, direction: Vector3) -> float:
	var into := figure.global_transform.affine_inverse()
	var from := into * origin
	var along := into.basis * direction
	if absf(along.z) < 0.000001:
		return INF
	var distance := -from.z / along.z
	var point := from + along * distance
	var size := (figure.mesh as QuadMesh).size * 0.5
	return distance if distance > 0.0 and absf(point.x) <= size.x and absf(point.y) <= size.y else INF


## The one the player aims at, lit brighter; &"" for none.
func aim(visitor_id: StringName) -> void:
	if visitor_id != _aimed:
		_aimed = visitor_id
		light(_light)


## The painting's light now: the night, the lantern and the lightning.
func light(color: Color) -> void:
	_light = color
	for figure: MeshInstance3D in _dark:
		_tint(figure, color * SILHOUETTE_SHADE)
	for id: StringName in _figures:
		_tint(_figures[id], color * (AIMED_SHADE if id == _aimed else 1.0))


## How whole the painting is, as it rides in or away (StopView.presence_at).
func presence(share: float) -> void:
	for figure: MeshInstance3D in _dark + _figures.values():
		(figure.material_override as ShaderMaterial).set_shader_parameter(&"presence", share)


func _figure(texture: Texture2D, share: float, depth: float) -> MeshInstance3D:
	var size := Vector2(texture.get_size()) * Portrait.PIXEL_SIZE * FIGURE_SCALE
	var mesh := QuadMesh.new()
	mesh.size = size
	var figure := MeshInstance3D.new()
	figure.mesh = mesh
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.material_override = Stage.panel_material(texture, _light, _fog)
	var width := StopView.Painting.size_of(_layer).x
	figure.position = Vector3(share * width, Stage.GROUND_HEIGHT + STAND_HEIGHT, depth)
	return figure


func _place(figure: MeshInstance3D, phase: float) -> void:
	_rest[figure] = figure.position
	_phases[figure] = phase
	add_child(figure)


func _tint(figure: MeshInstance3D, color: Color) -> void:
	(figure.material_override as ShaderMaterial).set_shader_parameter(&"tint", Color(color, 1.0))


## Every portrait of the catalog, in id order: the crowd wears their shapes, on
## the painting and at the window (game/carriage/window_crowd.gd).
static func portraits() -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	if Game.content == null:
		return textures
	for def: VisitorDef in Game.content.visitors():
		if def.portrait != null and def.portrait.texture != null:
			textures.append(def.portrait.texture)
	return textures
