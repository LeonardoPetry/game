# The right hand that reaches for the door (card #121): a 3D glove in the place
# of the painted hand of card #83, which next to the 3D fist (card #120) had
# another line and another light. These check that it comes up from below the
# picture at the door and goes back, that the picture's edge cuts its cuff (it
# has no arm), and that it hides neither the visitor nor the raised lantern, is never
# cut by the door, casts no shadow
# and keeps its texture's tones.
# Left out on purpose: how the glove looks, which Matheus picked from captures
# (21/12).
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Carriage := preload("res://game/carriage/carriage.gd")
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const SEED := 20261221
const FRAME := 1.0 / 30.0
const SETTLE_FRAMES := 60
## How far up the picture the painted hand came, in pixels: the 3D one comes
## about as far.
const REACH := Vector2(75.0, 105.0)
## The nearest the body gets to the door's wall: the wall less the capsule.
const AT_THE_DOOR := -0.82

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


func test_away_from_the_door_no_hand_is_drawn() -> void:
	assert_false(_hand().visible, "the hand is drawn before the first frame")
	_settle()
	assert_false(_hand().visible)


func test_at_the_door_it_reaches_up_with_its_cuff_cut_by_the_bottom_edge() -> void:
	_sit_at_the_door()
	assert_true(_hand().visible, "no hand at the door")
	var on_screen := _box()
	var bottom := float(WorldView.WORLD_SIZE.y)
	assert_between(bottom - on_screen.position.y, REACH.x, REACH.y, "how far up the hand reaches")
	assert_gt(on_screen.end.y, bottom, "the cuff ends above the bottom edge: the hand floats")
	assert_gt(on_screen.position.x, 0.0)
	assert_lt(on_screen.end.x, float(WorldView.WORLD_SIZE.x))


# The hand is only put away once it is out of the picture: it never blinks out.
func test_it_comes_up_and_goes_down_through_the_bottom_edge() -> void:
	Game.rules.state.post = RunState.POST_DOOR
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)
	var bottom := float(WorldView.WORLD_SIZE.y)
	for at_door: bool in [true, false]:
		_carriage.call(&"approach_door", at_door)
		var last := _box().position.y
		var seen_moving := false
		for frame: int in SETTLE_FRAMES * 2:
			_settle_once()
			var top := _box().position.y
			if at_door:
				assert_lte(top, last + 0.01, "it goes back down on its way up")
			else:
				assert_gte(top, last - 0.01, "it goes back up on its way down")
			if not _hand().visible:
				assert_gte(top, bottom, "it vanishes in sight")
			seen_moving = seen_moving or (_hand().visible and absf(top - last) > 1.0)
			last = top
		assert_true(seen_moving, "it jumps instead of moving")
		assert_eq(_hand().visible, at_door)


# The visitor in the gap and the lightning's shadow are what the player judges.
func test_it_hides_neither_the_visitor_nor_the_shadow() -> void:
	_sit_at_the_door()
	var hull := OnScreen.hull(_hand(), _walker.eyes)
	var portrait := _carriage.get_node("Portrait")
	for part: String in ["Figure", "Shadow"]:
		var at := _walker.eyes.unproject_position((portrait.get_node(part) as Node3D).global_position)
		assert_false(Geometry2D.is_point_in_polygon(at, hull), "the hand hides the %s" % part)


# The flame is the only place the oil is read (card #57).
func test_it_covers_nothing_of_the_raised_lantern_nor_the_fist() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_carriage.set(&"_lantern_raised", true)
	_sit_at_the_door()
	var hull := OnScreen.hull(_hand(), _walker.eyes)
	for part: String in ["%Lantern", "%Fist"]:
		var other := OnScreen.hull(_carriage.get_node(part) as Node3D, _walker.eyes)
		assert_eq(Geometry2D.intersect_polygons(hull, other).size(), 0, "the hand covers the %s" % part)


# The door swings outward: shut, it is the nearest it gets.
func test_it_does_not_go_through_the_shut_door() -> void:
	_sit_at_the_door()
	var nearest := -INF
	for at: Vector3 in OnScreen.vertices(_carriage.get_node("%DoorHinge") as Node3D):
		nearest = maxf(nearest, at.z)
	for at: Vector3 in OnScreen.vertices(_hand()):
		if at.z <= nearest:
			fail_test("the hand goes into the door at %s (its inside is at z %.3f)" % [at, nearest])
			return
	assert_gt(nearest, -INF, "no door to measure")


# REGRESSÃO — review of #121: the hand hangs from the eyes, which slide to the
# door's post and back while it moves. With the body up against the shut door it
# went through the wood: cut, or gone at once. Drawn nearer the eyes than it is
# (the glove's z_clip_scale), it stays in front of the door and past the near
# plane all the way.
func test_coming_and_going_with_the_body_at_the_door_the_wood_never_cuts_it() -> void:
	var glove := (_hand().find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	var drawn_at := glove.z_clip_scale if glove.use_z_clip_scale else 1.0
	var door := -INF
	for at: Vector3 in OnScreen.vertices(_carriage.get_node("%DoorHinge") as Node3D):
		door = maxf(door, at.z)
	_walker.global_position.z = AT_THE_DOOR
	_walker.place_eyes(1.0)
	var screen := Rect2(Vector2.ZERO, WorldView.WORLD_SIZE)
	for at_door: bool in [true, false]:
		if at_door:
			_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
		else:
			_walker.unlock()
		_carriage.call(&"approach_door", at_door)
		var cut := 0
		var too_near := 0
		var drawn := 0
		for frame: int in SETTLE_FRAMES:
			_walker.place_eyes(FRAME)
			_settle_once()
			if not _hand().visible:
				continue
			var eyes := _walker.eyes.global_position
			for at: Vector3 in OnScreen.vertices(_hand()):
				if _walker.eyes.is_position_behind(at) or not screen.has_point(_walker.eyes.unproject_position(at)):
					continue
				drawn += 1
				var shown := eyes.lerp(at, drawn_at)
				cut += int(shown.z <= door)
				too_near += int(-(_walker.eyes.global_transform.affine_inverse() * shown).z <= _walker.eyes.near)
		assert_gt(drawn, 0, "the hand never shows")
		assert_eq(cut, 0, "vertices behind the door, %s" % ("coming" if at_door else "leaving"))
		assert_eq(too_near, 0, "vertices cut by the near plane")


# As the fist's (card #120): the lantern beside it would throw it on the door.
func test_it_casts_no_shadow() -> void:
	var parts := _hand().find_children("*", "GeometryInstance3D", true, false)
	assert_gt(parts.size(), 0)
	for part: GeometryInstance3D in parts:
		assert_eq(part.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, part.name)


# As the fist's (card #120): compressed or with mipmaps, the tones blend.
func test_the_glove_s_texture_keeps_its_tones_exact() -> void:
	var settings := ConfigFile.new()
	assert_eq(settings.load("res://assets/graphics/player/open_hand_albedo.png.import"), OK)
	assert_eq(settings.get_value("params", "detect_3d/compress_to"), 0, "the editor will compress it on sight")
	assert_eq(settings.get_value("params", "compress/mode"), 0, "lossy compression shifts the tones")
	assert_false(settings.get_value("params", "mipmaps/generate"), "mipmaps blend neighbouring tones")
	var textured := 0
	for mesh: MeshInstance3D in _hand().find_children("*", "MeshInstance3D", true, false):
		# Drawn only by the accent mask's camera (card #97).
		if mesh.name == &"AccentCover":
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			assert_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s: filtered" % mesh.name)
			textured += int(material.albedo_texture != null)
	assert_eq(textured, 1, "the glove's texture is not on it")


func _hand() -> Node3D:
	return _carriage.get_node("%ReachingHand") as Node3D


# What the hand covers of the screen, drawn or not.
func _box() -> Rect2:
	var hull := OnScreen.hull(_hand(), _walker.eyes)
	var box := Rect2(hull[0], Vector2.ZERO)
	for at: Vector2 in hull:
		box = box.expand(at)
	return box


func _sit_at_the_door() -> void:
	Game.rules.state.post = RunState.POST_DOOR
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
	for frame: int in SETTLE_FRAMES:
		_walker.place_eyes(FRAME)
	_carriage.call(&"approach_door", true)
	_settle()


func _settle() -> void:
	for frame: int in SETTLE_FRAMES:
		_settle_once()


func _settle_once() -> void:
	_carriage.call(&"_settle", 1.0 - exp(-Carriage.SETTLE_RATE * FRAME))
