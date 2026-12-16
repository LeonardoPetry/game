# The grain of the final shader (card #40) changes 12 times a second, the look
# the two of us picked, and stays still, like paper, with grain_interval 0. Each view owns its
# material, so tuning one never changes another.
extends GutTest

const WORLD_VIEW := "res://game/world_view.tscn"

var _view: WorldView


func before_each() -> void:
	_view = (load(WORLD_VIEW) as PackedScene).instantiate()
	add_child_autofree(_view)


func _seed() -> float:
	return float((_view.material as ShaderMaterial).get_shader_parameter(&"grain_seed"))


# REGRESSÃO — revisão do #40: o material era um só para todas as instâncias da
# cena, e o ajuste de uma WorldView (o grão, a vinheta) mudava as outras.
func test_each_view_has_its_own_material() -> void:
	var other: WorldView = (load(WORLD_VIEW) as PackedScene).instantiate()
	add_child_autofree(other)
	assert_ne(other.material, _view.material)


func test_the_grain_changes_twelve_times_a_second_by_default() -> void:
	assert_almost_eq(_view.grain_interval, 1.0 / 12.0, 0.0001)


func test_the_grain_stays_still_with_no_interval() -> void:
	_view.grain_interval = 0.0
	var before := _seed()
	_view._process(5.0)
	assert_eq(_seed(), before)


func test_the_grain_moves_once_per_interval() -> void:
	_view.grain_interval = 0.5
	var before := _seed()
	_view._process(0.3)
	assert_eq(_seed(), before, "mudou antes do intervalo")
	_view._process(0.3)
	assert_ne(_seed(), before, "não mudou depois do intervalo")


# mark_accent() on a node the mask can never draw used to do nothing in silence:
# a plain Node3D (only VisualInstance3D has render layers) and anything inside a
# CanvasLayer (its own canvas, which the mask does not share).
func test_marking_what_the_mask_cannot_see_is_an_error() -> void:
	var group := Node3D.new()
	add_child_autofree(group)
	WorldView.mark_accent(group)
	assert_push_error("Node3D")
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	var sprite := Sprite2D.new()
	layer.add_child(sprite)
	WorldView.mark_accent(sprite)
	assert_push_error("CanvasLayer")
