# Where a 3D model covers the screen and the world, for the tests that check what
# it hides or goes through (the fist that holds the lantern, card #120).
#
# Why the triangles: a bounding box is fatter than a slanted model all along it,
# and covered finds the model leaves in sight. The convex hull of the
# triangles on screen is still a little fatter than the model where it bends, so
# a point left outside is surely in sight. Left out on purpose: the exact outline.
extends RefCounted

## Nearer than this to the eyes a vertex is left out: just in front of them it
## projects far off the screen, and behind them anywhere.
const NEAREST := 0.1


## The vertices of the meshes under `model`, in the world.
static func vertices(model: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			for vertex: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				points.append(mesh.global_transform * vertex)
	return points


## Where the triangles of the meshes under `model` cross the plane x = `x`, in
## the world: a long face has no vertex in a wall it goes through.
static func section(model: Node3D, x: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for edge: PackedVector3Array in _edges(model):
		var a := edge[0]
		var b := edge[1]
		if (a.x - x) * (b.x - x) < 0.0:
			points.append(a.lerp(b, (x - a.x) / (b.x - a.x)))
	return points


## The convex hull, in screen pixels, of the triangles under `model` in front of
## the eyes, each one cut where it passes them: dropping the far vertices of a
## face that runs past the eyes' plane dropped the whole face (the sleeve the
## fist had at first, card #120).
static func hull(model: Node3D, eyes: Camera3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	var to_eyes := eyes.global_transform.affine_inverse()
	for edge: PackedVector3Array in _edges(model):
		var a := to_eyes * edge[0]
		var b := to_eyes * edge[1]
		var depth_a := -a.z - NEAREST
		var depth_b := -b.z - NEAREST
		if depth_a >= 0.0:
			points.append(eyes.unproject_position(edge[0]))
		if depth_a * depth_b < 0.0:
			points.append(eyes.unproject_position(edge[0].lerp(edge[1], depth_a / (depth_a - depth_b))))
	return Geometry2D.convex_hull(points)


# Every edge of every triangle under `model`, in the world, as [from, to].
static func _edges(model: Node3D) -> Array[PackedVector3Array]:
	var edges: Array[PackedVector3Array] = []
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(corners.size()))
			for first: int in range(0, order.size(), 3):
				for side: int in 3:
					edges.append(PackedVector3Array([
						mesh.global_transform * corners[order[first + side]],
						mesh.global_transform * corners[order[first + (side + 1) % 3]],
					]))
	return edges


## Whether a point of the world is inside a box of the cabin's furniture, as the
## carriage reads them (Cabin/Furniture, card #128).
static func in_furniture(carriage: Node3D, point: Vector3) -> bool:
	for box: AABB in carriage.get(&"_furniture"):
		if box.has_point(point):
			return true
	return false


## How many triangles of the meshes under `model` go into a box of the world: a
## long face crosses it with no vertex inside.
static func triangles_in(model: Node3D, box: AABB) -> int:
	var sides: Array[Plane] = [
		Plane(Vector3.RIGHT, box.end.x), Plane(Vector3.UP, box.end.y), Plane(Vector3.BACK, box.end.z),
		Plane(Vector3.LEFT, -box.position.x), Plane(Vector3.DOWN, -box.position.y), Plane(Vector3.FORWARD, -box.position.z),
	]
	var inside := 0
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not (mesh.global_transform * mesh.get_aabb()).intersects(box):
			continue
		var faces := mesh.global_transform * mesh.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var piece := faces.slice(i, i + 3)
			for side: Plane in sides:
				piece = Geometry3D.clip_polygon(piece, side)
				if piece.is_empty():
					break
			if not piece.is_empty():
				inside += 1
	return inside


## The triangles of the skinned meshes under `model`, in the world, in the pose their
## bones have now: three points each. The engine poses them only on the graphics card.
static func posed_faces(model: Node3D) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin == null or mesh.layers == WorldView.ACCENT_LAYER:
			continue
		var bones := mesh.get_node(mesh.skeleton) as Skeleton3D
		var poses: Array[Transform3D] = []
		for bind: int in mesh.skin.get_bind_count():
			var bone := bones.find_bone(mesh.skin.get_bind_name(bind)) if mesh.skin.get_bind_name(bind) != &"" else mesh.skin.get_bind_bone(bind)
			poses.append(bones.global_transform * bones.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for surface: int in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var by: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var each := by.size() / points.size()
			var posed := PackedVector3Array()
			posed.resize(points.size())
			for index: int in points.size():
				var at := Vector3.ZERO
				for share: int in range(index * each, (index + 1) * each):
					if weights[share] > 0.0:
						at += poses[by[share]] * points[index] * weights[share]
				posed[index] = at
			for corner: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				faces.append(posed[corner])
	return faces
