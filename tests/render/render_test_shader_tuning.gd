# The tuning scene of card #40 (game/shaders/shader_tuning.tscn) loads the three
# concept boards plus the test ramp, and every image keeps its own size whatever
# was shown before it. Needs the boards of arte/referencia/ (Git LFS) on disk.
extends GutTest

const TUNING := "res://game/shaders/shader_tuning.tscn"

var _scene: Node


func before_each() -> void:
	_scene = (load(TUNING) as PackedScene).instantiate()
	add_child_autofree(_scene)
	await wait_process_frames(1)


func test_loads_the_three_boards_and_the_ramp() -> void:
	assert_eq(_scene.image_count(), 4)


func test_each_image_keeps_its_size_after_a_wider_one() -> void:
	var shaded: TextureRect = _scene._shaded
	for i: int in _scene.image_count():
		# The ramp (last image) is the widest: show it before each image.
		_scene.show_image(_scene.image_count() - 1, 0, true)
		_scene.show_image(i, 0, true)
		var texture := shaded.texture
		assert_eq(texture.get_height(), WorldView.WORLD_SIZE.y, "imagem %d" % i)
		assert_lte(texture.get_width(), WorldView.WORLD_SIZE.x, "imagem %d" % i)
		assert_eq(shaded.size, texture.get_size(), "imagem %d esticada" % i)
