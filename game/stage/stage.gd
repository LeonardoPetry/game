# The stage outside the carriage (card #48; docs/brainstorm.md, "Como a imagem
# final é montada"; docs/arquitetura.md, section 7): the region's painted
# layers stand as flat panels beside the road, on both sides, each at its
# distance, and the fog hides where they begin and end. The door is at the back
# of the carriage and it rides away from it (decided by Leonardo on 16/12): the
# side windows show the layers passing, the gap shows the road left behind.
# The sky is one ring round it all (stage_sky.gdshader, cards #131 and #141).
#
# It only shows what the core decided: the stage of the region the carriage is
# in, or the refuge's (card #127), where the run begins and the carriage only
# stands: with nothing there, the windows looked as if the game had not loaded.
# The ride is only on the screen (decided by Leonardo on 16/12): the core
# puts the carriage at the end of a road the moment it is taken, and the stage
# then rides for RIDE_SECONDS; a road taken mid-ride carries on at the speed of
# the ride under way. Until the flow controller (docs/arquitetura.md, section
# 7) owns the road step, the stage starts the ride itself. The carriage stays
# where it is and the panels slide past it, so nothing inside the cabin moves.
#
# The ground is painted earth, repeated, that slides with the panels. Beside a
# stop it takes the tone of the stop's own earth (stage_ground.gdshader, #119).
#
# Each panel draws its own fog (stage_panel.gdshader) instead of the
# environment's: the cabin shares the environment, and its fog would fall on
# the walls a metre away too.
#
# The view of a stop (game/stop/stop_view.gd, #55) stands among these panels: it
# listens to `moved`, follows the same ride, asks for the near layers to make
# room and lights the stage with its lightning.
#
# Left out on purpose: the state of being on a road (the door knocking on a
# road will need it in the core; the oil, #57, burns as the road is taken), the
# carriage's sway on the road, the door's lightning lighting the stage, and the
# red accent of the layers' lanterns and moon (the marking needs a mask per
# layer, section 9).
# PROTOTYPE (card #184): F9 goes round three looks of the road: the painted one,
# the same with a darker night and closer fog, and the road in 3D (road_view.gd).
extends Node3D

## The carriage moved to another place, and the ride to it, if any, has started.
signal moved
## PROTOTYPE (#184): the stage was put up again, in 3D or painted.
signal dressed

const PanelShader := preload("res://game/stage/stage_panel.gdshader")
const SkyShader := preload("res://game/stage/stage_sky.gdshader")
const RoadView := preload("res://game/stage/road_view.gd")
const GroundShader := preload("res://game/stage/stage_ground.gdshader")
## How long the carriage rides each time it moves, in seconds.
const RIDE_SECONDS := 8.0
## Metres per second at full speed, and how long the ride takes to reach it and
## to stop again.
const TOP_SPEED := 3.0
const EASE_SECONDS := 2.0
## Where the ground is, under the cabin's floor (the carriage stands on wheels).
const GROUND_HEIGHT := -0.9
## How far from the road the sky hangs, as a share of the fog's end: past
## every layer, which the catalog keeps inside the fog. The ground reaches the
## sky, and the fog dome is twice as far.
const SKY_PAST_FOG := 1.5
## The mean of every ground texture, in linear light: the art pipeline evens them
## out to it (tools/art_pipeline/ground.py).
const EARTH_MEAN := 0.2
## What stands outside when the catalog has no stage for the place: the night of
## the cabin's blockout.
const BARE_NIGHT := Color(0.13, 0.13, 0.15)
const BARE_DOME_RADIUS := 30.0
## How tall the sky is: twice the tangent of this angle times its distance,
## from the ground up, so its top ends near 60° above the eye. A side window
## shows about 20° above it (its top edge 0.35 m over the eye, 1 m away), so the
## sky's edge never shows, with room left for a taller window.
const SKY_HALF_ANGLE := deg_to_rad(40.0)
## How much brighter the lightning makes the stage at its strongest.
const FLASH_GAIN := 1.2

## How long a ride takes now: the trial stretch (card #153) makes the road longer and
## puts this back as it goes.
static var ride_seconds := RIDE_SECONDS

## How far the carriage has ridden since the stage was set up, in metres.
var traveled := 0.0
var riding: bool:
	get:
		return _ride_elapsed < ride_seconds

var _stage: StageDef
var _place := [&"", &""]
var _ride_elapsed := ride_seconds
# Each row of panels and what it needs to slide: [row, panel width, shift, side].
var _rows: Array[Array] = []
# Every material outside and its colour with no lightning: [material, tint].
var _tints: Array[Array] = []
# The rows on the side of the stops: [distance from the road, material].
var _right_rows: Array[Array] = []
var _ground_material: ShaderMaterial

enum Look { PAINTED, DARK, ROAD }
## How much of the paintings' light is left at night, in the darker looks.
const NIGHT_DIM := Color(0.42, 0.4, 0.4)
const SKY_DIM := Color(0.85, 0.82, 0.8)
const FAR_DIM := Color(0.2, 0.18, 0.17)
const HORIZON := Color("#4A362C")
## ESTRADA=0 in the environment starts in the painted one, as the tests of main expect.
static var look := (Look.PAINTED if OS.get_environment("ESTRADA") == "0" else Look.ROAD)
var _road: RoadView
var _camp_fog: Array = []


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_place = _place_now()
	_show(_stage_of(_place[0]))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F9:
		look = ((look + 1) % Look.size()) as Look
		var gone := traveled
		_show(_stage)
		traveled = gone
		_slide()
		get_window().title = "Estrada: %s" % ["pintada (hoje)", "A: noite e névoa", "A+B: em 3D"][look]


func _process(delta: float) -> void:
	if not riding:
		return
	_ride_elapsed += delta
	traveled += ride_speed(_ride_elapsed) * delta
	_slide()


## Where along the road panel `index` of a row of `count` panels stands, as the
## z of its middle, after the carriage has ridden `traveled` metres. The row is
## centred on the carriage and wraps: a panel that passes behind the door comes
## back at the far end of the row, past the fog.
static func panel_offset(index: int, count: int, width: float, traveled: float) -> float:
	var span := count * width
	return fposmod((index + 0.5) * width - traveled + span * 0.5, span) - span * 0.5


## How far a ride has gone `elapsed` seconds into it, in metres: the area under
## ride_speed.
static func ridden(elapsed: float) -> float:
	var at := clampf(elapsed, 0.0, ride_seconds)
	if at > ride_seconds * 0.5:
		return TOP_SPEED * (ride_seconds - EASE_SECONDS) - ridden(ride_seconds - at)
	var eased := minf(at / EASE_SECONDS, 1.0)
	return TOP_SPEED * (EASE_SECONDS * (pow(eased, 3.0) - pow(eased, 4.0) * 0.5) + maxf(at - EASE_SECONDS, 0.0))


## How far the ride under way still goes, in metres; 0 when the carriage stands.
func ride_left() -> float:
	return ridden(ride_seconds) - ridden(_ride_elapsed)


## Thins out the layers that stand nearer than `reach` metres on the right of
## the road, where the view of a stop needs the room. 1 is the whole layer.
func make_room(reach: float, presence: float) -> void:
	for entry: Array in _right_rows:
		(entry[1] as ShaderMaterial).set_shader_parameter(&"presence", presence if entry[0] < reach else 1.0)


## The clear ground of the stops in 3D, for the road's things to leave free.
func keep_clear(circles: Array[Array]) -> void:
	if _road != null:
		_road.keep_clear(circles)


## Whether the road is in 3D now, and so its stops.
func in_3d() -> bool:
	return _road != null


## Gives the ground the tone of the stops' earth along their paintings, two at
## most: the ends of each (x and z of one, then of the other), its tone in linear
## light and how much of it stands there. None is the region's own ground.
func earth_of_stops(ends: PackedVector4Array, tones: PackedVector3Array, presences: PackedFloat32Array) -> void:
	if _ground_material != null:
		tone_earth(_ground_material, ends, tones, presences)


static func tone_earth(material: ShaderMaterial, ends: PackedVector4Array, tones: PackedVector3Array, presences: PackedFloat32Array) -> void:
	# Filled up to the shader's two in place: the callers make them for this.
	ends.resize(2)
	tones.resize(2)
	presences.resize(2)
	material.set_shader_parameter(&"stop_ends", ends)
	material.set_shader_parameter(&"stop_tones", tones)
	material.set_shader_parameter(&"stop_presences", presences)


## Lights everything outside with this much lightning, from 0 to 1.
func light_up(flash: float) -> void:
	if _road != null:
		_road.light_up(flash)
	for entry: Array in _tints:
		(entry[0] as ShaderMaterial).set_shader_parameter(&"tint", flashed(entry[1], flash))


## A colour outside with this much lightning on it, from 0 to 1.
static func flashed(color: Color, flash: float) -> Color:
	return color * (1.0 + FLASH_GAIN * flash)


## How fast the carriage rides now, from 0 (halted) to 1 (TOP_SPEED).
func pace() -> float:
	return ride_speed(_ride_elapsed) / TOP_SPEED


## How fast the carriage rides `elapsed` seconds into a ride: it eases in, keeps
## TOP_SPEED and eases out, so the stage never jerks.
static func ride_speed(elapsed: float) -> float:
	if elapsed <= 0.0 or elapsed >= ride_seconds:
		return 0.0
	var ease_in := smoothstep(0.0, EASE_SECONDS, elapsed)
	var ease_out := smoothstep(0.0, EASE_SECONDS, ride_seconds - elapsed)
	return TOP_SPEED * minf(ease_in, ease_out)


func _refresh() -> void:
	var place := _place_now()
	if place == _place:
		return
	var region_changed: bool = place[0] != _place[0]
	_place = place
	if region_changed:
		_show(_stage_of(place[0]))
	if _stage == null or place[0] == &"":
		_ride_elapsed = ride_seconds
	elif riding:
		# The point of a fresh ride with the speed of this one: cruising, or the
		# mirror of the easing out on the easing in.
		_ride_elapsed = minf(minf(_ride_elapsed, ride_seconds - _ride_elapsed), EASE_SECONDS)
	else:
		_ride_elapsed = 0.0
	moved.emit()


func _place_now() -> Array:
	if Game.rules == null:
		return [&"", &""]
	return [Game.rules.current_region(), Game.rules.carriage_node()]


func _stage_of(region_id: StringName) -> StageDef:
	if Game.content == null:
		return null
	if region_id == &"":
		return Game.content.refuge_stage()
	var region := Game.content.region(region_id)
	return region.stage if region != null else null


func _show(stage: StageDef) -> void:
	_stage = stage
	_road = null
	_rows.clear()
	_tints.clear()
	_right_rows.clear()
	_ground_material = null
	traveled = 0.0
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if stage == null:
		_add(_dome(BARE_DOME_RADIUS, _material(null, BARE_NIGHT, null)), "FogDome")
		dressed.emit()
		return
	var sky_distance := stage.fog_end * SKY_PAST_FOG
	_add(_dome(sky_distance * 2.0, _material(null, stage.fog_color, null)), "FogDome")
	_add(_ground(stage, sky_distance), "Ground")
	_add(_sky(stage, sky_distance), "Sky")
	for index: int in stage.layers.size():
		var layer := stage.layers[index]
		var material := _material(layer.texture, Color.WHITE, stage)
		# The right side has a material of its own, for a stop to thin out.
		var right := _material(layer.texture, Color.WHITE, stage)
		_right_rows.append([layer.distance, right])
		# The far side is shifted by half a panel, so the two sides do not
		# mirror each other.
		_add_row(stage, layer, material, -1.0, 0.0, "Layer%dLeft" % index)
		_add_row(stage, layer, right, 1.0, 0.5, "Layer%dRight" % index)
	_dress(stage)
	_slide()
	dressed.emit()


# The looks of the prototype, over the stage as it is today.
func _dress(stage: StageDef) -> void:
	_fog_outside.call_deferred()
	if look == Look.PAINTED or _place[0] == &"":
		return
	for entry: Array in _tints:
		var material: ShaderMaterial = entry[0]
		entry[1] = (entry[1] as Color) * NIGHT_DIM
		material.set_shader_parameter(&"tint", entry[1])
		material.set_shader_parameter(&"fog_color", RoadView.FOG)
		material.set_shader_parameter(&"fog_begin", 3.0)
		material.set_shader_parameter(&"fog_end", stage.fog_end * 0.9)
	# The sky keeps a faint glow at its foot, and what is far stands dark on it.
	_retint((get_node("Sky") as MeshInstance3D).material_override as ShaderMaterial, SKY_DIM, HORIZON)
	for index: int in stage.layers.size():
		if stage.layers[index].distance < 30.0:
			continue
		for side: String in ["Left", "Right"]:
			for panel: Node in get_node("Layer%d%s" % [index, side]).get_children():
				_retint((panel as MeshInstance3D).material_override as ShaderMaterial, FAR_DIM, HORIZON)
				((panel as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"fog_end", 170.0)
	_retint((get_node("FogDome") as MeshInstance3D).material_override as ShaderMaterial, HORIZON, HORIZON)
	if look != Look.ROAD:
		return
	# Only what is past the road's 3D stays painted.
	(get_node("Ground") as Node3D).visible = false
	for index: int in stage.layers.size():
		if stage.layers[index].distance < 30.0:
			(get_node("Layer%dLeft" % index) as Node3D).visible = false
			(get_node("Layer%dRight" % index) as Node3D).visible = false
	_road = RoadView.new()
	_road.name = "RoadView"
	_road.position.y = GROUND_HEIGHT
	add_child(_road)


func _retint(material: ShaderMaterial, tint: Color, fog: Color) -> void:
	for entry: Array in _tints:
		if entry[0] == material:
			entry[1] = tint
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"fog_color", fog)


# The fog on what is 3D is the environment's, which the camp dresses for itself:
# its own is put back at the refuge.
func _fog_outside() -> void:
	var holder := get_node_or_null("../WorldEnvironment") as WorldEnvironment
	if holder == null:
		return
	var env := holder.environment
	if _camp_fog.is_empty():
		_camp_fog = [env.fog_light_color, env.fog_depth_begin, env.fog_depth_end, env.fog_depth_curve]
	var ours := [RoadView.FOG, RoadView.FOG_BEGIN, RoadView.FOG_END, 0.8] if _road != null else _camp_fog
	env.fog_light_color = ours[0]
	env.fog_depth_begin = ours[1]
	env.fog_depth_end = ours[2]
	env.fog_depth_curve = ours[3]
	if _place[0] != &"":
		env.fog_enabled = _road != null
		env.ssao_enabled = _road != null
		env.volumetric_fog_enabled = _road != null


# side is -1 on the left of the road as seen facing the door, 1 on the right;
# the panel turns to face the road.
func _add_row(stage: StageDef, layer: StageLayerDef, material: ShaderMaterial, side: float, shift: float, row_name: String) -> void:
	var size := Vector2(layer.height * layer.texture.get_width() / float(layer.texture.get_height()), layer.height)
	var count := ceili(2.0 * stage.fog_end / size.x) + 2
	var row := Node3D.new()
	row.name = row_name
	row.position = Vector3(side * layer.distance, GROUND_HEIGHT + layer.rise + size.y * 0.5, 0.0)
	row.rotation.y = -side * PI * 0.5
	add_child(row)
	var mesh := QuadMesh.new()
	mesh.size = size
	for index: int in count:
		var panel := MeshInstance3D.new()
		panel.name = "Panel%d" % index
		panel.mesh = mesh
		panel.material_override = material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		row.add_child(panel)
	_rows.append([row, size.x, shift * size.x, side])


# The rows are turned to face the road, so a panel's x in its row is its place
# along the road: the left row (side -1) runs toward the door with its x, the
# right row away from it.
func _slide() -> void:
	_ground_material.set_shader_parameter(&"traveled", traveled)
	if _road != null:
		_road.slide(traveled)
	for entry: Array in _rows:
		var row: Node3D = entry[0]
		var width: float = entry[1]
		var shift: float = entry[2]
		var side: float = entry[3]
		var count := row.get_child_count()
		for index: int in count:
			var along := panel_offset(index, count, width, traveled + shift)
			(row.get_child(index) as Node3D).position.x = along * side


# The painting keeps the size it had as a flat panel at this distance; the
# shader carries it round the rest of the ring.
func _sky(stage: StageDef, distance: float) -> MeshInstance3D:
	var height := 2.0 * distance * tan(SKY_HALF_ANGLE)
	var width := height * stage.sky.get_width() / float(stage.sky.get_height())
	var mesh := CylinderMesh.new()
	mesh.top_radius = distance
	mesh.bottom_radius = distance
	mesh.height = height
	mesh.cap_top = false
	mesh.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = SkyShader
	material.set_shader_parameter(&"image", stage.sky)
	material.set_shader_parameter(&"tint", Color.WHITE)
	material.set_shader_parameter(&"fog_color", stage.fog_color)
	material.set_shader_parameter(&"height", height)
	material.set_shader_parameter(&"share", minf(width / (TAU * distance), 1.0))
	_tints.append([material, Color.WHITE])
	var sky := MeshInstance3D.new()
	sky.mesh = mesh
	sky.material_override = material
	sky.position.y = GROUND_HEIGHT + height * 0.5
	return sky


func _ground(stage: StageDef, reach: float) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * 2.0 * reach
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	_ground_material = ground_material(stage)
	_tints.append([_ground_material, stage.ground_color])
	ground.material_override = _ground_material
	ground.position.y = GROUND_HEIGHT
	return ground


# Where nothing stands, the fog (or the night, with no stage): behind the sky,
# past the end of the road.
func _dome(radius: float, material: ShaderMaterial) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var dome := MeshInstance3D.new()
	dome.mesh = mesh
	dome.material_override = material
	return dome


func _material(image: Texture2D, tint: Color, fog: StageDef) -> ShaderMaterial:
	var material := panel_material(image, tint, fog)
	_tints.append([material, tint])
	return material


## The material of a panel outside. Without a stage to take the fog from, nothing
## is fogged: the dome.
static func panel_material(image: Texture2D, tint: Color, fog: StageDef) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PanelShader
	if image != null:
		material.set_shader_parameter(&"image", image)
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"fogged", fog != null)
	if fog != null:
		material.set_shader_parameter(&"fog_color", fog.fog_color)
		material.set_shader_parameter(&"fog_begin", fog.fog_begin)
		material.set_shader_parameter(&"fog_end", fog.fog_end)
	return material


## The material of the stage's earth, also for what stands on it.
static func ground_material(stage: StageDef) -> ShaderMaterial:
	var material := panel_material(null, stage.ground_color, stage)
	material.shader = GroundShader
	if stage.ground != null:
		material.set_shader_parameter(&"earth", stage.ground)
		material.set_shader_parameter(&"earth_mean", EARTH_MEAN)
	return material


func _add(node: MeshInstance3D, node_name: String) -> void:
	node.name = node_name
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)
