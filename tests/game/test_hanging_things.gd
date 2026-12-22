# What hangs in the cabin (card #128, game/carriage/hanging_things.gd): every
# piece swings on its own hook, further on the road than standing, and none in
# step with the next.
# Left out on purpose: how it looks, checked by eye.
extends GutTest

const MODEL := "res://assets/graphics/cabin/furniture.glb"


class Road:
	extends Node3D
	var riding := false


var _road: Road
var _things: HangingThings


func before_each() -> void:
	_road = autofree(Road.new())
	var model := (load(MODEL) as PackedScene).instantiate()
	model.set_script(HangingThings)
	_things = model as HangingThings
	_things.stage = _road
	add_child_autofree(_things)


func test_every_hanging_piece_swings_and_the_furniture_stands() -> void:
	var hung := _things.find_children("sway_*", "Node3D", true, false)
	assert_gt(hung.size(), 4, "nothing hangs")
	_furthest(3.0)
	var angles := {}
	for piece: Node in hung:
		angles[snappedf((piece as Node3D).rotation.x, 0.00001)] = true
	assert_eq(angles.size(), hung.size(), "two pieces swing as one")
	assert_eq((_things.get_node("furniture") as Node3D).rotation, Vector3.ZERO)


func test_the_road_swings_them_further_and_the_stop_lets_them_settle() -> void:
	var standing := _furthest(6.0)
	assert_gt(standing, 0.0, "still as a picture")
	_road.riding = true
	_furthest(8.0)
	var riding := _furthest(6.0)
	assert_gt(riding, standing * 3.0)
	assert_lte(riding, HangingThings.RIDING + 0.0001)
	_road.riding = false
	_furthest(8.0)
	assert_lt(_furthest(6.0), standing * 1.5, "they never settle")


# The widest any piece gets over this many seconds.
func _furthest(seconds: float) -> float:
	var widest := 0.0
	for frame: int in ceili(seconds * 30.0):
		_things._process(1.0 / 30.0)
		for piece: Node in _things.find_children("sway_*", "Node3D", true, false):
			widest = maxf(widest, absf((piece as Node3D).rotation.x))
	return widest
