# The ground outside the window (card #119), drawn for real: a stop's painted
# earth ended in a cut on a flat, lighter ground, right across the window of a
# player standing in the cabin. What decides it is the shader, so these measure
# pixels: the earth goes on past the painting's end in its own tone, and the
# ground rides with the panels. The world is drawn without the final shader,
# whose dither would hide the tones.
# Left out on purpose: how the earth looks (arte/registro.csv), and the left end
# of the paintings, which stands behind the carriage.
extends GutTest

const Stage := preload("res://game/stage/stage.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const STAGE_SCENE := "res://game/stage/stage.tscn"
const SEED := 20261221
## Where the player stands in the cabin (tests/game/test_window_framing.gd).
const STANDING := Vector3(0.1, 0.0, 0.25)
## Metres past the painting's end, and half the side of what is averaged there.
const PAST_END := 0.6
const PATCH := 0.25
## How many times lighter one side of the end may be than the other. Without the
## bank and the tone the four stops were between 7.5 and 19 times; with them,
## between 1.5 and 3.6, the most at the camp, whose dark wheels stand there.
const SAME_EARTH := 5.0

var _window: SubViewport
var _saved_rules: RunRules
# The stages in 3D, painted while these run: in 3D (card #184) there is neither
# painted ground nor a painting that ends.
var _in_3d: Array[StageDef] = []


func before_each() -> void:
	for region: RegionDef in Game.content.regions():
		if region.stage.in_3d:
			_in_3d.append(region.stage)
			region.stage.in_3d = false
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE * 2
	_window.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_window)


func after_each() -> void:
	_window.queue_free()
	for stage: StageDef in _in_3d:
		stage.in_3d = true
	_in_3d.clear()
	Game.rules = _saved_rules
	await wait_process_frames(1)


# REGRESSÃO — card #119.
func test_the_earth_of_each_stop_goes_on_past_the_end_of_its_painting() -> void:
	var seen := 0
	for region: RegionDef in Game.content.regions():
		for node: MapNodeDef in region.every_node():
			if node.stop == null:
				continue
			seen += 1
			var ratio: float = await _tones_around_the_end(region, node)
			assert_lt(ratio, SAME_EARTH, "%s: the earth ends in a cut" % node.stop.id)
	assert_gt(seen, 0, "no stop to look at")


func test_the_ground_rides_with_the_panels() -> void:
	Game.rules.state.region = Game.content.regions()[0].id
	var stage := (load(STAGE_SCENE) as PackedScene).instantiate() as Node3D
	_window.add_child(stage)
	for child: Node in stage.get_children():
		(child as Node3D).visible = child.name == &"Ground"
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.position = Vector3(0.0, 4.0, 0.0)
	camera.rotation.x = -PI / 2.0
	_window.add_child(camera)
	camera.make_current()
	# One light line across the road, at the carriage.
	var line := Image.create(256, 256, false, Image.FORMAT_L8)
	line.fill_rect(Rect2i(0, 0, 256, 8), Color.WHITE)
	var ground := stage.get_node("Ground") as MeshInstance3D
	(ground.material_override as ShaderMaterial).set_shader_parameter(&"earth", ImageTexture.create_from_image(line))
	var before: float = await _line_height()
	stage.set(&"traveled", 1.0)
	stage.call(&"_slide")
	var after: float = await _line_height()
	# The picture's top looks at -z, where the panels go.
	assert_almost_eq((before - after) * camera.size / _window.size.y, 1.0, 0.05)


# Card #168: the ruts of a crossroads go off to each side, darker than the
# earth between them.
func test_the_ruts_of_a_crossroads_leave_the_road() -> void:
	var road := (load("res://game/stage/road_view.gd") as GDScript).new() as Node3D
	road.set(&"earth", _in_3d[0].ground)
	_window.add_child(road)
	for child: Node in road.get_children():
		if child is Node3D and not child is Light3D:
			(child as Node3D).visible = child.name == &"RoadGround"
	var sun := DirectionalLight3D.new()
	sun.rotation.x = -PI / 2.0
	_window.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.rotation.x = -PI / 2.0
	_window.add_child(camera)
	camera.make_current()
	for side: float in [-1.0, 1.0]:
		camera.position = Vector3(side * 6.0, 8.0, 0.0)
		var tones: Array[float] = []
		for forks: PackedFloat32Array in [PackedFloat32Array(), PackedFloat32Array([0.0])]:
			road.call(&"cross", forks)
			var image := await _picture()
			var pixel := image.get_height() / camera.size
			# Where the side road's middle is there (road_ground.gdshader, beside).
			var middle := Vector2(image.get_size()) * 0.5 - Vector2(0.0, 0.18 * sin(side * 6.0 * 0.7)) * pixel
			var bands: Array[float] = []
			for along: float in [0.0, 0.85]:
				bands.append(_mean(image, Rect2(middle + Vector2(-1.0, along - 0.1) * pixel, Vector2(2.0, 0.2) * pixel)))
			tones.append(bands[1] / bands[0])
		assert_lt(tones[1], tones[0] * 0.7, "no rut on the side %d" % side)
	sun.queue_free()
	road.queue_free()
	camera.queue_free()


# The mean row of the lit pixels.
func _line_height() -> float:
	var image := await _picture()
	var total := 0.0
	var lit := 0
	for y: int in image.get_height():
		if image.get_pixel(image.get_width() / 2, y).get_luminance() > 0.1:
			total += y
			lit += 1
	assert_gt(lit, 0, "no line on the ground")
	return total / maxi(lit, 1)


func _tones_around_the_end(region: RegionDef, node: MapNodeDef) -> float:
	Game.rules.state.region = region.id
	Game.rules.state.map_node = node.id
	var carriage := (load(CARRIAGE_SCENE) as PackedScene).instantiate() as Node3D
	_window.add_child(carriage)
	carriage.set_process(false)
	(carriage.get_node("Cabin") as Node3D).visible = false
	for lantern: String in ["%Lantern", "%Fist"]:
		(carriage.get_node(lantern) as Node3D).visible = false
	var layer := node.stop.layers[0]
	var end := StopView.Painting.size_of(layer).x * 0.5
	var painting := (carriage.get_node("StopView") as Node3D).global_transform * Transform3D(Basis(Vector3.UP, StopView.BEARING), Vector3.ZERO)
	var camera := Camera3D.new()
	_window.add_child(camera)
	camera.position = STANDING + Vector3.UP * CabinWalker.EYE_HEIGHT
	camera.look_at(painting * Vector3(end, Stage.GROUND_HEIGHT, -layer.distance))
	camera.fov = 40.0
	camera.make_current()
	var image := await _picture()
	# Before the faded side, and past the end.
	var inside := end * (1.0 - 2.0 * StopView.EDGE_FADE.x) - PATCH
	var tones: Array[float] = []
	for x: float in [inside, end + PAST_END]:
		var middle := painting * Vector3(x, Stage.GROUND_HEIGHT + layer.rise + PATCH + 0.35, -layer.distance)
		var side := camera.global_basis.x * PATCH + Vector3.UP * PATCH
		var corner := camera.unproject_position(middle - side)
		tones.append(_mean(image, Rect2(corner, Vector2.ZERO).expand(camera.unproject_position(middle + side))))
	carriage.queue_free()
	camera.queue_free()
	await wait_process_frames(1)
	return maxf(tones[0], tones[1]) / maxf(minf(tones[0], tones[1]), 0.001)


func _mean(image: Image, rect: Rect2) -> float:
	var total := 0.0
	var count := 0
	for y: int in range(int(rect.position.y), int(rect.end.y)):
		for x: int in range(int(rect.position.x), int(rect.end.x)):
			total += image.get_pixel(x, y).srgb_to_linear().get_luminance()
			count += 1
	assert_gt(count, 20, "nothing measured")
	return total / maxi(count, 1)


func _picture() -> Image:
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _window.get_texture().get_image()
