# The left fist that holds the lantern (card #120): the lantern used to float in
# front of the eyes, carried by no one. These check that the fist holds it by
# its bail wherever the player holds it, that it hangs straight from the fist,
# that nobody holds it where it hangs on its own, and that the fist and the
# flame are in the picture where the player holds it up, and that the fist hides
# no one at the door (what it may hide at the window is in
# tests/game/test_window_framing.gd).
# Left out on purpose: how the fist looks, which the captures of the card showed
# and the render tests' final shader measures for the whole cabin.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Carriage := preload("res://game/carriage/carriage.gd")
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 20261221
const FRAME := 1.0 / 30.0
const SETTLE_FRAMES := 60
## How far above the bail's bar the fist reaches (tools/blender/hand.py: the
## knuckles over the bar).
const FIST_ABOVE := 0.06
## The window's opening in the right wall, z and y (tools/blender/cabin.py), and
## how far its frame and lining stand out of the wall's plane.
const WINDOW_ACROSS := Vector2(-0.1, 0.45)
const WINDOW_HEIGHT := Vector2(0.85, 1.45)
const WINDOW_DEPTH := 0.05
const WINDOW_WALL := 1.2
## How far the fist's bar may tilt from level (sine): it runs along the eyes'
## right, square to the forearm, which slopes down to the shoulder.
const BAR_TILT := 0.2

var _carriage: Node3D
var _walker: CabinWalker
var _saved_rules: RunRules


func before_each() -> void:
	_saved_rules = Game.rules
	ContentFixture.start_game_at_the_door(SEED)
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	add_child_autofree(window)
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	window.add_child(_carriage)
	_walker = _carriage.get_node("Walker")
	_walker.set_process(false)


func after_each() -> void:
	Game.rules = _saved_rules


func test_the_carried_lantern_hangs_from_the_fist_by_its_bail() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	assert_true(_held(), "nobody holds the carried lantern")
	_assert_held_by_the_bail()
	assert_almost_eq(_lantern().global_position, _marker("LanternInHand"), Vector3.ONE * 0.001)


# Looking down, the lantern in hand tilted with the eyes as if glued to them.
func test_it_hangs_straight_down_however_the_head_turns() -> void:
	_carriage.set(&"lantern_in_hand", true)
	for look: Vector2 in [Vector2(-0.7, 0.4), Vector2(0.5, -2.0), Vector2(0.0, PI)]:
		_walker.angles = look
		_walker.place_eyes(1.0)
		_settle()
		_assert_held_by_the_bail()


# Taken and put back twice: the second time behaves as the first.
func test_on_its_hook_nobody_holds_it() -> void:
	_settle()
	assert_false(_held(), "a fist with nothing in it")
	for time: int in 2:
		_carriage.set(&"lantern_in_hand", true)
		_settle()
		assert_true(_held(), "taken again, nobody holds it")
		_assert_held_by_the_bail()
		_carriage.set(&"lantern_in_hand", false)
		_carriage.call(&"_settle", 0.1)
		assert_almost_eq(_lantern().global_position, _marker("LanternRest"), Vector3.ONE * 0.001, "it floats back to the hook")
		assert_false(_held())


func test_raised_at_the_door_the_fist_holds_it_beside_the_door() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternAtDoor"), Vector3.ONE * 0.01)
	assert_true(_held())
	_assert_held_by_the_bail()
	var eyes := _walker.eyes
	assert_true(eyes.is_position_in_frustum(_flame()), "the flame is out of the picture at the door")
	assert_true(eyes.is_position_in_frustum(_grip() + Vector3.UP * FIST_ABOVE), "the fist is cut by the top of the picture")


# REGRESSÃO — review of #120: at the door the fist took a lantern nobody carried
# off the hook and slid across the cabin with it. Raised by the core alone, it
# hangs beside the door on its own: the fist holds only what the player carries.
func test_raised_with_nobody_carrying_it_no_arm_holds_it() -> void:
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	assert_false(_held(), "at the door, the fist takes a lantern nobody carries")
	assert_almost_eq(_lantern().global_position, _marker("LanternAtDoor"), Vector3.ONE * 0.001)
	_get_up_from_the_door()
	assert_false(_held(), "away from the door, the fist holds it")
	assert_almost_eq(_lantern().global_position, _marker("LanternAtDoor"), Vector3.ONE * 0.001)
	assert_false(_carriage.call(&"lantern_can_be_taken"), "taken back while it is raised at the visitor")


# Nobody held it beside the door once the player got up: it goes with them.
func test_got_up_from_the_door_the_player_carries_it_again() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	_get_up_from_the_door()
	assert_almost_eq(_lantern().global_position, _marker("LanternInHand"), Vector3.ONE * 0.01)
	assert_true(_held())
	_assert_held_by_the_bail()


# REGRESSÃO — review of #120: carried off from the door, it still counted as
# raised there. Hung on the hook, it flew back beside the door with nobody
# holding it, and could not be taken again while the visitor stayed.
func test_carried_off_from_the_door_it_hangs_where_the_player_puts_it() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	_get_up_from_the_door()
	_carriage.set(&"lantern_in_hand", false)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternRest"), Vector3.ONE * 0.001, "hung on the hook, it is elsewhere")
	assert_true(_carriage.call(&"lantern_can_be_taken"), "it cannot be taken again from the hook")
	_carriage.set(&"lantern_in_hand", true)
	_carriage.set(&"_lantern_at_window", true)
	_carriage.set(&"lantern_in_hand", false)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternWindow"), Vector3.ONE * 0.001, "searched at the window, it is elsewhere")
	# The encounter ends; the core raises it at the next visitor with the player
	# away: it hangs beside the door again, out of reach.
	_carriage.set(&"_lantern_at_window", false)
	_carriage.call(&"_refresh")
	_carriage.set(&"_lantern_raised", true)
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternAtDoor"), Vector3.ONE * 0.001, "the next visitor's raised lantern is elsewhere")
	assert_false(_carriage.call(&"lantern_can_be_taken"), "taken back while it is raised at the next visitor")


func test_at_the_window_s_post_the_fist_holds_it_out() -> void:
	_carriage.set(&"_lantern_at_window", true)
	_sit_at_the_window()
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternHeldOut"), Vector3.ONE * 0.01)
	assert_true(_held())
	_assert_held_by_the_bail()
	Game.rules.state.post = RunState.WALKING
	_settle()
	assert_false(_held(), "hung inside the window, it is still held")
	assert_almost_eq(_lantern().global_position, _marker("LanternWindow"), Vector3.ONE * 0.001)


func test_carried_to_the_window_s_post_the_fist_still_holds_it() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_window()
	_settle()
	assert_almost_eq(_lantern().global_position, _marker("LanternCarriedAtWindow"), Vector3.ONE * 0.01)
	assert_true(_held())
	_assert_held_by_the_bail()


# REGRESSÃO — checklist of #120: raised at the door, the arm comes up beside the
# gap. The visitor and the lightning's shadow stay in sight.
func test_raised_at_the_door_the_arm_hides_neither_the_visitor_nor_the_shadow() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_door()
	_carriage.set(&"_lantern_raised", true)
	_settle()
	var arm := OnScreen.hull(_carriage.get_node("%Fist") as Node3D, _walker.eyes)
	var portrait := _carriage.get_node("Portrait")
	for part: String in ["Figure", "Shadow"]:
		var at := _walker.eyes.unproject_position((portrait.get_node(part) as Node3D).global_position)
		assert_false(Geometry2D.is_point_in_polygon(at, arm), "the fist hides the %s" % part)


# In the dark cabin the flame is under the fist, and the back of the hand got
# only the ambient light: the glove read as a black blot.
func test_the_lantern_light_shows_through_the_glove() -> void:
	var surfaces := 0
	for mesh: MeshInstance3D in _carriage.get_node("%Fist").find_children("*", "MeshInstance3D", true, false):
		# Drawn only by the accent mask's camera (card #97).
		if mesh.name == &"AccentCover":
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			surfaces += 1
			assert_true(material.backlight_enabled, "%s, surface %d" % [mesh.name, surface])
	assert_eq(surfaces, 1, "the glove alone")


# REGRESSÃO — review of #120: held out of the window, the sleeve went through the
# opening's frame on its way to the shoulder. Without it, the glove's cuff still
# reaches back toward the wall: across the wall's thickness, nothing of the fist
# stands outside the opening.
func test_held_out_of_the_window_the_fist_clears_the_opening_s_frame() -> void:
	_carriage.set(&"_lantern_at_window", true)
	_sit_at_the_window()
	_settle()
	for x: float in [WINDOW_WALL - WINDOW_DEPTH, WINDOW_WALL, WINDOW_WALL + WINDOW_DEPTH]:
		for at: Vector3 in OnScreen.section(_carriage.get_node("%Fist") as Node3D, x):
			assert_between(at.z, WINDOW_ACROSS.x, WINDOW_ACROSS.y, "the fist goes through the side of the opening at %s" % at)
			assert_between(at.y, WINDOW_HEIGHT.x, WINDOW_HEIGHT.y, "the fist goes through the top or the sill at %s" % at)


# REGRESSÃO — review of #120: looking up past about 63°, the forearm passed
# straight up from the shoulder, and the fist with the lantern spun half a turn.
func test_the_fist_does_not_turn_over_however_far_the_head_tilts() -> void:
	_carriage.set(&"lantern_in_hand", true)
	var bar := Vector3.ZERO
	for step: int in 41:
		_walker.angles = Vector2(lerpf(-CabinWalker.PITCH_LIMIT, CabinWalker.PITCH_LIMIT, step / 40.0), 0.3)
		_walker.place_eyes(1.0)
		_settle()
		var now := (_carriage.get_node("%Fist") as Node3D).global_basis.x
		if step > 0:
			assert_gt(now.dot(bar), 0.9, "the fist turns over at pitch %.2f" % _walker.angles.x)
		bar = now
		_assert_held_by_the_bail()


# REGRESSÃO — review of #120: over the flame, the fist threw a blot across the
# ceiling. The lantern's light is the cabin's only one, and its shadows are the
# walls', the door's and the bench's.
func test_the_arm_casts_no_shadow() -> void:
	var parts := _carriage.get_node("%Fist").find_children("*", "GeometryInstance3D", true, false)
	assert_gt(parts.size(), 0)
	for part: GeometryInstance3D in parts:
		assert_eq(part.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, part.name)


# REGRESSÃO — review of #120: the import kept detect_3d on, so the editor would
# reimport the glove's texture compressed and with mipmaps the first time it saw
# it in 3D, blending the palette's tones (as the carriage's, card #118).
func test_the_glove_s_texture_keeps_its_tones_exact_on_screen() -> void:
	var settings := ConfigFile.new()
	assert_eq(settings.load("res://assets/graphics/player/hand_albedo.png.import"), OK)
	assert_eq(settings.get_value("params", "detect_3d/compress_to"), 0, "the editor will compress it on sight")
	assert_eq(settings.get_value("params", "compress/mode"), 0, "lossy compression shifts the tones")
	assert_false(settings.get_value("params", "mipmaps/generate"), "mipmaps blend neighbouring tones")
	for mesh: MeshInstance3D in _carriage.get_node("%Fist").find_children("*", "MeshInstance3D", true, false):
		# Drawn only by the accent mask's camera (card #97).
		if mesh.name == &"AccentCover":
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material.albedo_texture != null:
				assert_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s: filtered" % mesh.name)


func test_walking_the_player_sees_the_fist_and_the_flame() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	assert_true(_walker.eyes.is_position_in_frustum(_flame()), "the flame is out of the picture")
	assert_true(_walker.eyes.is_position_in_frustum(_grip()), "the fist is out of the picture")


# Shoulders behind the fist, as the scene's poses put them, and one straight
# under it.
func test_the_fist_s_bar_runs_along_the_eyes_right_with_the_back_of_the_hand_up() -> void:
	for shoulder: Vector3 in [Vector3(-0.05, -0.25, 0.5), Vector3(-0.3, -0.6, 0.4), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0)]:
		var grip := Vector3(0.4, 1.3, -0.6)
		var arm := Carriage.fist_transform(grip, grip + shoulder, Vector3.RIGHT)
		assert_true(arm.basis.is_conformal(), "the fist is squashed, toward %s" % shoulder)
		assert_almost_eq(arm.origin, grip, Vector3.ONE * 0.0001)
		assert_almost_eq(arm.basis.z, shoulder.normalized(), Vector3.ONE * 0.0001, "the forearm misses the shoulder")
		assert_gt(arm.basis.x.dot(Vector3.RIGHT), 0.9, "the bar turns away from the eyes' right, toward %s" % shoulder)
		if shoulder.z > 0.0:
			assert_gt(arm.basis.y.y, 0.0, "the back of the hand faces down, toward %s" % shoulder)
	# The eyes turned: the bar turns with them.
	var turned := Vector3(cos(0.6), 0.0, -sin(0.6))
	var arm := Carriage.fist_transform(Vector3.ZERO, Vector3(-0.05, -0.25, 0.5).rotated(Vector3.UP, 0.6), turned)
	assert_gt(arm.basis.x.dot(turned), 0.95, "the bar stays on the world's right when the eyes turn")


# Along the eyes' right there is no square bar to pick: any will do, as long as
# the arm still reaches the shoulder.
func test_along_the_eyes_right_the_arm_still_reaches_the_shoulder() -> void:
	var arm := Carriage.fist_transform(Vector3.ZERO, Vector3.RIGHT * 0.5, Vector3.RIGHT)
	assert_true(arm.basis.is_conformal(), "the fist is squashed")
	assert_almost_eq(arm.basis.z, Vector3.RIGHT, Vector3.ONE * 0.0001)


# The fist's origin is the bail's bar, the lantern hangs upright under it, its
# bail runs along the fist's bar seen from above, and the bar is nearly level.
func _assert_held_by_the_bail() -> void:
	var arm := (_carriage.get_node("%Fist") as Node3D).global_transform
	assert_almost_eq(arm.origin, _grip(), Vector3.ONE * 0.001, "the fist is not on the bail")
	var lantern := _lantern().global_basis
	assert_almost_eq(lantern.y, Vector3.UP, Vector3.ONE * 0.001, "the lantern does not hang straight")
	assert_gt(Vector2(lantern.x.x, lantern.x.z).normalized().dot(Vector2(arm.basis.x.x, arm.basis.x.z).normalized()), 0.999, "the bail crosses the fist")
	assert_lt(absf(arm.basis.x.y), BAR_TILT, "the fist's bar tilts")


func _held() -> bool:
	return (_carriage.get_node("%Fist") as Node3D).visible


func _get_up_from_the_door() -> void:
	_carriage.call(&"approach_door", false)
	Game.rules.state.post = RunState.WALKING
	_walker.unlock()
	_walker.place_eyes(1.0)
	_settle()


func _sit_at_the_window() -> void:
	Game.rules.state.post = RunState.POST_WINDOW
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_WINDOW) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)


func _sit_at_the_door() -> void:
	Game.rules.state.post = RunState.POST_DOOR
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)
	_carriage.call(&"approach_door", true)


func _settle() -> void:
	for frame: int in SETTLE_FRAMES:
		_carriage.call(&"_settle", 1.0 - exp(-Carriage.SETTLE_RATE * FRAME))


func _lantern() -> Node3D:
	return _carriage.get_node("%Lantern") as Node3D


func _grip() -> Vector3:
	return (_carriage.get_node("%LanternGrip") as Node3D).global_position


func _flame() -> Vector3:
	return (_carriage.get_node("%LanternFlame") as Node3D).global_position


func _marker(marker: String) -> Vector3:
	return (_carriage.get_node("%" + marker) as Node3D).global_position
