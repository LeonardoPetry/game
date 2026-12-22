# Whoever goes in comes through the door's opening (card #115), drawn for real:
# the figure stood to the right of the opening, where the gap shows it, and went
# straight ahead into the wall, which cut most of it off before it vanished. These
# tests count the figure's pixels the player sees against those it would have
# with no cabin in the way, so they need a real renderer: named
# render_test_*.gd, the headless GUT run skips them and tools/test.sh runs them
# in a windowed pass.
#
# The figure is drawn in one flat color, with no final shader, so its pixels can
# be told from the cabin's, and with no fog, which the refuge's camp has (card
# #97) and which would change it. The cabin's clock is stopped and moved by hand. The
# Game autoload is shared by every test file, so its run is put back.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Portrait := preload("res://game/door/portrait.gd")
const SEED := 20261214
const FRAME := 1.0 / 30.0
const SETTLE_FRAMES := 90
## Pictures taken while they move.
const STEPS := 6
## Share of the figure in sight that counts as whole: on foot, the edge of the
## widest one's coat may touch the frame.
const WHOLE := 0.97
const MARK := Color(1.0, 0.0, 1.0)
const MARK_SHADER := "shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D portrait : filter_nearest;
uniform vec2 size;
uniform float headroom;
void fragment() {
	float row = (UV.y * (size.y + headroom) - headroom) / size.y;
	ALBEDO = vec3(1.0, 0.0, 1.0);
	ALPHA = row < 0.0 ? 0.0 : texture(portrait, vec2(UV.x, row)).a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}"

var _screen: SubViewport
var _carriage: Node3D
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.queue_free()
	Game.rules = _saved_rules
	await wait_process_frames(1)


# REGRESSÃO — card #115: the more they came in, the less of them was in sight.
func test_whoever_goes_in_is_never_cut_by_the_wall() -> void:
	for visitor: VisitorDef in Game.content.visitors():
		for walking: bool in [false, true]:
			var name := "%s, %s" % [visitor.id, "on foot" if walking else "at the door's post"]
			_enter(visitor.id, walking)
			var total := Portrait.departure_seconds(Game.rules, visitor.id)
			# The door is open by the time they start to move.
			simulate(_carriage, floori(total * Portrait.MOVE_FROM / FRAME), FRAME)
			var before := await _seen_share()
			for step: int in STEPS:
				simulate(_carriage, floori(total * (1.0 - Portrait.MOVE_FROM) / STEPS / FRAME), FRAME)
				var seen := await _seen_share()
				assert_gt(seen, before - 0.01, "%s: less in sight at step %d" % [name, step])
				before = seen
			assert_gt((_carriage.get_node("Portrait").call(&"leave_offset") as Vector3).z, 0.1, "%s: gone before the last picture" % name)
			assert_gt(before, WHOLE, "%s: cut at the end" % name)
			_screen.free()


# Lets this visitor in, seen from the door's post or from the middle of the
# cabin, up to the start of their departure.
func _enter(visitor_id: StringName, walking: bool) -> void:
	ContentFixture.start_game_at_the_door(SEED)
	Knocks.everyone(Game.rules)
	for other: VisitorInstance in Game.rules.state.visitors.values():
		if other.visitor_id != visitor_id:
			other.place = VisitorInstance.AWAY
	assert_eq(Game.rules.visitor_at_door(), visitor_id)
	_screen = SubViewport.new()
	_screen.size = WorldView.WORLD_SIZE
	_screen.own_world_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	_screen.add_child(_carriage)
	add_child(_screen)
	_carriage.set_process(false)
	_carriage.get_node("Portrait").set_process(false)
	if not walking:
		(_carriage.get_node("Walker") as CabinWalker).lock_to(_carriage.get_node("%DoorSpot"))
	var shader := Shader.new()
	shader.code = MARK_SHADER
	((_carriage.get_node("Portrait/Figure") as MeshInstance3D).material_override as ShaderMaterial).shader = shader
	simulate(_carriage, SETTLE_FRAMES, FRAME)
	Game.submit(OpenDoor.new(visitor_id))


# The figure's pixels in sight, against those with nothing in front of it.
func _seen_share() -> float:
	var cabin := _carriage.get_node("Cabin") as Node3D
	var seen := _marked(await _draw())
	cabin.visible = false
	var whole := _marked(await _draw())
	cabin.visible = true
	return float(seen) / whole


func _marked(image: Image) -> int:
	var count := 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).is_equal_approx(MARK):
				count += 1
	return count


func _draw() -> Image:
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _screen.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image
