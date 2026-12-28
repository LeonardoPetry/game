# Rain on the roof and in the world share the day's weather (card #228).
# Only the recording fades across days. The Exterior bus owns the muffling.
# No forecast, rule draws or saved clock: the drops just follow the scenery.
extends Node

const Stage := preload("res://game/stage/stage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const RAIN_DB := -7.0
const STORM_DB := -0.2
const FADE_SECONDS := 1.0
const RAIN := 1150
const STORM := 2900

## Rains always, for the screen with no run and so no day (game/flow/start.tscn).
@export var always_rains := false

@onready var _rain: AudioStreamPlayer = $Rain
@onready var _stage := get_node_or_null("../Stage") as Stage

var _drops := MultiMeshInstance3D.new()
var _material := ShaderMaterial.new()
var _since_strike := 1.0
var _target := 0.0
var _fade: Tween


func _ready() -> void:
	_material.shader = preload("res://game/carriage/rain.gdshader")
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = QuadMesh.new()
	field.instance_count = STORM
	for index: int in STORM:
		field.set_instance_transform(index, Transform3D.IDENTITY)
	# The vertex shader wraps the field around the camera anywhere in the clearing.
	field.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 12, 80))
	_drops.name = "Drops"
	_drops.multimesh = field
	_drops.material_override = _material
	# The periscope aimed at a caller sees only the visitor layer.
	_drops.layers |= Portrait.VISITOR_LAYER
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	_refresh()


func _refresh() -> void:
	var weather := RunState.WEATHER_RAIN if always_rains else Game.rules.state.weather if Game.rules != null else &""
	var wet := weather == RunState.WEATHER_RAIN or weather == RunState.WEATHER_STORM
	var storm := weather == RunState.WEATHER_STORM
	_drops.visible = wet
	_drops.multimesh.visible_instance_count = STORM if storm else RAIN
	_material.set_shader_parameter(&"camp", wet and not always_rains and Game.rules.current_region() == &"")
	set_process(wet)
	var level := db_to_linear(STORM_DB if storm else RAIN_DB) if wet else 0.0
	if level == _target:
		return
	_target = level
	if _fade != null:
		_fade.kill()
	if not _rain.playing:
		_rain.volume_linear = 0.0
		_rain.play()
	_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.tween_property(_rain, "volume_linear", level, FADE_SECONDS)
	if not wet:
		_fade.tween_callback(_rain.stop)


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.LIGHTNING_STRUCK and _drops.visible:
		_since_strike = 0.0


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_since_strike += delta
	_material.set_shader_parameter(&"flash", Portrait.flash_at(_since_strike))
	if _stage != null:
		_material.set_shader_parameter(&"travel", _stage.traveled)
		_material.set_shader_parameter(&"ride_speed", Stage.TOP_SPEED * _stage.pace())
