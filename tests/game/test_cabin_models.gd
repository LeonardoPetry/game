# The cabin's models of card #117 (tools/blender/): the walls, the door, the
# bench, the hatch, the lantern and the periscope (card #124) made in Blender
# replace the boxes and the sprite of cards #42 and #76. Their relief must stay clear of what moves or is
# seen through: the door's opening, the windows, the cloths that unroll over the
# windows (cards #98 and #127), the back wall behind the bench; and the lantern's
# body must not shadow the light that burns inside it. The furniture (card #128)
# must stand where the walker bumps into it.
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

# The models that wear surfaces (card #123), and the metres one repetition of a
# surface covers: the floor's, whose texture has as many pixels.
const SURFACED: Array[String] = ["Cabin/CabinWalls", "%DoorHinge/DoorLeaf", "Cabin/Hatch", "Cabin/Bench", "Cabin/Periscope/Body", "Cabin/FurnitureModel"]
const SURFACE_METRES := 2.0
const PALETTE := "res://assets/graphics/palette/palette.png"
# The left wall seen as the right one.
const MIRRORED := Transform3D(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3.ZERO)

# Half the cabin's width and where its back wall stands (tools/blender/cabin.py).
const HALF := 1.2
const BACK := 3.8

var _carriage: Node3D
var _saved_rules: RunRules


# The cabin asks the run whether its door stands open: with none, it is shut, whatever run
# another file left (card #219).
func before_all() -> void:
	_saved_rules = Game.rules
	Game.rules = null


func after_all() -> void:
	Game.rules = _saved_rules


func before_each() -> void:
	_carriage = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_carriage)


func test_the_door_s_opening_is_clear_of_the_walls() -> void:
	var inside := _points_inside(_faces(_part("Cabin/CabinWalls")), DOOR_OPENING)
	assert_eq(inside, 0, "the walls' relief stands in the door's opening")


func test_the_side_windows_are_clear_of_the_walls() -> void:
	var faces := _faces(_part("Cabin/CabinWalls"))
	for side: float in [-1.0, 1.0]:
		var window := AABB(Vector3(side * HALF - 0.06, WINDOW_Y.x, WINDOW_Z.x),
				Vector3(0.12, WINDOW_Y.y - WINDOW_Y.x, WINDOW_Z.y - WINDOW_Z.x))
		assert_eq(_points_inside(faces, window), 0, "the relief closes the %s window" % ("left" if side < 0.0 else "right"))


# The cloth unrolls straight down in front of the right window, over its frame
# and its sill: nothing of the wall may come through it.
# REGRESSÃO — review of #117: read by vertices, the test missed the sill, whose
# corners stand past the cloth's sides; it reads each triangle's box.
func test_the_cloth_comes_down_clear_of_the_window_frame() -> void:
	_assert_comes_down_clear("Cabin/WindowCloth", Transform3D.IDENTITY)


# The left one too (card #127): the walls mirrored, so it reads as the right.
func test_the_left_cloth_comes_down_clear_of_the_window_frame() -> void:
	_assert_comes_down_clear("Cabin/LeftWindowCloth", MIRRORED)


func _assert_comes_down_clear(path: String, into: Transform3D) -> void:
	var cloth := _part(path)
	var at := into * cloth.global_position
	var width := ((cloth.get_node("Sheet") as MeshInstance3D).mesh as QuadMesh).size.x
	var drop: float = (cloth.get_script() as Script).get_script_constant_map()[&"DROP"]
	var region := AABB(Vector3(0.0, at.y - drop, at.z - width / 2.0),
			Vector3(2.0, drop, width))
	# By each triangle's box: the sill's front has its corners past the cloth's
	# sides, and only its middle stands behind it.
	var nearest := INF
	var faces := _faces(_part("Cabin/CabinWalls"))
	for i: int in range(0, faces.size(), 3):
		var box := _bounds(faces.slice(i, i + 3), into)
		if box.intersects(region):
			nearest = minf(nearest, box.position.x)
	assert_lt(nearest, INF, "no wall behind the cloth")
	assert_gt(nearest - at.x, 0.005, "the window's frame pokes through the cloth")


# REGRESSÃO — review of #117: rolled up, the cloth is a roll tied over the
# window (card #98), at its full radius, and it sank 1.6 cm into the rail and
# the frame over the window: nothing of the wall may sink into it.
func test_the_rolled_cloth_is_clear_of_the_wall() -> void:
	_assert_rolled_clear("Cabin/WindowCloth")


func test_the_left_rolled_cloth_is_clear_of_the_wall() -> void:
	_assert_rolled_clear("Cabin/LeftWindowCloth")


func _assert_rolled_clear(path: String) -> void:
	var cloth := _part(path)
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


# Card #124: the periscope hangs from the roof with its eyepiece at the height of
# the eyes that stop at it, and the sight finds it where it is seen.
func test_the_periscope_hangs_from_the_roof_with_its_eyepiece_at_the_eyes() -> void:
	var faces := _faces(_part("Cabin/Periscope/Body"))
	var box := _bounds(faces, Transform3D.IDENTITY)
	assert_almost_eq(box.end.y, 1.9, 0.002, "the flange is off the roof")
	var spot := _part("%PeriscopeSpot").global_position
	# The cup is what comes nearest the face, under the flange: its middle is
	# where the eyes look
	var cup := PackedVector3Array()
	for point: Vector3 in faces:
		if point.y < 1.85 and point.z > box.end.z - 0.01:
			cup.append(point)
	var middle := _bounds(cup, Transform3D.IDENTITY).get_center()
	assert_almost_eq(middle.x, spot.x, 0.005, "the eyepiece is beside the eyes")
	assert_almost_eq(middle.y, spot.y, 0.005, "the eyepiece is over or under the eyes")
	var shape := _part("%PeriscopePick").get_node("Shape") as CollisionShape3D
	var size := (shape.shape as BoxShape3D).size
	var pick := AABB(shape.global_position - size / 2.0, size)
	# The top 5 cm are the flange and its socket, against the roof; the grips go
	# past the sight's box by a centimetre
	for point: Vector3 in faces:
		if point.y < 1.85 and not pick.grow(0.02).has_point(point):
			fail_test("the sight does not find the periscope at %s, where it is seen" % point)
			return


# The eyes stop in front of it and come back from it, and the player walks under
# it with no collision: in neither may the picture cut through it.
func test_the_periscope_is_clear_of_the_eyes_at_it_and_under_it() -> void:
	var box := _bounds(_faces(_part("Cabin/Periscope/Body")), Transform3D.IDENTITY)
	var near := (_carriage.get_node("Walker") as CabinWalker).eyes.near
	assert_lte(box.end.z, _part("%PeriscopeSpot").global_position.z - near + 0.0001, "the eyes at the periscope are inside its cup")
	assert_gt(box.position.y, CabinWalker.EYE_HEIGHT + 2.0 * near, "whoever walks under it goes through it")


# REGRESSÃO — review of #117: the relief behind the bench was a number in the
# test, with no room left, only the left side was checked, and the collision
# stayed 4.5 cm off the model.
func test_the_bench_stands_clear_of_the_back_wall() -> void:
	var box := _bounds(_faces(_part("Cabin/Bench")), Transform3D.IDENTITY)
	# The nearest the back wall's relief comes, behind the bench
	var behind := AABB(Vector3(box.position.x, 0.0, BACK - 0.1), Vector3(box.size.x, box.end.y, 0.2))
	var relief := INF
	for point: Vector3 in _faces(_part("Cabin/CabinWalls")):
		if behind.has_point(point):
			relief = minf(relief, point.z)
	assert_lt(relief, INF, "no relief found: the test looks where the wall is not")
	assert_lt(box.end.z, relief, "the bench sinks into the back wall's relief")
	assert_almost_eq(box.position.y, 0.0, 0.01, "the bench does not stand on the floor")
	assert_gte(box.position.x, -0.8 - 0.001, "the bench is wider than its place")
	assert_lte(box.end.x, 0.8 + 0.001, "the bench is wider than its place")
	# The walker bumps into the box under Walls: it stands where the bench is seen
	var collision := _part("Cabin/Walls/Bench") as CollisionShape3D
	var shape := collision.global_transform * AABB(-(collision.shape as BoxShape3D).size / 2.0, (collision.shape as BoxShape3D).size)
	assert_almost_eq(shape.get_center().z, box.get_center().z, 0.03, "the bench is not where it collides")


# The furniture (card #128) is where the walker bumps into it, no more than the
# relief of its handles past its boxes; the hanging things and the rug, which
# nobody bumps into, stay out of the aisle or under the feet.
func test_the_furniture_stands_inside_its_boxes_and_leaves_the_aisle_free() -> void:
	var boxes: Array[AABB] = []
	for node: Node in _part("Cabin/Furniture").get_children():
		var piece := node as CollisionShape3D
		var size := (piece.shape as BoxShape3D).size
		boxes.append((piece.global_transform * AABB(-size / 2.0, size)).grow(0.02))
	var stray := {}
	for node: Node in _part("Cabin/FurnitureModel").find_children("*", "MeshInstance3D", true, false):
		# The accent's cover wears its piece's mesh and is never seen (card #97).
		if node.name == &"AccentCover":
			continue
		for point: Vector3 in _faces(node as Node3D):
			if point.y < 0.03 or boxes.any(func(box: AABB) -> bool: return box.has_point(point)):
				continue
			# What hangs from the roof, over the bunk and the workbench
			if String(node.name).begins_with("sway_") and absf(point.x) > 0.7 and point.y > 1.3 and point.z > 1.0 and point.z < 2.76:
				continue
			stray[node.name] = point
	assert_eq(stray, {}, "furniture where the walker goes through it")


# REGRESSÃO — review of #128: a page of the open book and the sheet folded over the
# blanket faced down, and were not drawn from above. What is made of a single
# sheet shows both its sides.
func test_the_cloths_and_the_pages_show_from_both_sides() -> void:
	var sheets := {}
	for node: Node in _part("Cabin/FurnitureModel").find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for index: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(index) as BaseMaterial3D
			var tone := material.resource_name.get_slice("__", material.resource_name.get_slice_count("__") - 1)
			if tone in ["blanket", "patch", "linen", "paper"]:
				sheets[tone] = material.cull_mode
	assert_eq(sheets.size(), 4, "a sheet's material is missing: %s" % [sheets.keys()])
	for tone: String in sheets:
		assert_eq(sheets[tone], BaseMaterial3D.CULL_DISABLED, "%s shows one side only" % tone)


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


# Card #123: the texture comes from the import script, by the material's name; a
# model imported without it goes back to flat and too light tones in silence.
func test_the_wood_the_metals_and_the_leather_wear_their_surface() -> void:
	var worn := {}
	for path: String in SURFACED:
		for surface: Dictionary in _surfaces(_part(path)):
			var material: BaseMaterial3D = surface.material
			var kind := material.resource_name.get_slice("__", 0)
			worn[kind] = true
			assert_not_null(material.albedo_texture, "%s of %s has no texture" % [material.resource_name, path])
			if material.albedo_texture == null:
				continue
			assert_eq(material.albedo_texture.resource_path, "res://assets/graphics/cabin/surface_%s.png" % kind)
			assert_eq(material.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s is blurred" % material.resource_name)
			var image := material.albedo_texture.get_image()
			assert_false(image.has_mipmaps() or image.is_compressed(), "the import changes the %s texture" % kind)
	assert_eq_deep(worn, {"wood": true, "iron": true, "leather": true, "brass": true})


# REGRESSÃO — review of #123: the rivets on the straps wore the iron's surface;
# smaller than its pixels, neighbours took one at random and came out unlike.
func test_the_rivets_stay_in_their_flat_tone() -> void:
	for path: String in ["%DoorHinge/DoorLeaf", "Cabin/Hatch", "Cabin/Periscope/Body"]:
		var plain := 0
		for part: Node in _part(path).find_children("*", "MeshInstance3D", true, false):
			# The accent's cover wears the same mesh and is never seen (card #97).
			if part.name == &"AccentCover":
				continue
			var mesh := (part as MeshInstance3D).mesh
			for i: int in mesh.get_surface_count():
				var material := mesh.surface_get_material(i) as BaseMaterial3D
				if material.resource_name == "rivet":
					plain += 1
					assert_null(material.albedo_texture, "the rivets of %s wear a texture" % path)
		assert_eq(plain, 1, "%s has no plain rivets" % path)


# REGRESSÃO — review of #124: the clamps' ears, the hinges and the grips' ferrules
# wore a surface whose pixel (1.6 cm) is as big as they are: each took one at
# random, and the left one came out unlike the right.
func test_the_periscope_s_small_pieces_wear_no_surface() -> void:
	var pixel := SURFACE_METRES / 128.0
	var pieces := 0
	for surface: Dictionary in _surfaces(_part("Cabin/Periscope/Body")):
		for piece: AABB in _pieces(surface):
			pieces += 1
			assert_gt(piece.get_longest_axis_size(), 2.0 * pixel,
					"%s wears a surface on a piece at %s" % [(surface.material as Material).resource_name, piece.get_center()])
	assert_gt(pieces, 5, "no piece measured")


# REGRESSÃO — card #123, seen by Leonardo: with the lantern out the buttoning is
# not seen, and the leather's stains, at a spread of 0.2, looked like dirt.
func test_the_leather_s_stains_stay_faint() -> void:
	var image := (load("res://assets/graphics/cabin/surface_leather.png") as Texture2D).get_image()
	var mean := _linear_mean(image)
	var spread := 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			spread += pow(image.get_pixel(x, y).srgb_to_linear().r - mean, 2.0)
	spread = sqrt(spread / (image.get_width() * image.get_height())) / mean
	assert_between(spread, 0.05, 0.13, "the leather's contrast")


# The texture darkens, and the model's tone makes up for it: on average the part
# is a tone of the palette, as it was when flat.
func test_under_its_surface_a_part_keeps_its_palette_tone() -> void:
	var tones := (load(PALETTE) as Texture2D).get_image()
	var means := {}
	for path: String in SURFACED:
		for surface: Dictionary in _surfaces(_part(path)):
			var material: BaseMaterial3D = surface.material
			var texture := material.albedo_texture
			assert_not_null(texture, "%s of %s has no texture" % [material.resource_name, path])
			if texture == null:
				continue
			if not means.has(texture):
				means[texture] = _linear_mean(texture.get_image())
			var seen := material.albedo_color.srgb_to_linear() * float(means[texture])
			var off := INF
			for x: int in tones.get_width():
				var tone := tones.get_pixel(x, 0).srgb_to_linear()
				off = minf(off, maxf(absf(seen.r - tone.r), maxf(absf(seen.g - tone.g), absf(seen.b - tone.b))))
			assert_lt(off, 0.002, "%s of %s is off the palette" % [material.resource_name, path])


func test_the_surfaces_have_pixels_the_size_of_the_floor_s() -> void:
	var floor_mesh := _part("Cabin/Floor") as MeshInstance3D
	var floor_material := floor_mesh.get_active_material(0) as BaseMaterial3D
	assert_almost_eq(floor_material.uv1_scale.x, 1.0 / SURFACE_METRES, 0.001)
	for path: String in SURFACED:
		var checked := 0
		for surface: Dictionary in _surfaces(_part(path)):
			var texture := (surface.material as BaseMaterial3D).albedo_texture
			assert_not_null(texture, "%s wears no texture" % path)
			if texture == null:
				continue
			assert_eq(texture.get_width(), floor_material.albedo_texture.get_width())
			for t: Dictionary in _uv_triangles(surface):
				# Seen straight on: a slanted side is stretched, by up to 1.7.
				if (t.normal as Vector3).abs()[(t.normal as Vector3).abs().max_axis_index()] < 0.999 or t.area < 0.0001:
					continue
				checked += 1
				var ratio: float = t.uv_area * SURFACE_METRES * SURFACE_METRES / t.area
				if absf(ratio - 1.0) > 0.05:
					fail_test("%s: pixels off the floor's size (%.2f)" % [path, ratio])
					return
		assert_gt(checked, 10, "nothing measured in %s" % path)


# The texture's vertical is the grain: it stands on the door's planks and lies
# down on the lintel over them.
func test_the_grain_runs_along_each_piece() -> void:
	assert_true(_grain_follows("%DoorHinge/DoorLeaf", AABB(Vector3(-0.3, 0.1, -1.1), Vector3(0.6, 1.4, 0.2)), Vector3.UP))
	assert_true(_grain_follows("Cabin/CabinWalls", AABB(Vector3(-0.4, 1.712, -0.95), Vector3(0.8, 0.026, 0.03)), Vector3.RIGHT))


func _grain_follows(path: String, region: AABB, along: Vector3) -> bool:
	var seen := 0
	for surface: Dictionary in _surfaces(_part(path)):
		if not (surface.material as Material).resource_name.begins_with("wood"):
			continue
		for t: Dictionary in _uv_triangles(surface):
			if (t.normal as Vector3).abs().z < 0.999 or t.area < 0.001 or not region.has_point(t.middle):
				continue
			seen += 1
			for i: int in 3:
				var step: Vector3 = t.points[(i + 1) % 3] - t.points[i]
				var v: float = absf(t.uvs[(i + 1) % 3].y - t.uvs[i].y) * SURFACE_METRES
				if absf(v - absf(step.dot(along))) > 0.005:
					return false
	assert_gt(seen, 0, "no wood measured in %s" % path)
	return seen > 0


# The surfaces of a model that wear a texture, by the name of their material.
func _surfaces(node: Node3D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for part: Node in meshes:
		var mesh := part as MeshInstance3D
		for i: int in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i)
			if material.resource_name.contains("__"):
				found.append({"material": material, "arrays": mesh.mesh.surface_get_arrays(i), "at": mesh.global_transform})
	assert_false(found.is_empty(), "%s wears no surface" % node.name)
	return found


func _uv_triangles(surface: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vertices: PackedVector3Array = surface.arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = surface.arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = surface.arrays[Mesh.ARRAY_INDEX]
	var at: Transform3D = surface.at
	for i: int in range(0, index.size(), 3):
		var p: Array[Vector3] = []
		var uv: Array[Vector2] = []
		for k: int in 3:
			p.append(at * vertices[index[i + k]])
			uv.append(uvs[index[i + k]])
		var cross := (p[1] - p[0]).cross(p[2] - p[0])
		out.append({
			"points": p, "uvs": uv, "normal": cross.normalized(), "area": cross.length() / 2.0,
			"uv_area": absf((uv[1] - uv[0]).cross(uv[2] - uv[0])) / 2.0, "middle": (p[0] + p[1] + p[2]) / 3.0,
		})
	return out


# The box of each separate piece of a surface: triangles that share a corner's
# place are one piece (the corners themselves are split at the texture's seams).
func _pieces(surface: Dictionary) -> Array[AABB]:
	var vertices: PackedVector3Array = surface.arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = surface.arrays[Mesh.ARRAY_INDEX]
	var piece_of: Dictionary[Vector3i, int] = {}
	var corners: Dictionary[int, Array] = {}
	for i: int in range(0, index.size(), 3):
		var joined := i
		corners[i] = []
		for k: int in 3:
			var at := Vector3i((vertices[index[i + k]] * 100000.0).round())
			var other: int = piece_of.get(at, joined)
			if other != joined:
				for corner: Vector3i in corners[joined]:
					piece_of[corner] = other
				corners[other].append_array(corners[joined])
				corners.erase(joined)
				joined = other
			piece_of[at] = joined
			corners[joined].append(at)
	var boxes: Array[AABB] = []
	for piece: Array in corners.values():
		var box := AABB(Vector3(piece[0] as Vector3i) / 100000.0, Vector3.ZERO)
		for corner: Vector3i in piece:
			box = box.expand(Vector3(corner) / 100000.0)
		boxes.append(box)
	return boxes


func _linear_mean(image: Image) -> float:
	var total := 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			total += image.get_pixel(x, y).srgb_to_linear().r
	return total / (image.get_width() * image.get_height())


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
