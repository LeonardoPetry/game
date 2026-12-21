# Where a 3D model covers the screen and the world, for the tests that check what
# it hides or goes through (the arm that holds the lantern, card #120).
#
# Why the vertices: a bounding box gave the slim forearm the fist's width all
# along it, and covered finds the arm leaves in sight. The convex hull of the
# vertices on screen is still a little fatter than the model where it bends, so a
# point left outside is surely in sight. Left out on purpose: the exact outline.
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
## the world: a long face, like the sleeve's, has no vertex in a wall it goes
## through.
static func section(model: Node3D, x: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(corners.size()))
			for first: int in range(0, order.size(), 3):
				for side: int in 3:
					var a := mesh.global_transform * corners[order[first + side]]
					var b := mesh.global_transform * corners[order[first + (side + 1) % 3]]
					if (a.x - x) * (b.x - x) < 0.0:
						points.append(a.lerp(b, (x - a.x) / (b.x - a.x)))
	return points


## The convex hull, in screen pixels, of the vertices under `model` in front of
## the eyes.
static func hull(model: Node3D, eyes: Camera3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	var to_eyes := eyes.global_transform.affine_inverse()
	for at: Vector3 in vertices(model):
		if -(to_eyes * at).z >= NEAREST:
			points.append(eyes.unproject_position(at))
	return Geometry2D.convex_hull(points)
