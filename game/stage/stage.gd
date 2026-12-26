# The stage outside the carriage (card #48; docs/brainstorm.md, "Como a imagem
# final é montada"; docs/arquitetura.md, section 7): the region's painted
# layers stand as flat panels beside the road, on both sides, each at its
# distance, and the fog hides where they begin and end. The door is at the back
# of the carriage and it rides away from it (decided by Leonardo on 16/12): the
# side windows show the layers passing, the gap shows the road left behind.
# The sky is one dome over it all (stage_sky.gdshader, cards #131, #141 and #188),
# which the refuge's camp hangs too.
#
# It only shows what the core decided: the stage of the region the carriage is
# in, or the refuge's (card #127), where the run begins and the carriage only
# stands: with nothing there, the windows looked as if the game had not loaded.
# On a road the ride follows the core's time (card #156; before it, the core was
# at the far end at once and the ride was only here): how far it has gone is read
# from the road's progress, so a run loaded halfway opens halfway, and the ride
# halts as the core arrives. Setting out from the refuge is no road: that ride is
# only on the screen, for SET_OUT_SECONDS, and a road taken in it carries on at
# its speed. The carriage stays where it is and the panels slide past it, so
# nothing inside the cabin moves.
#
# The ground is painted earth, repeated, that slides with the panels. Beside a
# stop it takes the tone of the stop's own earth (stage_ground.gdshader, #119).
#
# Each panel draws its own fog (stage_panel.gdshader) instead of the
# environment's: the cabin shares the environment, and its fog would fall on
# the walls a metre away too. On a road in 3D the environment has a fog of its
# own, which begins past the cabin (RoadView.FOG_BEGIN).
#
# The view of a stop (game/stop/stop_view.gd, #55) stands among these panels: it
# listens to `moved`, follows the same ride, asks for the near layers to make
# room and lights the stage with its lightning.
#
# Left out on purpose: the carriage's sway on the road, the door's lightning
# lighting the stage, and the red accent of the layers' lanterns and moon (the marking needs a mask per
# layer, section 9).
#
# A region whose road is in 3D (StageDef.in_3d, card #184) keeps here only the
# sky and the layers past PAST_ROAD, dark against it; the rest is road_view.gd's.
extends Node3D

## The carriage left for another place, and the ride to it, if any, has started.
## The end of a road says nothing here: the core's state_changed does.
signal moved
## Another stage was put up, in 3D or painted.
signal dressed

const PanelShader := preload("res://game/stage/stage_panel.gdshader")
const SkyShader := preload("res://game/stage/stage_sky.gdshader")
const RoadView := preload("res://game/stage/road_view.gd")
const GroundShader := preload("res://game/stage/stage_ground.gdshader")
## How long the ride out of the refuge lasts, in seconds. A road's is its own
## (RoadDef.seconds).
const SET_OUT_SECONDS := 8.0
## Metres per second at full speed, and how long the ride takes to reach it and
## to stop again; a ride too short for both spends half on each.
const TOP_SPEED := 3.0
const EASE_SECONDS := 2.0
## Where the ground is, under the cabin's floor (the carriage stands on wheels).
const GROUND_HEIGHT := -0.9
## How far from the road the sky hangs, as a share of the fog's end: past
## every layer, which the catalog keeps inside the fog. The ground reaches the
## sky.
const SKY_PAST_FOG := 1.5
## The mean of every ground texture, in linear light: the art pipeline evens them
## out to it (tools/art_pipeline/ground.py).
const EARTH_MEAN := 0.2
## What stands outside when the catalog has no stage for the place: the night of
## the cabin's blockout.
const BARE_NIGHT := Color(0.13, 0.13, 0.15)
const BARE_DOME_RADIUS := 30.0
## How tall the sky's painting stands: twice the tangent of this angle times its
## distance, from the ground up, so its top is near 60° above the eye. Over it the
## shader goes on with the same clouds.
const SKY_HALF_ANGLE := deg_to_rad(40.0)
## How much brighter the lightning makes the stage at its strongest.
const FLASH_GAIN := 1.2

## What the road in 3D puts its fog in, and the cabin's lantern, whose light falls
## out on it. Without them it has neither.
@export var environment: WorldEnvironment
@export var lantern: OmniLight3D

## How far the carriage has ridden since the stage was set up, in metres.
var traveled := 0.0
var riding: bool:
	get:
		if _following:
			return Game.rules != null and Game.rules.on_road()
		return _ride_elapsed < _ride_seconds

var _stage: StageDef
# The region, the point and the road the carriage is on.
var _place := [&"", &"", &""]
var _ride_seconds := SET_OUT_SECONDS
var _ride_elapsed := SET_OUT_SECONDS
# What `traveled` was at the ride's beginning, had it begun from a halt.
var _ride_base := 0.0
# The ride is the core's road: how much of its time the screen has shown, in
# seconds, where in the ride it began and the point it ends at.
var _following := false
var _road_shown := 0.0
var _road_from := 0.0
var _road_end: StringName = &""
# Each row of panels and what it needs to slide: [row, panel width, shift, side].
var _rows: Array[Array] = []
# Every material outside and its colour with no lightning: [material, tint].
var _tints: Array[Array] = []
# The rows on the side of the stops: [distance from the road, material].
var _right_rows: Array[Array] = []
var _ground_material: ShaderMaterial

## On a road in 3D: from how far a layer still shows, past everything it stands,
## and where the fog closes on it, in metres.
const PAST_ROAD := 30.0
const FAR_FOG_BEGIN := 3.0
const FAR_FOG_END := 170.0
## The night on the sky and on what is far, and the faint glow at the sky's foot
## it stands dark against.
const SKY_DIM := Color(0.85, 0.82, 0.8)
const FAR_DIM := Color(0.2, 0.18, 0.17)
const HORIZON := Color("#4A362C")
## The carriage stands where it is, whatever the ride (card #160): the road goes on
## from there.
var held := false
var _stop_clear: Array[Array] = []
var _cross_clear: Array[Array] = []
var _road: RoadView
var _camp_fog: Array = []


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_place = _place_now()
	_show(_stage_of(_place[0]))
	if _place[2] != &"":
		_take_road()


func _process(delta: float) -> void:
	if not riding or held:
		return
	if _following:
		_follow(delta)
	else:
		_ride_elapsed += delta
	_put_along()


# The core counts tenths of a second and the frames are shorter: the screen runs
# on between two of them, never more than one ahead.
func _follow(delta: float) -> void:
	var there := Game.rules.road_seconds() - Game.rules.road_seconds_left()
	_road_shown = clampf(_road_shown + delta, there, there + 1.0 / PassTime.STEPS_PER_SECOND)
	_ride_elapsed = lerpf(_road_from, _ride_seconds, minf(_road_shown / _ride_seconds, 1.0))


func _put_along() -> void:
	traveled = _ride_base + ridden(_ride_elapsed, _ride_seconds)
	if _stage != null:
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
static func ridden(elapsed: float, seconds: float) -> float:
	var at := clampf(elapsed, 0.0, seconds)
	var easing := ease_of(seconds)
	if at > seconds * 0.5:
		return TOP_SPEED * (seconds - easing) - ridden(seconds - at, seconds)
	var eased := minf(at / easing, 1.0)
	return TOP_SPEED * (easing * (pow(eased, 3.0) - pow(eased, 4.0) * 0.5) + maxf(at - easing, 0.0))


static func ease_of(seconds: float) -> float:
	return minf(EASE_SECONDS, seconds * 0.5)


## How far the ride under way still goes, in metres; 0 when the carriage stands.
func ride_left() -> float:
	return ridden(_ride_seconds, _ride_seconds) - ridden(_ride_elapsed, _ride_seconds)


## Thins out the layers that stand nearer than `reach` metres on the right of
## the road, where the view of a stop needs the room. 1 is the whole layer.
func make_room(reach: float, presence: float) -> void:
	for entry: Array in _right_rows:
		(entry[1] as ShaderMaterial).set_shader_parameter(&"presence", presence if entry[0] < reach else 1.0)


## The clear ground of the stops in 3D, for the road's things to leave free.
func keep_clear(circles: Array[Array]) -> void:
	_stop_clear = circles
	_clear_road()


## Where the crossroads stand along the carriage, in metres, and the ground they need
## (CrossroadsView, card #168).
func cross(forks: PackedFloat32Array, circles: Array[Array]) -> void:
	_cross_clear = circles
	if _road != null:
		_road.cross(forks)
	_clear_road()


func _clear_road() -> void:
	var circles := _stop_clear + _cross_clear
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
	return 0.0 if held else ride_speed(_ride_elapsed, _ride_seconds) / TOP_SPEED


## How fast the carriage rides `elapsed` seconds into a ride of `seconds`: it
## eases in, keeps TOP_SPEED and eases out, so the stage never jerks.
static func ride_speed(elapsed: float, seconds: float) -> float:
	if elapsed <= 0.0 or elapsed >= seconds:
		return 0.0
	var ease_in := smoothstep(0.0, ease_of(seconds), elapsed)
	var ease_out := smoothstep(0.0, ease_of(seconds), seconds - elapsed)
	return TOP_SPEED * minf(ease_in, ease_out)


func _refresh() -> void:
	var place := _place_now()
	if place == _place:
		return
	var region_changed: bool = place[0] != _place[0]
	var arrived: bool = _following and place == [_place[0], _road_end, &""]
	_place = place
	if arrived:
		_halt()
		_put_along()
		return
	if region_changed:
		_show(_stage_of(place[0]))
	if place[2] != &"":
		_take_road()
	elif _stage == null or place[0] == &"":
		_halt()
	else:
		_ride(SET_OUT_SECONDS, 0.0)
	moved.emit()


func _place_now() -> Array:
	if Game.rules == null:
		return [&"", &"", &""]
	return [Game.rules.current_region(), Game.rules.carriage_node(), Game.rules.state.road]


func _halt() -> void:
	_following = false
	_ride_elapsed = _ride_seconds


# From this far into the ride.
func _ride(seconds: float, elapsed: float) -> void:
	_following = false
	_ride_seconds = seconds
	_ride_elapsed = elapsed
	_ride_base = traveled - ridden(elapsed, seconds)


# From wherever on the road the core has the carriage: at its beginning, but for
# a run loaded on the way.
func _take_road() -> void:
	var seconds := Game.rules.road_seconds()
	var from := 0.0
	if _ride_elapsed < _ride_seconds:
		# The point of a fresh ride with the speed of this one: cruising, or the
		# mirror of the easing out on the easing in.
		var eased := minf(_ride_elapsed, _ride_seconds - _ride_elapsed) / ease_of(_ride_seconds)
		from = minf(eased, 1.0) * ease_of(seconds)
	_ride(seconds, from)
	_following = true
	_road_from = from
	_road_shown = 0.0
	_road_end = Game.rules.road_destination()
	_follow(0.0)
	_put_along()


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
	if not stage.in_3d:
		_add(_ground(stage, sky_distance), "Ground")
	var sky := sky_dome(stage, sky_distance, HORIZON if stage.in_3d else stage.fog_color)
	sky.position.y = GROUND_HEIGHT
	var night := SKY_DIM if stage.in_3d else Color.WHITE
	(sky.material_override as ShaderMaterial).set_shader_parameter(&"tint", night)
	_tints.append([sky.material_override, night])
	_add(sky, "Sky")
	for index: int in stage.layers.size():
		var layer := stage.layers[index]
		if stage.in_3d and layer.distance < PAST_ROAD:
			continue
		var tint := FAR_DIM if stage.in_3d else Color.WHITE
		var material := _material(layer.texture, tint, stage)
		# The right side has a material of its own, for a stop to thin out.
		var right := _material(layer.texture, tint, stage)
		if stage.in_3d:
			for far: ShaderMaterial in [material, right]:
				far.set_shader_parameter(&"fog_color", HORIZON)
				far.set_shader_parameter(&"fog_begin", FAR_FOG_BEGIN)
				far.set_shader_parameter(&"fog_end", FAR_FOG_END)
		_right_rows.append([layer.distance, right])
		# The far side is shifted by half a panel, so the two sides do not
		# mirror each other.
		_add_row(stage, layer, material, -1.0, 0.0, "Layer%dLeft" % index)
		_add_row(stage, layer, right, 1.0, 0.5, "Layer%dRight" % index)
	if stage.in_3d:
		_raise_road(stage)
	_fog_outside.call_deferred()
	_slide()
	dressed.emit()


# Only what is past the road's 3D stays painted.
func _raise_road(stage: StageDef) -> void:
	_road = RoadView.new()
	_road.name = "RoadView"
	_road.earth = stage.ground
	_road.lantern = lantern
	_road.position.y = GROUND_HEIGHT
	add_child(_road)


# The fog on what is 3D is the environment's, which the camp dresses for itself:
# its own is put back at the refuge.
func _fog_outside() -> void:
	if environment == null:
		return
	var env := environment.environment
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
	if _road != null:
		_road.slide(traveled)
	else:
		_ground_material.set_shader_parameter(&"traveled", traveled)
	for entry: Array in _rows:
		var row: Node3D = entry[0]
		var width: float = entry[1]
		var shift: float = entry[2]
		var side: float = entry[3]
		var count := row.get_child_count()
		for index: int in count:
			var along := panel_offset(index, count, width, traveled + shift)
			(row.get_child(index) as Node3D).position.x = along * side


## The stage's sky, this far away all round, its painting's middle at the dome's
## +x and its horizon at the dome's middle. The foot goes into this colour.
static func sky_dome(stage: StageDef, distance: float, foot: Color) -> MeshInstance3D:
	var reach := 2.0 * tan(SKY_HALF_ANGLE)
	var material := ShaderMaterial.new()
	material.shader = SkyShader
	material.set_shader_parameter(&"image", stage.sky)
	material.set_shader_parameter(&"tint", Color.WHITE)
	material.set_shader_parameter(&"fog_color", foot)
	material.set_shader_parameter(&"reach", reach)
	material.set_shader_parameter(&"share", minf(reach * stage.sky.get_width() / stage.sky.get_height() / TAU, 1.0))
	var mesh := SphereMesh.new()
	mesh.radius = distance
	mesh.height = distance * 2.0
	var sky := MeshInstance3D.new()
	sky.mesh = mesh
	sky.material_override = material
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


# The night all round when there is no stage.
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
