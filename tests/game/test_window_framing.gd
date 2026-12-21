# What the right window shows of a stop (card #108): the player's eyes were at
# the top edge of the opening, so walking the cabin showed only the ground
# outside, and the window's post looked at the window's front edge, with half of
# the picture on the wall and the bare ground under the painting. These throw
# rays from the camera through the cabin's own models to the painting of every
# stop of the real catalog, so moving the eyes, the post, the window or a
# painting fails here.
# Left out on purpose: the paintings' own empty parts, which are the art's
# (card #106), and what hangs in front of the view (the lantern, the crowd).
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const Portrait := preload("res://game/door/portrait.gd")
const FRAME := 1.0 / 30.0
## Rays across and down the picture.
const GRID := Vector2i(48, 27)
## The stop's least share of the picture at the window's post, and of what shows
## through the opening there: no bare ground under it and no end of the sky.
const POST_PICTURE := 0.75
const POST_OPENING := 0.98
## Its least share of the opening for a player standing in the middle of the
## cabin. The rest is the ground in front of it, which has no painting.
const STANDING_OPENING := 0.6
## From the eyes to the brow, and to the chin, in the portraits' pixels.
const FACE_PIXELS := 18.0
## The middle of the window's opening (tools/blender/cabin.py).
const WINDOW_MIDDLE := Vector3(1.0, 1.15, 0.175)

var _carriage: Node3D
var _walker: CabinWalker
# The parts of the cabin in the way of a ray: [triangles, world to part].
var _parts: Array[Array] = []


func before_each() -> void:
	var window := SubViewport.new()
	window.size = WorldView.WORLD_SIZE
	add_child_autofree(window)
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	window.add_child(_carriage)
	_walker = _carriage.get_node("Walker")
	_walker.set_process(false)
	_parts.clear()
	for path: String in ["Cabin/CabinWalls", "Cabin/WindowCloth"]:
		var part := _carriage.get_node(path)
		for node: Node in part.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.is_visible_in_tree():
				_parts.append([mesh.mesh.generate_triangle_mesh(), mesh.global_transform.affine_inverse()])


func test_the_window_s_post_fills_the_view_with_each_stop() -> void:
	_sit_at_the_window()
	var stops := _stops()
	for stop: StopDef in stops:
		var seen := _seen(stop, stops[stop])
		assert_gte(seen.x, POST_PICTURE, "%s: share of the picture" % stop.id)
		assert_gte(seen.y, POST_OPENING, "%s: share of the opening" % stop.id)


func test_a_player_on_foot_sees_the_stop_through_the_window() -> void:
	_stand_looking_at(WINDOW_MIDDLE)
	var stops := _stops()
	for stop: StopDef in stops:
		assert_gte(_seen(stop, stops[stop]).y, STANDING_OPENING, "%s: share of the opening" % stop.id)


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
	_walker.lock_to(_spot())
	for frame: int in 60:
		_walker.place_eyes(FRAME)


func _spot() -> Node3D:
	return _carriage.call(&"post_spot", RunState.POST_WINDOW) as Node3D


# Each stop of the catalog and the stage of its region.
func _stops() -> Dictionary[StopDef, StageDef]:
	var stops: Dictionary[StopDef, StageDef] = {}
	for region: RegionDef in Game.content.regions():
		for node: MapNodeDef in region.map.nodes:
			if node.stop != null and not node.stop.layers.is_empty():
				stops[node.stop] = region.stage
	assert_gt(stops.size(), 0, "no stop to look at")
	return stops


func _stand_looking_at(point: Vector3) -> void:
	_walker.global_position = Vector3(0.1, 0.0, 0.25)
	var at := point - (_walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	_walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	_walker.place_eyes(1.0)


# The stop's share of the picture (x) and of what shows through the opening (y):
# the painting, a cut-out, with the stage's sky behind its clear parts. The sky's
# panel ends at the side, where the dome cuts it, and left a flat strip there.
func _seen(stop: StopDef, stage: StageDef) -> Vector2:
	var layer := stop.layers[0]
	var size := StopView.Painting.size_of(layer)
	var view := _carriage.get_node("StopView") as Node3D
	var painting := view.global_transform * Transform3D(Basis(Vector3.UP, StopView.BEARING), Vector3.ZERO)
	var image := layer.texture.get_image()
	if image.is_compressed():
		image.decompress()
	var foot := StopView.Stage.GROUND_HEIGHT + layer.rise
	var into := painting.affine_inverse()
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
			if image.get_pixelv(Vector2i(share * Vector2(image.get_size()))).a > 0.5 or _shows_sky(from, ray, stage):
				painted += 1
	return Vector2(painted / float(GRID.x * GRID.y), painted / float(maxi(open, 1)))


func _shows_sky(from: Vector3, ray: Vector3, stage: StageDef) -> bool:
	if ray.x <= 0.0:
		return false
	var distance := stage.fog_end * StopView.Stage.SKY_PAST_FOG
	var height := 2.0 * distance * tan(StopView.Stage.SKY_HALF_ANGLE)
	var width := height * stage.sky.get_width() / float(stage.sky.get_height())
	var at := from + ray * ((distance - from.x) / ray.x)
	return absf(at.z) < width * 0.5 and at.y < StopView.Stage.GROUND_HEIGHT + height and at.length() < distance * 2.0


func _hits_cabin(from: Vector3, ray: Vector3) -> bool:
	for part: Array in _parts:
		var into: Transform3D = part[1]
		if not (part[0] as TriangleMesh).intersect_ray(into * from, (into.basis * ray).normalized()).is_empty():
			return true
	return false
