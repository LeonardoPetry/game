# The mouth in the cabin's floor (card #218), drawn for real by the lantern's light: shut
# it must not be told from the floor, and open it must be a dark throat with fangs lighter
# than the boards. These measure pixels: see tests/render/render_test_reaching_hand.gd.
extends GutTest

const RenderFixture := preload("res://tests/helpers/render_fixture.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214
## Mean difference in luma a pixel of the shut mouth may have from the bare floor.
const SAME := 0.004

var _fixture: RenderFixture
var _carriage: Node3D
var _mouth: HungryMouth
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules
	Game.start_run(SEED)
	_fixture = RenderFixture.new()
	_fixture.build(self)
	_fixture.view.grain_interval = 0.0
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	_fixture.world.add_child(_carriage)
	_carriage.set_process(false)
	_mouth = _carriage.get_node("Cabin/Mouth") as HungryMouth
	_mouth.set_process(false)
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.global_position = Vector3(0.0, 0.0, 0.5)
	walker.angles = Vector2(-1.1, 0.0)
	walker.eyes.make_current()


func after_each() -> void:
	_fixture.free_all()
	Game.rules = _saved_rules
	await wait_process_frames(1)


func _open(share: float) -> void:
	Game.rules.hunger = Fact.new(FactTypes.HUNGER_DUE, 1, {"expedition": "1", "keepsake": "x", "owner": "", "place": "door"})
	_mouth.asking = true
	_mouth._paint.set_shader_parameter(&"opening", share)


func _picture() -> Image:
	await wait_process_frames(10)
	return await _fixture.render(get_tree())


# The pixels where the mouth is: a box round it on the screen.
func _box(image: Image) -> Rect2i:
	var camera := (_carriage.get_node("Walker") as CabinWalker).eyes
	var share := Vector2(image.get_size()) / camera.get_viewport().get_visible_rect().size
	var box := Rect2(camera.unproject_position(_mouth.global_position) * share, Vector2.ZERO)
	for corner: Vector3 in [Vector3(-0.42, 0.0, -0.2), Vector3(0.42, 0.0, -0.2), Vector3(-0.42, 0.0, 0.2), Vector3(0.42, 0.0, 0.2)]:
		box = box.expand(camera.unproject_position(_mouth.global_position + corner) * share)
	return Rect2i(box).intersection(Rect2i(Vector2i.ZERO, image.get_size()))


func _lumas(image: Image, box: Rect2i) -> Array[float]:
	var lumas: Array[float] = []
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			lumas.append(image.get_pixel(x, y).get_luminance())
	return lumas


func test_shut_it_is_the_cabin_s_own_floor() -> void:
	var bare := await _picture()
	var again := await _picture()
	_open(0.0)
	var shut := await _picture()
	assert_true(_mouth.visible)
	var box := _box(bare)
	assert_gt(box.get_area(), 5000, "the mouth is not in view")
	var before := _lumas(bare, box)
	var same := _lumas(again, box)
	var after := _lumas(shut, box)
	var noise := 0.0
	var off := 0.0
	for index: int in before.size():
		noise += absf(before[index] - same[index])
		off += absf(before[index] - after[index])
	gut.p("diferença %.5f, ruído %.5f" % [off / before.size(), noise / before.size()])
	assert_lt(off / before.size(), noise / before.size() + SAME)


func test_open_it_is_a_dark_throat_with_light_fangs() -> void:
	var bare := await _picture()
	var box := _box(bare)
	var floor_lumas := _lumas(bare, box)
	_open(1.0)
	var open_lumas := _lumas(await _picture(), box)
	floor_lumas.sort()
	open_lumas.sort()
	var tenth := floor_lumas.size() / 10
	gut.p("escuro %.4f / %.4f, claro %.4f / %.4f" % [open_lumas[tenth], floor_lumas[tenth], open_lumas[-tenth], floor_lumas[-tenth]])
	assert_lt(open_lumas[tenth], floor_lumas[tenth] * 0.6, "the throat")
	assert_gt(open_lumas[-tenth], floor_lumas[-tenth] * 1.15, "the fangs")
