# The siege's crowd at a stop (card #49; docs/brainstorm.md, "A Feira: o cerco"):
# at a stop in 3D (card #184), the visitors' own bodies on the ground, dark but for
# the named ones; on a painting, dark figures cut from the portraits they already
# have, swaying in front of the painting, and the named visitors the core says
# are waiting (RunRules.crowd) standing among them, lit like the step's riders,
# where the player aims to call one to the door. No new art: the brainstorm's
# Proposta of 19/12.
# It lives in the painting's own space (StopView.Painting), so it rides in and
# away with the painting: riding off, the crowd stays behind.
# Decoration (docs/arquitetura.md, section 6): where each figure stands and how
# it sways come from a generator of the screen's own, never the run's.
# At a stop in 3D a few dark ones also stand on the carriage's other side (card
# #229), for whoever looks through the left window: nobody named is among them.
# Left out on purpose: the hands of the painted ones, and the crowd
# pressing on the carriage's sides, which the windows' people stand for
# (game/carriage/window_crowd.gd).
class_name Crowd
extends Node3D

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
## How many dark figures stand in front of the painting.
const SILHOUETTES := 14
## The bone, in some bodies, of a thing that stands by the hand of who sits (the
## gravedigger's shovel, card #198). On their feet nobody holds it: it is put away.
const LEANT := &"leant"
## Where they stand across the painting, as shares of its width: all of it but
## its very edges, and the named ones in its middle, where the window looks.
const SPREAD := 0.3
const NAMED_SPREAD := 0.08
# More than this stand in two rows, one in the other's gaps: any wider, and the
# bodies at the glass would hide the ends (WindowCrowd.EYES). The second stands
# behind, for the first already hides what lies on the ground.
const NAMED_ROW := 4
const ROW_GAP := 0.45
const PAINTED_ROW_GAP := 0.015
# The dark ones in the middle, behind both rows.
const DARK_BEHIND := 0.8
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
# At a stop in 3D (card #184) the crowd is the visitors' own bodies,
# on the ground; the flat figures stay unseen, for the aim. [body, figure].
var _solid := false
var _bodies: Array[Array] = []
var _on_the_left: Array[Node3D] = []

const BODY_SCALE := 1.2
## The dark ones on the carriage's left, from where the painting is turned about (x, z).
const LEFT_SIDE: Array[Vector2] = [Vector2(-3.3, -1.9), Vector2(-4.3, -0.5), Vector2(-3.6, 0.5), Vector2(-4.9, 1.3), Vector2(-3.7, 2.3)]
## The flat figure the aim meets, over a body: its size, for a body 1.45 m tall.
const BODY_AIM := Vector2(0.85, 1.75)


## The painting's first layer, the depth its finds hang at, its fog, and whether
## the stop is in 3D.
func _init(layer: StageLayerDef, plane: float, fog: StageDef, solid := false) -> void:
	name = "Crowd"
	_layer = layer
	_plane = plane
	_fog = fog
	_solid = solid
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
		if _solid:
			_embody(figure)
	if _solid:
		_stand_on_the_left()


func _process(delta: float) -> void:
	_time += delta
	for figure: Node3D in _rest:
		var phase: float = _phases[figure]
		figure.position = _rest[figure] + Vector3(sin(_time * SWAY_RATE * TAU + phase) * SWAY, absf(sin(_time * SWAY_RATE * 2.0 * TAU + phase)) * SWAY * 0.5, 0.0)
	for entry: Array in _bodies:
		var figure: Node3D = entry[1]
		(entry[0] as Node3D).position.x = figure.position.x
		(entry[0] as Node3D).rotation.z = 0.05 * sin(_time * SWAY_RATE * TAU + float(_phases[figure]))
	for index: int in _on_the_left.size():
		_on_the_left[index].rotation.z = 0.05 * sin(_time * SWAY_RATE * TAU + index * 1.9)


# Puts this figure in the flesh. The dark ones stay as they are when the named
# ones change: remade in the frame they were made, their pose had no body to go to.
func _embody(figure: MeshInstance3D) -> void:
	figure.layers = 0
	(figure.mesh as QuadMesh).size = BODY_AIM
	_rest[figure].y = Stage.GROUND_HEIGHT + BODY_AIM.y * 0.5
	figure.position = _rest[figure]
	var index := _dark.find(figure)
	var def: VisitorDef = null
	if index >= 0:
		var ids := Game.content.visitors().filter(func(other: VisitorDef) -> bool: return other.body != null)
		def = ids[index % ids.size()] if not ids.is_empty() else null
	else:
		def = Game.content.visitor(_figures.find_key(figure))
	if def == null or def.body == null:
		return
	var material := StandardMaterial3D.new()
	var body := body_in(def.body, material, Color(0.1, 0.1, 0.1) if index >= 0 else Color.WHITE)
	# A few of the dark ones reach for the carriage; the rest let their arms hang.
	pose_arms(body, index if index >= 0 else 1, index >= 0 and index % 4 == 2)
	# The dark ones stand about the named, some nearer the carriage.
	var nearer := 0.35 + 1.5 * absf(sin(index * 2.4)) if index >= 0 else 0.0
	# Never before the named ones, whom the player has to see and aim at.
	if index >= 0 and absf(_rest[figure].x) < 2.4:
		nearer = -DARK_BEHIND
	body.position = Vector3(_rest[figure].x, Stage.GROUND_HEIGHT, _rest[figure].z + nearer)
	body.rotation.y = PI + 0.35 * sin(index * 3.7)
	# The named ones all as tall as the aim (BODY_AIM).
	body.scale = Vector3.ONE * BODY_SCALE * (1.0 + 0.12 * sin(index * 5.1) if index >= 0 else 1.0)
	add_child(body)
	_bodies.append([body, figure, material])


func _stand_on_the_left() -> void:
	var defs := Game.content.visitors().filter(func(def: VisitorDef) -> bool: return def.body != null)
	for index: int in LEFT_SIDE.size() if not defs.is_empty() else 0:
		var def: VisitorDef = defs[(index * 2 + 1) % defs.size()]
		var body := body_in(def.body, StandardMaterial3D.new(), Color(0.1, 0.1, 0.1))
		pose_arms(body, index, index % 2 == 0)
		var place := LEFT_SIDE[index]
		# The painting's own turn taken back, for these are placed by the carriage.
		var back := Basis(Vector3.UP, -StopView.BEARING)
		body.position = back * Vector3(place.x, Stage.GROUND_HEIGHT, place.y)
		# To the carriage; the models face -Z.
		body.rotation.y = -StopView.BEARING - PI * 0.5 + 0.3 * sin(index * 3.7)
		body.scale = Vector3.ONE * BODY_SCALE * (1.0 + 0.1 * sin(index * 5.1))
		body.name = "Left%d" % index
		add_child(body)
		_on_the_left.append(body)


## A visitor's body dressed in this material, tinted.
static func body_in(def: BodyDef, material: StandardMaterial3D, tint: Color) -> Node3D:
	var body := def.model.instantiate() as Node3D
	material.albedo_texture = def.albedo
	material.albedo_color = tint
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.layers = RefugeCamp.LAYERS
		# Keeps the red of what stands behind off them, in the pose they have.
		var cover := WorldView.cover_accent(mesh)
		cover.skin = mesh.skin
		if mesh.skin != null:
			cover.skeleton = cover.get_path_to(mesh.get_node(mesh.skeleton))
	return body


## The models stand with their arms half open, to be painted: brings them down,
## holds them out ahead, or up with the hands against a glass. `variant` makes no two hang alike.
static func pose_arms(body: Node3D, variant: int, reaching := false, pressing := false) -> void:
	var found := body.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var bones := found[0] as Skeleton3D
	# Out of the tree a skeleton answers with its old pose, and drops the new one.
	if not bones.is_inside_tree():
		# A return at the gate can unload the crowd before the deferred pose.
		var pending: WeakRef = weakref(body)
		var on_entry := func() -> void:
			var rider := pending.get_ref() as Node3D
			if rider != null:
				pose_arms(rider, variant, reaching, pressing)
		bones.tree_entered.connect(on_entry, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return
	# Nor what a hand held, with the hands busy.
	for thing: StringName in [LEANT, SeatedRider.HELD] if reaching or pressing else [LEANT]:
		var bone := bones.find_bone(thing)
		if bone >= 0:
			bones.set_bone_pose_scale(bone, Vector3.ONE * 0.001)
	for side: String in ["L", "R"]:
		var out := -1.0 if side == "L" else 1.0
		var loose := 0.08 * sin(variant * 2.3 + out)
		var upper := Vector3(out * 0.12, -1.0, -0.05 - loose)
		var lower := Vector3(out * -0.02, -1.0, -0.2 - loose)
		if reaching:
			upper = Vector3(out * 0.2, -0.35 + loose, -1.0)
			lower = Vector3(out * -0.05, 0.12 + loose * 2.0, -1.0)
		if pressing:
			upper = Vector3(out * 0.45, 0.05 + loose, -1.0)
			lower = Vector3(out * 0.12, 1.0, -0.3 + loose)
		_aim_bone(bones, "upperarm." + side, "forearm." + side, upper)
		_aim_bone(bones, "forearm." + side, "hand." + side, lower)


# Turns a bone so its next one lies that way, in the model's space (it faces -Z).
static func _aim_bone(bones: Skeleton3D, bone: String, next: String, way: Vector3) -> void:
	var at := bones.find_bone(bone)
	var end := bones.find_bone(next)
	if at < 0 or end < 0:
		return
	var here := bones.get_bone_global_pose(at)
	var now := (bones.get_bone_global_pose(end).origin - here.origin).normalized()
	var turned := Basis(Quaternion(now, way.normalized())) * here.basis
	var parent := bones.get_bone_parent(at)
	var above := bones.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	bones.set_bone_pose_rotation(at, (above.inverse() * turned).get_rotation_quaternion())


## How tall the named ones stand on the ground, for the periscope to look down to,
## or 0 on a painting, where they stand in its first look.
func tall() -> float:
	return BODY_AIM.y if _solid else 0.0


## Shows these named visitors among the crowd, in this order, and only them.
func show_named(ids: Array[StringName]) -> void:
	if ids == _named:
		return
	for entry: Array in _bodies.filter(func(known: Array) -> bool: return known[1] not in _dark):
		(entry[0] as Node3D).queue_free()
		_bodies.erase(entry)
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
		var place := named_place(index, _named.size(), _solid)
		var figure := _figure(def.portrait.texture, place.x, _plane + NAMED_GAP + place.y)
		figure.name = String(_named[index]).replace(".", "_")
		_figures[_named[index]] = figure
		_place(figure, index * 1.7)
		if _solid:
			_embody(figure)
	light(_light)


## Where this one of so many named stands: the share of the painting's width, and
## the metres nearer than the front row, below zero for the second.
static func named_place(index: int, count: int, solid: bool) -> Vector2:
	var nearer := 0.0
	if count > NAMED_ROW and index % 2 == 1:
		nearer = -ROW_GAP if solid else -PAINTED_ROW_GAP
	return Vector2(lerpf(-NAMED_SPREAD, NAMED_SPREAD, (index + 0.5) / count), nearer)


## The named visitor this ray meets, or &"" when it meets none of them. They stand
## side by side and their boxes overlap: of the ones met, the one whose middle the
## ray passes nearest.
func named_at(origin: Vector3, direction: Vector3) -> StringName:
	var nearest := INF
	var hit: StringName = &""
	for id: StringName in _figures:
		var figure := _figures[id]
		var distance := distance_to(figure, origin, direction)
		if distance == INF:
			continue
		var off := absf(figure.to_local(origin + direction * distance).x)
		if off < nearest:
			nearest = off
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
	for entry: Array in _bodies:
		if _figures.find_key(entry[1]) != null:
			(entry[2] as StandardMaterial3D).albedo_color = Color.WHITE * (AIMED_SHADE * 1.4 if entry[1] == _figures.get(_aimed) else 1.0)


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
