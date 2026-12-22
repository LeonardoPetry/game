# PROTOTYPE (card #184): with the stops in 3D, the flat figures of the finds and
# of the crowd stay in the scene only for the aim, on no render layer. Godot
# 4.7.2 (Forward+) keeps a light paired with what leaves its layers while lit,
# and only says so when the light goes: "BUG, indexing did not unpair geometries
# from light", seen on closing the game. It takes a real renderer to pair them.
# Left out on purpose: how the figures look, checked by eye in captures.
extends GutTest

const CAROUSEL := &"stop.feira.carousel"

var _window: SubViewport
var _light: OmniLight3D


func before_each() -> void:
	_window = SubViewport.new()
	_window.size = Vector2i(64, 64)
	_window.own_world_3d = true
	_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child_autofree(_window)
	var camera := Camera3D.new()
	_window.add_child(camera)
	camera.current = true
	# It lights every layer, as the cabin's lantern does.
	_light = OmniLight3D.new()
	_light.omni_range = 60.0
	_window.add_child(_light)


func test_the_crowd_leaves_its_lights_when_it_takes_bodies() -> void:
	var crowd := Crowd.new(Game.content.stop(CAROUSEL).layers[0], -8.0, Game.content.refuge_stage())
	_window.add_child(crowd)
	await _drawn()
	assert_gt(crowd._dark.size(), 0, "no figure to look at")
	crowd.stand(true)
	await _drawn()
	assert_eq(crowd._dark[0].layers, 0, "the flat figure still shows")
	assert_true(crowd._dark[0].visible, "the aim lost the figure")
	_put_out()


func test_a_find_leaves_its_lights_when_its_stop_is_in_3d() -> void:
	var stop := Game.content.stop(CAROUSEL)
	var painting := StopView.Painting.new(stop, Game.content.refuge_stage())
	var view := Node3D.new()
	_window.add_child(view)
	view.add_child(painting.root)
	painting.add_finds([stop.finds[0].find.id] as Array[StringName], &"")
	await _drawn()
	painting.stand(true)
	await _drawn()
	var panel: MeshInstance3D = painting._finds[stop.finds[0].find.id]
	assert_eq(panel.layers, 0, "the flat find still shows")
	assert_true(panel.is_visible_in_tree(), "its model, which rides on it, is hidden")
	_put_out()


func _drawn() -> void:
	for frame: int in 3:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw


# The lantern goes, as on closing the game.
func _put_out() -> void:
	_light.free()
	assert_engine_error_count(0, "a light still holds what left its layers")
