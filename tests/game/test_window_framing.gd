# What the right window shows of a stop (card #108): the player's eyes were at
# the top edge of the opening, so walking the cabin showed only the ground
# outside, and the window's post looked at the window's front edge, with half of
# the picture on the wall and the bare ground under the painting. These throw
# rays from the camera through the cabin's own models, and the carriage's
# outside around them (card #128), to the painting of every
# stop of the real catalog, so moving the eyes, the post, the window or a
# painting fails here.
# Left out on purpose: the paintings' own empty parts, which are the art's
# (card #106), the crowd in front of the view, and the finds in plain sight,
# which the periscope is there to look for.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Portrait := preload("res://game/door/portrait.gd")
const OnScreen := preload("res://tests/helpers/on_screen.gd")
const FRAME := 1.0 / 30.0
## Rays across and down the picture.
const GRID := Vector2i(48, 27)
## The stop's least share of the picture at the window's post, and of what shows
## through the opening there: no bare ground under it.
## The view opens and sits higher since the stops are in 3D (card #212): what they
## leave on the ground has to show, and the ground there is the stop's own.
const POST_PICTURE := 0.7
const POST_OPENING := 0.9
## Its least share of the opening for a player standing in the middle of the
## cabin. The rest is the ground in front of it, which has no painting.
const STANDING_OPENING := 0.6
## From the eyes to the brow, and to the chin, in the portraits' pixels.
const FACE_PIXELS := 18.0
const LANTERN := &"investigation.lantern"
const SEED := 20261221
## Half the lantern's body, as its pick has it.
const LANTERN_HALF := Vector3(0.08, 0.13, 0.08)
## The middle of the window's opening (tools/blender/cabin.py).
const WINDOW_MIDDLE := Vector3(1.2, 1.15, 0.175)

var _carriage: Node3D
var _walker: CabinWalker
# The parts of the cabin in the way of a ray: [triangles, world to part].
var _parts: Array[Array] = []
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
	_parts.clear()
	for path: String in ["Cabin/CabinWalls", "Cabin/WindowCloth", "Cabin/Exterior"]:
		var part := _carriage.get_node(path)
		for node: Node in part.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.is_visible_in_tree():
				_parts.append([mesh.mesh.generate_triangle_mesh(), mesh.global_transform.affine_inverse()])


func after_each() -> void:
	Game.rules = _saved_rules


func test_the_window_s_post_fills_the_view_with_each_stop() -> void:
	_sit_at_the_window()
	var stops := _stops()
	for stop: StopDef in stops:
		var seen := _seen(stop)
		assert_gte(seen.x, POST_PICTURE, "%s: share of the picture" % stop.id)
		assert_gte(seen.y, POST_OPENING, "%s: share of the opening" % stop.id)


func test_a_player_on_foot_sees_the_stop_through_the_window() -> void:
	_stand_looking_at(WINDOW_MIDDLE)
	var stops := _stops()
	for stop: StopDef in stops:
		assert_gte(_seen(stop).y, STANDING_OPENING, "%s: share of the opening" % stop.id)


# At the window's top edge, looking straight at it found the cloth above it.
func test_looking_level_at_the_window_finds_the_window() -> void:
	_stand_looking_at(Vector3(WINDOW_MIDDLE.x, CabinWalker.EYE_HEIGHT, WINDOW_MIDDLE.z))
	await wait_physics_frames(2)
	var aimed := _walker.aimed()
	assert_not_null(aimed, "the sight misses the window")
	if aimed != null:
		assert_eq(aimed.get_meta(&"use"), RunState.POST_WINDOW)


func test_the_view_narrows_at_the_window_and_opens_again_on_foot() -> void:
	var on_foot := _walker.eyes.fov
	_sit_at_the_window()
	assert_almost_eq(_walker.eyes.fov, float(_spot().get_meta(&"fov")), 0.1)
	_walker.unlock()
	for frame: int in 90:
		_walker.place_eyes(FRAME)
	assert_almost_eq(_walker.eyes.fov, on_foot, 0.001)
	_walker.lock_to(_carriage.call(&"post_spot", RunState.POST_DOOR) as Node3D)
	for frame: int in 60:
		_walker.place_eyes(FRAME)
	assert_almost_eq(_walker.eyes.fov, on_foot, 0.001, "the door's post changed the view")


# Whoever rides the step and the siege's crowd turn to the eyes at the window.
func test_who_stands_outside_faces_the_window_s_post() -> void:
	assert_almost_eq(StepRiders.FACING, _spot().global_position, Vector3.ONE * 0.001)
	assert_almost_eq(WindowCrowd.FACING, _spot().global_position, Vector3.ONE * 0.001)


# The post's narrower view cut the face at the glass at the eyes: all of it, from
# the brow to the chin, is an angle to investigate from (card #98).
func test_the_window_s_post_sees_the_whole_face_at_the_glass() -> void:
	_sit_at_the_window()
	var at := (_carriage.get_node("WindowFace") as Node3D).global_position
	for visitor: VisitorDef in _faces():
		for pixels: float in [-FACE_PIXELS, 0.0, FACE_PIXELS]:
			assert_true(_sees(_face_point(visitor, at, pixels)), "%s: %d pixels under the eyes" % [visitor.id, pixels])


func test_the_window_s_post_sees_who_holds_the_step() -> void:
	_sit_at_the_window()
	for visitor: VisitorDef in _faces():
		assert_true(_sees(_face_point(visitor, StepRiders.SPOTS[0], 0.0)), "%s: the eyes" % visitor.id)
	for place: int in StepRiders.FEET.size():
		for figure: StepFigure in _bodies_on_the_step(place):
			assert_true(_sees(figure.bone_at("head")), "%s at %d: the head" % [figure.name, place])


# REGRESSÃO — review of #108: raised at the window, the lantern hung out of the
# narrower view, and its flame is the only place the player reads the oil. What
# the player searches for from here must show too, not behind the lantern, nor
# behind the fist that holds it out (card #120), and so must a face at the glass
# or on the step.
func test_the_lantern_raised_at_the_window_shows_its_flame_and_hides_no_find() -> void:
	_sit_at_the_window()
	_carriage.set(&"_lantern_at_window", true)
	_carriage.call(&"_settle", 1.0)
	var flame := (_carriage.get_node("%LanternFlame") as Node3D).global_position
	assert_true(_sees(flame), "the flame is out of the picture")
	var body := _on_screen_of_the_lantern()
	var arm := OnScreen.hull(_carriage.get_node("%Fist") as Node3D, _walker.eyes)
	assert_true((_carriage.get_node("%Fist") as Node3D).visible, "nobody holds it out")
	var searched := 0
	var stops := _stops()
	for stop: StopDef in stops:
		for entry: StopFindDef in stop.finds:
			var by_lantern := entry.revealed_by.any(func(action: InvestigationDef) -> bool: return action.id == LANTERN)
			if not (by_lantern or entry.shown_by_lightning):
				continue
			searched += 1
			var at := _find_point(stop, entry)
			assert_true(_sees(at), "%s, %s: out of the window's view" % [stop.id, entry.find.id])
			assert_false(body.has_point(_walker.eyes.unproject_position(at)), "%s, %s: behind the lantern" % [stop.id, entry.find.id])
			assert_false(Geometry2D.is_point_in_polygon(_walker.eyes.unproject_position(at), arm), "%s, %s: behind the fist" % [stop.id, entry.find.id])
	assert_gt(searched, 0, "nothing is searched from the window")
	var at_glass := (_carriage.get_node("WindowFace") as Node3D).global_position
	for visitor: VisitorDef in _faces():
		for foot: Vector3 in [at_glass, StepRiders.SPOTS[0]]:
			for pixels: float in [-FACE_PIXELS, 0.0, FACE_PIXELS]:
				var face := _walker.eyes.unproject_position(_face_point(visitor, foot, pixels))
				assert_false(body.has_point(face) or Geometry2D.is_point_in_polygon(face, arm), "%s at %s: behind the lantern or the fist" % [visitor.id, foot])
	for place: int in StepRiders.FEET.size():
		for figure: StepFigure in _bodies_on_the_step(place):
			var head := _walker.eyes.unproject_position(figure.bone_at("head"))
			assert_false(body.has_point(head) or Geometry2D.is_point_in_polygon(head, arm), "%s at %d on the step: behind the lantern or the fist" % [figure.name, place])


# REGRESSÃO — card #212: the test above measures the painting's place, and the stops
# in 3D (card #184) hang their finds lower, under the picture: the lantern showed
# food nobody could see, and the page the wind drags in came to rest out of it.
func test_the_window_s_post_shows_what_hangs_on_the_stops_in_3d() -> void:
	_sit_at_the_window()
	_carriage.set(&"_lantern_at_window", true)
	_carriage.call(&"_settle", 1.0)
	var body := _on_screen_of_the_lantern()
	var arm := OnScreen.hull(_carriage.get_node("%Fist") as Node3D, _walker.eyes)
	var checked := 0
	for stop: StopDef in _stops():
		for entry: StopFindDef in stop.finds:
			var from_here := entry.trade != null or entry.shown_by_lightning or entry.revealed_by.any(func(action: InvestigationDef) -> bool: return action.id == LANTERN)
			if stop.model == null or not from_here or entry.turns_in_the_dark:
				continue
			checked += 1
			for edge: float in [-0.5, 0.5]:
				var at := _solid_point(stop, entry, edge * minf(entry.find.height, 0.3))
				var on_screen := _walker.eyes.unproject_position(at)
				assert_true(_sees(at), "%s, %s: out of the window's view, at %s" % [stop.id, entry.find.id, on_screen])
				assert_false(body.has_point(on_screen) or Geometry2D.is_point_in_polygon(on_screen, arm), "%s, %s: behind the lantern or the fist" % [stop.id, entry.find.id])
	assert_gt(checked, 0)


# REGRESSÃO — card #212: with two on the step the second stood before the page, from
# the window's post and for who looks out on foot. From the window's front edge the
# first one, an arm away, hides whatever is behind them: a step back shows it.
# Every stop's page since card #222: only the camp's was looked at, and the wreck's went
# behind the second. The wreck's candles too, which only the lantern shows: behind the
# first, the oil was spent on nothing.
func test_nobody_on_the_step_stands_before_the_page() -> void:
	_sit_at_the_window()
	var eyes: Array[Vector3] = [_walker.eyes.global_position]
	for z: float in [0.42, 0.8]:
		eyes.append(Vector3(0.85, CabinWalker.EYE_HEIGHT, z))
	var solid: Array[TriangleMesh] = []
	for place: int in StepRiders.FEET.size():
		for figure: StepFigure in _bodies_on_the_step(place):
			solid.append(_in_the_flesh(figure))
	var checked := 0
	for stop: StopDef in _stops():
		for entry: StopFindDef in stop.finds:
			var spends_oil := stop.id == &"stop.feira.wreck" and entry.find.id == &"find.candles"
			if stop.model == null or not (entry.trade != null or entry.find.blown or spends_oil):
				continue
			checked += 1
			for from: Vector3 in eyes:
				for index: int in solid.size():
					assert_true(solid[index].intersect_segment(from, _solid_point(stop, entry, 0.0)).is_empty(), "body %d hides %s, %s from %s" % [index, stop.id, entry.find.id, from])
				for visitor: VisitorDef in _faces():
					for spot: Vector3 in StepRiders.SPOTS:
						assert_false(_before(visitor, spot, from, _solid_point(stop, entry, 0.0)), "%s at %s hides %s, %s from %s" % [visitor.id, spot, stop.id, entry.find.id, from])
	assert_gt(checked, 3, "the three pages and the candles")


# REGRESSÃO — review of #212: moved away from the page, the second one stood behind
# the first, and before what the lantern and the lightning show at other stops.
func test_the_second_on_the_step_is_seen_past_the_first_and_hides_no_find() -> void:
	_sit_at_the_window()
	var from := _walker.eyes.global_position
	for second: VisitorDef in _faces():
		var face := _face_point(second, StepRiders.SPOTS[1], 0.0)
		assert_true(_sees(face), "%s is out of the picture" % second.id)
		for first: VisitorDef in _faces():
			if first != second:
				assert_false(_before(first, StepRiders.SPOTS[0], from, face), "%s behind %s" % [second.id, first.id])
		for stop: StopDef in _stops():
			for entry: StopFindDef in stop.finds:
				if stop.model != null and not entry.turns_in_the_dark:
					assert_false(_before(second, StepRiders.SPOTS[1], from, _solid_point(stop, entry, 0.0)), "%s hides %s, %s" % [second.id, stop.id, entry.find.id])
	# The portraits end at the waist: the cut stays under the picture.
	assert_gte(_walker.eyes.unproject_position(StepRiders.SPOTS[1]).y, float(WorldView.WORLD_SIZE.y), "the second floats")


# Card #229: who rides there is a body, from the feet up, and no longer a portrait
# cut at the waist. From the window's post it stands before each find with no more of
# the visitors than the portraits did; the second, before none; and on foot, where the
# eyes move, with fewer in all.
func test_the_bodies_on_the_step_hide_no_more_than_the_portraits_did() -> void:
	_sit_at_the_window()
	var eyes: Array[Vector3] = [_walker.eyes.global_position]
	for z: float in [0.42, 0.8]:
		eyes.append(Vector3(0.85, CabinWalker.EYE_HEIGHT, z))
	var solid: Array[Array] = []
	for place: int in StepRiders.FEET.size():
		solid.append(_bodies_on_the_step(place).map(_in_the_flesh))
	for index: int in eyes.size():
		var flat_in_all := 0
		var solid_in_all := 0
		for stop: StopDef in _stops():
			for entry: StopFindDef in stop.finds:
				if stop.model == null:
					continue
				var to := _solid_point(stop, entry, 0.0)
				var count := func(place: int) -> int: return solid[place].filter(func(body: TriangleMesh) -> bool: return not body.intersect_segment(eyes[index], to).is_empty()).size()
				var flat := _faces().filter(func(visitor: VisitorDef) -> bool: return _before(visitor, StepRiders.SPOTS[0], eyes[index], to)).size()
				var first: int = count.call(0)
				flat_in_all += flat
				solid_in_all += first
				if index == 0:
					assert_lte(first, flat, "%s, %s: more of them before it" % [stop.id, entry.find.id])
					assert_eq(count.call(1), 0, "%s, %s: the second before it" % [stop.id, entry.find.id])
		assert_gt(flat_in_all, 0)
		assert_lt(solid_in_all, flat_in_all, "from %s" % eyes[index])


# The strap in the second one's hands hangs before the ground at the window: no find is
# behind it, loose or held.
func test_the_strap_hides_no_find() -> void:
	_sit_at_the_window()
	var strap := (_carriage.get_node("StepRiders") as StepRiders)._strap
	for held: bool in [false, true]:
		if held:
			strap.advance(StepStrap.PULL_SECONDS, [StepRiders.HOLDS[1][0], StepRiders.HOLDS[1][1]] as Array[Vector3])
		var solid := TriangleMesh.new()
		solid.create_from_faces(strap.mesh.get_faces())
		for stop: StopDef in _stops():
			for entry: StopFindDef in stop.finds:
				if stop.model != null:
					assert_true(solid.intersect_segment(_walker.eyes.global_position, _solid_point(stop, entry, 0.0)).is_empty(), "%s, %s: held %s" % [stop.id, entry.find.id, held])


func test_the_second_body_s_face_is_seen_past_the_first() -> void:
	_sit_at_the_window()
	var from := _walker.eyes.global_position
	var firsts := _bodies_on_the_step(0)
	for second: StepFigure in _bodies_on_the_step(1):
		for first: StepFigure in firsts:
			if String(first.name).get_slice("_0", 0) != String(second.name).get_slice("_1", 0):
				assert_true(_in_the_flesh(first).intersect_segment(from, second.bone_at("head")).is_empty(), "%s behind %s" % [second.name, first.name])


# REGRESSÃO — review of #108: carried to the window, it went out through the
# opening with the eyes, almost onto the face at the glass.
func test_the_lantern_carried_to_the_window_stays_in_the_cabin() -> void:
	_carriage.set(&"lantern_in_hand", true)
	_sit_at_the_window()
	_carriage.call(&"_settle", 1.0)
	var lantern := (_carriage.get_node("%Lantern") as Node3D).global_position
	assert_lt(lantern.x + LANTERN_HALF.x, WINDOW_MIDDLE.x, "the lantern is out of the window")
	Game.rules.state.post = RunState.WALKING
	_walker.unlock()
	for frame: int in 90:
		_walker.place_eyes(FRAME)
	_carriage.call(&"_settle", 1.0)
	var hand := (_carriage.get_node("%LanternInHand") as Node3D).global_position
	assert_almost_eq((_carriage.get_node("%Lantern") as Node3D).global_position, hand, Vector3.ONE * 0.001, "walking, it is not in the hand")


# REGRESSÃO — review of #128: the door's gap shows who knocks; the carriage's outside, round the
# cabin, takes nothing from what the cabin lets through, on the plane the portrait
# stands on. The periscope over the door sees only the portrait's layer
# (tests/game/test_carriage_exterior.gd).
func test_the_carriage_outside_hides_nothing_of_who_is_at_the_door() -> void:
	_carriage.set(&"_gap_open", true)
	_carriage.call(&"_settle", 1.0)
	var cabin := _triangles(["Cabin/CabinWalls", "%DoorHinge/DoorLeaf"])
	var shell := _triangles(["Cabin/Exterior"])
	var at := (_carriage.get_node("Portrait") as Node3D).global_position
	var from := (_carriage.get_node("%DoorSpot") as Node3D).global_position
	var open := 0
	var hidden := []
	for across: int in 61:
		for up: int in 15:
			var point := at + Vector3(-0.45 + across * 0.015, 0.4 + up * 0.05, 0.0)
			if _hits(cabin, from, point):
				continue
			open += 1
			if _hits(shell, from, point):
				hidden.append(point)
	assert_gt(open, 10, "the gap shows nothing")
	assert_eq(hidden.size(), 0, "%d of %d hidden, as %s" % [hidden.size(), open, hidden.slice(0, 2)])


# REGRESSÃO — review of #128: held out of the window, the lantern and the fist hang clear of the
# carriage's outside, and the flame still lights the cabin as far across as the
# cabin's own window lets it.
func test_held_out_of_the_window_the_lantern_clears_the_outside_and_lights_the_cabin() -> void:
	_sit_at_the_window()
	_carriage.set(&"_lantern_at_window", true)
	_carriage.call(&"_settle", 1.0)
	var shell := _triangles(["Cabin/Exterior"])
	var cabin := _triangles(["Cabin/CabinWalls"])
	for part: String in ["%Lantern", "%Fist"]:
		var points := OnScreen.vertices(_carriage.get_node(part) as Node3D)
		var box := AABB(points[0], Vector3.ZERO)
		for point: Vector3 in points:
			box = box.expand(point)
		assert_eq(OnScreen.triangles_in(_carriage.get_node("Cabin/Exterior") as Node3D, box), 0, "%s stands in the carriage's outside" % part)
	var flame := (_carriage.get_node("%LanternLight") as Node3D).global_position
	var lit := 0
	var dark := 0
	for across: int in 23:
		for along: int in 9:
			var point := Vector3(-1.1 + across * 0.1, 0.02, -0.7 + along * 0.2)
			if _hits(cabin, flame, point):
				continue
			lit += 1
			if _hits(shell, flame, point):
				dark += 1
	assert_gt(lit, 10, "the window lets no light in")
	assert_eq(dark, 0, "the outside keeps the light from %d of %d points of the floor" % [dark, lit])


# The painting's sides and foot thin out into the ground (card #108): a find
# there would thin out with them, and the window would show half of it.
func test_no_find_stands_in_the_painting_s_faded_edges() -> void:
	for stop: StopDef in _stops():
		var pixels := Vector2(stop.layers[0].texture.get_size())
		var size := StopView.Painting.size_of(stop.layers[0])
		for entry: StopFindDef in stop.finds:
			var image := entry.find.texture.get_size()
			var half := Vector2(entry.find.height * image.x / float(image.y), entry.find.height) * 0.5 / size
			var share := Vector2(entry.at) / pixels
			var side := minf(share.x, 1.0 - share.x) - half.x
			var bottom := 1.0 - share.y - half.y
			assert_gt(side, StopView.EDGE_FADE.x, "%s, %s: in a faded side" % [stop.id, entry.find.id])
			assert_gt(bottom, StopView.EDGE_FADE.y, "%s, %s: in the faded foot" % [stop.id, entry.find.id])


func _on_screen_of_the_lantern() -> Rect2:
	var middle := (_carriage.get_node("%Lantern") as Node3D).global_position
	var body := Rect2(_walker.eyes.unproject_position(middle), Vector2.ZERO)
	for corner: int in 8:
		var way := Vector3(1 if corner & 1 else -1, 1 if corner & 2 else -1, 1 if corner & 4 else -1)
		body = body.expand(_walker.eyes.unproject_position(middle + way * LANTERN_HALF))
	return body


# The middle of a find on the painting, in the world.
func _find_point(stop: StopDef, entry: StopFindDef) -> Vector3:
	var layer := stop.layers[0]
	var size := StopView.Painting.size_of(layer)
	var share := Vector2(entry.at) / layer.texture.get_size()
	var foot := StopView.Stage.GROUND_HEIGHT + layer.rise
	return _painting() * Vector3((share.x - 0.5) * size.x, foot + (1.0 - share.y) * size.y, -layer.distance)


# The middle of a find where it hangs in 3D, this far over it.
func _solid_point(stop: StopDef, entry: StopFindDef, over: float) -> Vector3:
	return _painting() * Vector3(entry.model_at.x, StopView.Stage.GROUND_HEIGHT + entry.model_at.y + over, -stop.layers[0].distance)


# Every visitor with a model, as they ride in this place of the step with the carriage
# standing.
func _bodies_on_the_step(place: int) -> Array[StepFigure]:
	var found: Array[StepFigure] = []
	var riders := _carriage.get_node("StepRiders") as StepRiders
	for visitor: VisitorDef in _faces():
		if visitor.body == null:
			continue
		var figure := riders._body(visitor.body, place)
		figure.name = "%s_%d" % [String(visitor.id).get_extension(), place]
		# Each starts its sway where it likes.
		figure.set(&"_time", 0.0)
		add_child_autofree(figure)
		figure.pose()
		found.append(figure)
	assert_gt(found.size(), 0, "nobody has a body")
	return found


# The triangles of a body in its pose.
func _in_the_flesh(figure: StepFigure) -> TriangleMesh:
	var solid := TriangleMesh.new()
	solid.create_from_faces(OnScreen.posed_faces(figure))
	return solid


# Whether the figure of this one on the step, by its drawn pixels, is between two points.
func _before(visitor: VisitorDef, spot: Vector3, from: Vector3, to: Vector3) -> bool:
	var image := visitor.portrait.texture.get_image()
	if image.is_compressed():
		image.decompress()
	var size := Vector2(image.get_size()) * Portrait.PIXEL_SIZE
	var toward := StepRiders.FACING - spot
	var stands := Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.z)), spot + Vector3.UP * size.y * 0.5)
	var hit: Variant = Plane(stands.basis.z, stands.origin).intersects_segment(from, to)
	if hit == null:
		return false
	var on := stands.affine_inverse() * (hit as Vector3)
	var pixel := Vector2i((Vector2(on.x, -on.y) / size + Vector2.ONE * 0.5) * Vector2(image.get_size()))
	return Rect2i(Vector2i.ZERO, image.get_size()).has_point(pixel) and image.get_pixelv(pixel).a > 0.5


# Where the paintings stand, turned to the seat.
func _painting() -> Transform3D:
	var view := _carriage.get_node("StopView") as Node3D
	return view.global_transform * Transform3D(Basis(Vector3.UP, StopView.BEARING), Vector3.ZERO)


func _faces() -> Array[VisitorDef]:
	var faces := Game.content.visitors().filter(func(def: VisitorDef) -> bool: return def.portrait != null)
	assert_gt(faces.size(), 0, "no portrait to look at")
	var typed: Array[VisitorDef] = []
	typed.assign(faces)
	return typed


# A point of the face of a figure whose foot is at `foot`, this far under the eyes.
func _face_point(visitor: VisitorDef, foot: Vector3, pixels: float) -> Vector3:
	var portrait := visitor.portrait
	var down := portrait.eye_rect.get_center().y + pixels
	return foot + Vector3.UP * (portrait.texture.get_height() - down) * Portrait.PIXEL_SIZE


func _sees(point: Vector3) -> bool:
	var eyes := _walker.eyes
	return eyes.is_position_in_frustum(point) and not _hits_cabin(eyes.global_position, point - eyes.global_position)


func _sit_at_the_window() -> void:
	Game.rules.state.post = RunState.POST_WINDOW
	_walker.lock_to(_spot())
	for frame: int in 60:
		_walker.place_eyes(FRAME)


func _spot() -> Node3D:
	return _carriage.call(&"post_spot", RunState.POST_WINDOW) as Node3D


# Each stop of the catalog that has a view.
func _stops() -> Array[StopDef]:
	var stops: Array[StopDef] = []
	for region: RegionDef in Game.content.regions():
		for node: MapNodeDef in region.every_node():
			if node.stop != null and not node.stop.layers.is_empty():
				stops.append(node.stop)
	assert_gt(stops.size(), 0, "no stop to look at")
	return stops


func _stand_looking_at(point: Vector3) -> void:
	_walker.global_position = Vector3(0.1, 0.0, 0.25)
	var at := point - (_walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	_walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	_walker.place_eyes(1.0)


# The stop's share of the picture (x) and of what shows through the opening (y):
# the painting, a cut-out, whose clear parts show the stage's sky, a dome with no
# end (card #188).
func _seen(stop: StopDef) -> Vector2:
	var layer := stop.layers[0]
	var size := StopView.Painting.size_of(layer)
	var foot := StopView.Stage.GROUND_HEIGHT + layer.rise
	var into := _painting().affine_inverse()
	var open := 0
	var painted := 0
	for y: int in GRID.y:
		for x: int in GRID.x:
			var point := (Vector2(x, y) + Vector2.ONE * 0.5) / Vector2(GRID) * Vector2(WorldView.WORLD_SIZE)
			var from := _walker.eyes.project_ray_origin(point)
			var ray := _walker.eyes.project_ray_normal(point)
			if _hits_cabin(from, ray):
				continue
			open += 1
			var eye := into * from
			var ahead := into.basis * ray
			if ahead.z >= 0.0:
				continue
			var at := eye + ahead * ((-layer.distance - eye.z) / ahead.z)
			var share := Vector2(at.x / size.x + 0.5, 1.0 - (at.y - foot) / size.y)
			if not Rect2(0.0, 0.0, 1.0, 1.0).has_point(share):
				continue
			painted += 1
	return Vector2(painted / float(GRID.x * GRID.y), painted / float(maxi(open, 1)))


# The triangles of these parts of the scene, as _parts holds the cabin's.
func _triangles(paths: Array[String]) -> Array[Array]:
	var found: Array[Array] = []
	for path: String in paths:
		var part := _carriage.get_node(path)
		for node: Node in [part] + part.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh != null:
				found.append([mesh.mesh.generate_triangle_mesh(), mesh.global_transform.affine_inverse()])
	return found


# Whether any of them stands between two points.
func _hits(parts: Array[Array], from: Vector3, to: Vector3) -> bool:
	for part: Array in parts:
		var into: Transform3D = part[1]
		if not (part[0] as TriangleMesh).intersect_segment(into * from, into * to).is_empty():
			return true
	return false


func _hits_cabin(from: Vector3, ray: Vector3) -> bool:
	for part: Array in _parts:
		var into: Transform3D = part[1]
		if not (part[0] as TriangleMesh).intersect_ray(into * from, (into.basis * ray).normalized()).is_empty():
			return true
	return false
