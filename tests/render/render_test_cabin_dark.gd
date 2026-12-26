# The cabin with the lantern out (card #116), drawn for real: with no flame the
# whole cabin fell on the palette's darkest tone, and the player took it for the
# textures failing to load. Leonardo decided on 19/12 that the dark keeps the
# shapes and the textures in sight, only dim. These tests measure what the final
# shader leaves of the cabin, so they need a real renderer: named
# render_test_*.gd, the headless GUT run skips them and tools/test.sh runs them
# in a windowed pass.
#
# The cabin's clock is stopped and moved by hand, and the flame is held at the least
# it gives with little oil (card #206), so it is the same in every picture. The Game autoload is shared by every test file, so its
# run is put back after each test.
extends GutTest

const RenderFixture := preload("res://tests/helpers/render_fixture.gd")
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const SEED := 20261214
## Pitch and yaw of the head toward the door, the bench and the side walls.
const LOOKS: Array[Vector2] = [
	Vector2(-0.1, 0.0), Vector2(-0.35, PI), Vector2(-0.1, -PI / 2.0), Vector2(-0.1, PI / 2.0)
]
## Where the lantern can hang or be carried: each lights other walls.
const LANTERN_SPOTS: Array[String] = ["LanternRest", "LanternWindow", "LanternAtDoor", "LanternInHand"]
## Share of the picture a tone needs to be something the player sees, and not
## the grain or the edge of a window.
const SEEN_SHARE := 0.05
const SETTLE_FRAMES := 90
const FRAME := 1.0 / 30.0

var _fixture: RenderFixture
var _carriage: Node3D
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
	_fixture = RenderFixture.new()
	_fixture.build(self)
	# Moving grain would make two pictures of the same cabin differ.
	_fixture.view.grain_interval = 0.0
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	_fixture.world.add_child(_carriage)
	_carriage.set_process(false)
	_carriage.set(&"_flicker", LowestFlame.new())


func after_each() -> void:
	_fixture.free_all()
	Game.rules = _saved_rules
	await wait_process_frames(1)


# REGRESSÃO — card #116: one tone filled the whole picture.
func test_the_cabin_keeps_its_shapes_with_the_lantern_out() -> void:
	_leave_oil(0)
	assert_eq(Game.rules.flame(), RunRules.FLAME_OUT)
	for look: Vector2 in LOOKS:
		var tones := _seen_tones(await _look(look))
		assert_gte(tones, 3, "tones of the dark cabin seen toward %s" % look)


func test_the_dark_stays_darker_than_a_dying_flame() -> void:
	var balance := Game.content.balance()
	_leave_oil(floori(balance.lantern_oil * (1.0 - balance.flame_dying_from)))
	assert_eq(Game.rules.flame(), RunRules.FLAME_DYING)
	var dying: Array[Dictionary] = []
	for look: Vector2 in LOOKS:
		var by_spot := {}
		for spot: String in LANTERN_SPOTS:
			by_spot[spot] = _mean_luma(await _look(look, spot))
		dying.append(by_spot)
	_leave_oil(0)
	for i: int in LOOKS.size():
		var dark := _mean_luma(await _look(LOOKS[i]))
		for spot: String in LANTERN_SPOTS:
			assert_lt(dark, float(dying[i][spot]), "the dark toward %s, against %s" % [LOOKS[i], spot])


func _leave_oil(points: int) -> void:
	Game.rules.state.oil = points
	Game.state_changed.emit()
	simulate(_carriage, SETTLE_FRAMES, FRAME)


func test_grafts_survive_the_final_palette(token: StringName = use_parameters([ChooseGraft.LAMP, ChooseGraft.GLOVE])) -> void:
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.angles = Vector2(0.11, 0.49) if token == ChooseGraft.LAMP else Vector2(0.54, -1.39)
	Game.rules.graft = token
	Game.rules.eye_inward = true
	Game.state_changed.emit()
	await wait_process_frames(18)
	var fittings := _carriage.get_node("Cabin/Grafts") as CabinGrafts
	var fitted := await _fixture.render(get_tree())
	if OS.get_environment("CAPTURE_GRAFTS") == "1":
		fitted.save_png("res://.godot/graft_%s.png" % token)
	fittings.hide()
	var bare := await _fixture.render(get_tree())
	var changed := 0
	for y: int in fitted.get_height():
		for x: int in fitted.get_width():
			if fitted.get_pixel(x, y) != bare.get_pixel(x, y):
				changed += 1
	assert_gt(changed, 100, "the fitting disappeared into the wood")


func _look(angles: Vector2, lantern_spot := "LanternRest") -> Image:
	(_carriage.get_node("Walker") as CabinWalker).angles = angles
	# The eyes turn first: the lantern in hand hangs from them.
	await wait_process_frames(1)
	var spot := _carriage.find_child(lantern_spot) as Node3D
	(_carriage.find_child("Lantern") as Node3D).global_transform = spot.global_transform
	return await _fixture.render(get_tree())


func _seen_tones(image: Image) -> int:
	var seen := 0
	for count: int in RenderFixture.histogram(image).values():
		if count >= SEEN_SHARE * image.get_width() * image.get_height():
			seen += 1
	return seen


func _mean_luma(image: Image) -> float:
	var total := 0.0
	var counts := RenderFixture.histogram(image)
	for color: Color in counts:
		total += (0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b) * int(counts[color])
	return total / (image.get_width() * image.get_height())


class LowestFlame:
	extends FlameFlicker

	func advance(_delta: float, _waver := 1.0, _riding := 0.0) -> void:
		light = LEAST_DYING
