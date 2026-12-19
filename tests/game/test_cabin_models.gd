# The cabin's models of card #117 (tools/blender/): the walls, the door, the
# bench, the hatch and the lantern made in Blender replace the boxes and the
# sprite of cards #42 and #76. Their relief must stay clear of what moves or is
# seen through: the door's opening, the windows, the cloth that unrolls over the
# right window (card #98), the back wall behind the bench; and the lantern's
# body must not shadow the light that burns inside it.
#
# Each test reads the triangles of the models as the scene places them.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
# The door's opening, from the scene: x -0.35 to 0.35, up to 1.6, through the
# wall at z -1 (its backing reaches -1.05) and the relief in front of it.
const DOOR_OPENING := AABB(Vector3(-0.349, 0.001, -1.06), Vector3(0.698, 1.598, 0.13))
# Each side window, inside its lining: y 0.87 to 1.43, z -0.08 to 0.43.
const WINDOW_Y := Vector2(0.871, 1.429)
const WINDOW_Z := Vector2(-0.079, 0.429)

var _carriage: Node3D


func before_each() -> void:
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_carriage)


func test_the_door_s_opening_is_clear_of_the_walls() -> void:
	var inside := _points_inside(_faces(_part("Cabin/CabinWalls")), DOOR_OPENING)
	assert_eq(inside, 0, "the walls' relief stands in the door's opening")


func test_the_side_windows_are_clear_of_the_walls() -> void:
	var faces := _faces(_part("Cabin/CabinWalls"))
	for side: float in [-1.0, 1.0]:
		var window := AABB(Vector3(side - 0.06, WINDOW_Y.x, WINDOW_Z.x),
				Vector3(0.12, WINDOW_Y.y - WINDOW_Y.x, WINDOW_Z.y - WINDOW_Z.x))
		assert_eq(_points_inside(faces, window), 0, "the relief closes the %s window" % ("left" if side < 0.0 else "right"))


# The cloth unrolls straight down in front of the right window, over its frame
# and its sill: nothing of the wall may come through it.
# REGRESSÃO — review of #117: read by vertices, the test missed the sill, whose
# corners stand past the cloth's sides; it reads each triangle's box.
func test_the_cloth_comes_down_clear_of_the_window_frame() -> void:
	var cloth := _part("Cabin/WindowCloth")
	var width := ((cloth.get_node("Sheet") as MeshInstance3D).mesh as QuadMesh).size.x
	var drop: float = (cloth.get_script() as Script).get_script_constant_map()[&"DROP"]
	var region := AABB(Vector3(0.0, cloth.global_position.y - drop, cloth.global_position.z - width / 2.0),
			Vector3(2.0, drop, width))
	# By each triangle's box: the sill's front has its corners past the cloth's
	# sides, and only its middle stands behind it.
	var nearest := INF
	var faces := _faces(_part("Cabin/CabinWalls"))
	for i: int in range(0, faces.size(), 3):
		var box := _bounds(faces.slice(i, i + 3), Transform3D.IDENTITY)
		if box.intersects(region):
			nearest = minf(nearest, box.position.x)
	assert_lt(nearest, INF, "no wall behind the cloth")
	assert_gt(nearest - cloth.global_position.x, 0.005, "the window's frame pokes through the cloth")


# REGRESSÃO — review of #117: rolled up, the cloth is a roll tied over the
# window (card #98), at its full radius, and it sank 1.6 cm into the rail and
# the frame over the window: nothing of the wall may sink into it.
func test_the_rolled_cloth_is_clear_of_the_wall() -> void:
	var cloth := _part("Cabin/WindowCloth")
	var roll := cloth.get_node("Roll") as MeshInstance3D
	var radius: float = (cloth.get_script() as Script).get_script_constant_map()[&"ROLL_FULL"]
	var half_length := (roll.mesh as CylinderMesh).height / 2.0
	var axis := roll.global_position
	var inside := 0
	for point: Vector3 in _faces(_part("Cabin/CabinWalls")):
		var across := Vector2(point.x - axis.x, point.y - axis.y).length()
		if across < radius and absf(point.z - axis.z) < half_length:
			inside += 1
	assert_eq(inside, 0, "the wall sinks into the rolled cloth")


func test_the_door_hangs_from_its_hinge_across_the_opening() -> void:
	var hinge := _part("%DoorHinge")
	var box := _bounds(_faces(_part("%DoorHinge/DoorLeaf")), hinge.global_transform.affine_inverse())
	assert_almost_eq(box.position.x, 0.0, 0.04, "the leaf does not start at the hinge")
	# REGRESSÃO — review of #117: the knuckles stood behind the hinge's axis and
	# sank into the casing, and the bolt past the free edge cut through it.
	assert_gte(box.position.x, -0.001, "the ironwork sinks into the casing behind the hinge")
	assert_almost_eq(box.end.x, 0.7, 0.04, "the leaf does not reach across the opening")
	# The door swings out: iron past the free edge cuts through the frame as it opens
	assert_lte(box.end.x, 0.7, "the ironwork sticks out past the leaf's free edge")
	assert_almost_eq(box.position.y, 0.0, 0.02, "the leaf does not stand on the floor")
	assert_almost_eq(box.end.y, 1.6, 0.02, "the leaf is not as tall as the opening")
	assert_lt(box.end.z, 0.08, "the leaf's ironwork sticks out into the cabin")


func test_the_hatch_hangs_under_the_roof_over_its_pick() -> void:
	var hatch := _part("Cabin/Hatch")
	var box := _bounds(_faces(hatch), Transform3D.IDENTITY)
	assert_lte(box.end.y, 1.9 + 0.001, "the hatch goes into the roof")
	assert_gt(box.position.y, 1.7, "the hatch hangs too low")
	var pick := _part("%HatchPick")
	assert_true(box.grow(0.01).has_point(pick.global_position), "the sight finds no hatch where it hangs")


# REGRESSÃO — review of #117: the relief behind the bench was a number in the
# test, with no room left, only the left side was checked, and the collision
# stayed 4.5 cm off the model.
func test_the_bench_stands_clear_of_the_back_wall() -> void:
	var box := _bounds(_faces(_part("Cabin/Bench")), Transform3D.IDENTITY)
	# The nearest the back wall's relief comes, behind the bench
	var behind := AABB(Vector3(box.position.x, 0.0, 0.9), Vector3(box.size.x, box.end.y, 0.2))
	var relief := INF
	for point: Vector3 in _faces(_part("Cabin/CabinWalls")):
		if behind.has_point(point):
			relief = minf(relief, point.z)
	assert_lt(box.end.z, relief, "the bench sinks into the back wall's relief")
	assert_almost_eq(box.position.y, 0.0, 0.01, "the bench does not stand on the floor")
	assert_gte(box.position.x, -0.8 - 0.001, "the bench is wider than its place")
	assert_lte(box.end.x, 0.8 + 0.001, "the bench is wider than its place")
	# The walker bumps into the box under Walls: it stands where the bench is seen
	var collision := _part("Cabin/Walls/Bench") as CollisionShape3D
	var shape := collision.global_transform * AABB(-(collision.shape as BoxShape3D).size / 2.0, (collision.shape as BoxShape3D).size)
	assert_almost_eq(shape.get_center().z, box.get_center().z, 0.03, "the bench is not where it collides")


# The lantern's light burns inside its body (card #57) and casts the cabin's
# shadows: the glass and the roof must not shadow it, and the flame on the
# wick is the game's, the one place with the red accent.
func test_the_lantern_casts_no_shadow_and_burns_the_game_s_flame() -> void:
	var lantern := _part("%Lantern")
	for part: Node in lantern.find_children("*", "GeometryInstance3D", true, false):
		assert_eq((part as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"%s shadows the lantern's light" % part.name)
	var body := lantern.get_node("LanternBody") as Node3D
	var flame := _part("%LanternFlame") as MeshInstance3D
	assert_eq(body.position, flame.position, "the flame is off the wick")
	# REGRESSÃO — review of #117: the glass is see-through and drawn over what
	# is behind it; the flame came before it and showed half as bright, browned.
	var flame_material := (flame.mesh as PrimitiveMesh).material as BaseMaterial3D
	assert_ne(flame_material.transparency, BaseMaterial3D.TRANSPARENCY_DISABLED, "the flame is drawn before the glass")
	assert_gt(flame_material.render_priority, 0, "the flame is drawn before the glass")
	for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
		var surfaces := (mesh as MeshInstance3D).mesh
		for i: int in surfaces.get_surface_count():
			var material := surfaces.surface_get_material(i) as BaseMaterial3D
			assert_false(material.emission_enabled, "the lantern's %s glows on its own" % material.resource_name)


func _part(path: String) -> Node3D:
	var node := _carriage.get_node_or_null(path) as Node3D
	assert_not_null(node, "no %s in the cabin" % path)
	return node


# The triangles of every mesh under a node, three points each, where the scene
# puts them.
func _faces(node: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for part: Node in meshes:
		var mesh := part as MeshInstance3D
		for point: Vector3 in mesh.mesh.get_faces():
			points.append(mesh.global_transform * point)
	return points


# The points of the triangles, and the middle of each of them, inside a box: a
# big triangle across the box with its corners outside still has its middle in.
func _points_inside(faces: PackedVector3Array, box: AABB) -> int:
	var count := 0
	for i: int in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		for point: Vector3 in [faces[i], faces[i + 1], faces[i + 2], middle]:
			if box.has_point(point):
				count += 1
	return count


func _bounds(faces: PackedVector3Array, into: Transform3D) -> AABB:
	var box := AABB(into * faces[0], Vector3.ZERO)
	for point: Vector3 in faces:
		box = box.expand(into * point)
	return box
