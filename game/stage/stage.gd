# The stage outside the carriage (card #48; docs/brainstorm.md, "Como a imagem
# final é montada"; docs/arquitetura.md, section 7): the region's painted
# layers stand as flat panels beside the road, on both sides, each at its
# distance, and the fog hides where they begin and end. The door is at the back
# of the carriage and it rides away from it (decided by Leonardo on 16/12): the
# side windows show the layers passing, the gap shows the road left behind.
#
# It only shows what the core decided: the stage of the region the carriage is
# in, and nothing at the refuge. The ride is only on the screen (decided by
# Leonardo on 16/12): the core puts the carriage at the end of a road the moment
# it is taken, and the stage then rides for RIDE_SECONDS. The carriage stays
# where it is and the panels slide past it, so nothing inside the cabin moves.
#
# Each panel draws its own fog (stage_panel.gdshader) instead of the
# environment's: the cabin shares the environment, and its fog would fall on
# the walls a metre away too.
#
# Left out on purpose: the state of being on a road (the oil, #57, and the door
# knocking on a road will need it in the core), the carriage's sway on the
# road, the lightning lighting the stage, the red accent of the layers' lanterns
# and moon (the marking needs a mask per layer, section 9) and the view of a
# stop (#55).
extends Node3D

const PanelShader := preload("res://game/stage/stage_panel.gdshader")
## How long the carriage rides each time it moves, in seconds.
const RIDE_SECONDS := 8.0
## Metres per second at full speed, and how long the ride takes to reach it and
## to stop again.
const TOP_SPEED := 3.0
const EASE_SECONDS := 2.0
## Where the ground is, under the cabin's floor (the carriage stands on wheels).
const GROUND_HEIGHT := -0.9
## How far from the road the sky hangs: past every layer and the fog's end, and
## inside the fog dome.
const SKY_DISTANCE := 90.0
const DOME_RADIUS := 180.0

## How far the carriage has ridden since the stage was set up, in metres.
var traveled := 0.0
var riding: bool:
	get:
		return _ride_elapsed < RIDE_SECONDS

var _stage: StageDef
var _place := [&"", &""]
var _ride_elapsed := RIDE_SECONDS
# Each row of panels and what it needs to slide: [row, panel width, shift].
var _rows: Array[Array] = []


func _ready() -> void:
	Game.state_changed.connect(_refresh)
	_place = _place_now()
	_show(_stage_of(_place[0]))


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


## How fast the carriage rides `elapsed` seconds into a ride: it eases in, keeps
## TOP_SPEED and eases out, so the stage never jerks.
static func ride_speed(elapsed: float) -> float:
	if elapsed <= 0.0 or elapsed >= RIDE_SECONDS:
		return 0.0
	var ease_in := smoothstep(0.0, EASE_SECONDS, elapsed)
	var ease_out := smoothstep(0.0, EASE_SECONDS, RIDE_SECONDS - elapsed)
	return TOP_SPEED * minf(ease_in, ease_out)


func _refresh() -> void:
	var place := _place_now()
	if place == _place:
		return
	var region_changed: bool = place[0] != _place[0]
	_place = place
	if region_changed:
		_show(_stage_of(place[0]))
	_ride_elapsed = 0.0 if _stage != null else RIDE_SECONDS


func _place_now() -> Array:
	if Game.rules == null:
		return [&"", &""]
	return [Game.rules.current_region(), Game.rules.carriage_node()]


func _stage_of(region_id: StringName) -> StageDef:
	var region := Game.content.region(region_id) if Game.content != null and region_id != &"" else null
	return region.stage if region != null else null


func _show(stage: StageDef) -> void:
	_stage = stage
	_rows.clear()
	traveled = 0.0
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if stage == null:
		return
	_add(_dome(stage), "FogDome")
	_add(_ground(stage), "Ground")
	for side: float in [-1.0, 1.0]:
		_add(_sky(stage, side), "Sky")
	for index: int in stage.layers.size():
		var layer := stage.layers[index]
		# The far side is shifted by half a panel, so the two sides do not
		# mirror each other.
		_add_row(stage, layer, -1.0, 0.0, "Layer%dLeft" % index)
		_add_row(stage, layer, 1.0, 0.5, "Layer%dRight" % index)
	_slide()


# side is -1 on the left of the road as seen facing the door, 1 on the right;
# the panel turns to face the road.
func _add_row(stage: StageDef, layer: StageLayerDef, side: float, shift: float, row_name: String) -> void:
	var size := Vector2(layer.height * layer.texture.get_width() / float(layer.texture.get_height()), layer.height)
	var count := ceili(2.0 * stage.fog_end / size.x) + 2
	var row := Node3D.new()
	row.name = row_name
	row.position = Vector3(side * layer.distance, GROUND_HEIGHT + layer.rise + size.y * 0.5, 0.0)
	row.rotation.y = -side * PI * 0.5
	add_child(row)
	var mesh := QuadMesh.new()
	mesh.size = size
	var material := _material(layer.texture, Color.WHITE, stage, true)
	for index: int in count:
		var panel := MeshInstance3D.new()
		panel.name = "Panel%d" % index
		panel.mesh = mesh
		panel.material_override = material
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		row.add_child(panel)
	_rows.append([row, size.x, shift * size.x])


# The rows are turned to face the road, so a panel's x in its row is its place
# along the road: the left row runs toward the door with its x, the right row
# away from it.
func _slide() -> void:
	for entry: Array in _rows:
		var row: Node3D = entry[0]
		var width: float = entry[1]
		var shift: float = entry[2]
		var count := row.get_child_count()
		var toward_door := signf(row.position.x)
		for index: int in count:
			var along := panel_offset(index, count, width, traveled + shift)
			(row.get_child(index) as Node3D).position.x = along * toward_door


func _sky(stage: StageDef, side: float) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	var height := 2.0 * SKY_DISTANCE * tan(deg_to_rad(40.0))
	mesh.size = Vector2(height * stage.sky.get_width() / float(stage.sky.get_height()), height)
	var sky := MeshInstance3D.new()
	sky.mesh = mesh
	sky.material_override = _material(stage.sky, Color.WHITE, stage, false)
	sky.position = Vector3(side * SKY_DISTANCE, GROUND_HEIGHT + height * 0.5, 0.0)
	sky.rotation.y = -side * PI * 0.5
	return sky


func _ground(stage: StageDef) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * 2.0 * SKY_DISTANCE
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = _material(null, stage.ground_color, stage, true)
	ground.position.y = GROUND_HEIGHT
	return ground


# Where nothing stands, the fog: behind the sky, past the end of the road.
func _dome(stage: StageDef) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = DOME_RADIUS
	mesh.height = DOME_RADIUS * 2.0
	var dome := MeshInstance3D.new()
	dome.mesh = mesh
	dome.material_override = _material(null, stage.fog_color, stage, false)
	return dome


func _material(image: Texture2D, tint: Color, stage: StageDef, fogged: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PanelShader
	if image != null:
		material.set_shader_parameter(&"image", image)
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"fog_color", stage.fog_color)
	material.set_shader_parameter(&"fog_begin", stage.fog_begin)
	material.set_shader_parameter(&"fog_end", stage.fog_end)
	material.set_shader_parameter(&"fogged", fogged)
	return material


func _add(node: MeshInstance3D, node_name: String) -> void:
	node.name = node_name
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)
