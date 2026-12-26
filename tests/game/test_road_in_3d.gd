# The road and the stops in 3D (card #184; docs/brainstorm.md, "A estrada em 3D"),
# with the Feira's own content: what stands in the place of the paintings, and that
# the search and the aim stay where they were.
# Left out on purpose: how it looks, which is judged in captures
# (tools/captura/estrada.gd); the rules of the search, which the core has
# (tests/core) and the painted stops test (test_stop_scene.gd).
extends GutTest

const STAGE_SCENE := "res://game/stage/stage.tscn"
const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
const REGION := &"region.feira"
const SIEGED := &"stop.feira.ferris_wheel"


func test_only_what_is_past_the_road_stays_painted() -> void:
	var def := Game.content.region(REGION).stage
	var stage := _stage(def)
	assert_true(stage.in_3d())
	assert_null(stage.get_node_or_null("Ground"), "the painted ground under the road's")
	for index: int in def.layers.size():
		assert_eq(stage.has_node("Layer%dLeft" % index), def.layers[index].distance >= Stage.PAST_ROAD, "layer %d" % index)
	assert_true(stage.has_node("Sky"))


func test_a_painted_stage_after_the_road_leaves_nothing_of_it() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage._show(Game.content.refuge_stage())
	assert_false(stage.in_3d())
	assert_null(stage.get_node_or_null("RoadView"))
	assert_not_null(stage.get_node_or_null("Ground"))


# The hook and the periscope aim at the panel; in 3D it is only not drawn.
func test_every_stop_stands_in_3d_with_its_finds_on_the_plane_of_the_aim() -> void:
	var seen := 0
	for stop: StopDef in _stops():
		var painting := _painting(stop)
		assert_not_null(painting.model, "%s is painted" % stop.id)
		assert_null(painting.root.get_node_or_null("Layer0"), "%s: the painting stands there too" % stop.id)
		for entry: StopFindDef in stop.finds:
			seen += 1
			painting.add_finds([entry.find.id] as Array[StringName], &"")
			var panel: MeshInstance3D = painting._finds[entry.find.id]
			assert_eq(panel.layers, 0, "%s: the flat %s shows" % [stop.id, entry.find.id])
			assert_not_null(panel.get_node_or_null("Solid"), "%s: %s has no body" % [stop.id, entry.find.id])
			# What goes round is on the piece that carries it (card #175), away from the plane.
			var at := painting.model.tied(entry) if entry.turns_in_the_dark else Vector3(entry.model_at.x, Stage.GROUND_HEIGHT + entry.model_at.y, painting.plane())
			assert_almost_eq(panel.position, at, Vector3.ONE * 0.001)
	assert_gt(seen, 0, "no find was looked at")


func test_the_pieces_of_a_stop_stand_on_the_relief() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage.traveled = 31.0
	for stop: StopDef in _stops():
		var painting := _painting(stop)
		painting.settle(stage)
		for index: int in stop.model.pieces.size():
			var piece := painting.model.get_child(index) as Node3D
			var at := painting.root.global_transform * piece.position
			var ground: float = RoadView.hill_at(at.x, at.z + stage.traveled + stage.ride_left())
			assert_almost_eq(piece.position.y, Stage.GROUND_HEIGHT + ground, 0.05, "%s: piece %d" % [stop.id, index])


# What a stop holds hangs at a fixed height, so the ground under it must be level:
# on a dip of the relief the candle and the masks hung in the air.
func test_what_a_stop_holds_is_over_its_level_ground() -> void:
	for stop: StopDef in _stops():
		var held: Array[Vector2] = []
		for entry: StopFindDef in stop.finds:
			# Higher up it hangs on a piece, not over the ground.
			if entry.model_at.y < 1.0:
				held.append(Vector2(entry.model_at.x, _painting(stop).plane()))
		for at: Vector3 in stop.model.flames:
			held.append(Vector2(at.x, at.z))
		for at: Vector2 in held:
			var over := false
			for clear: Vector3 in stop.model.clearings:
				over = over or at.distance_to(Vector2(clear.x, clear.y)) <= clear.z
			assert_true(over, "%s: %s is off the level ground" % [stop.id, at])


# The ride begins 18 m from the stop, nearer than the fog: whole from the first
# frame, the wheel popped up out of nothing.
func test_a_stop_in_3d_comes_in_and_rides_off_into_the_fog() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage._ride_elapsed = 0.0
	var painting := _painting(Game.content.stop(SIEGED))
	painting.settle(stage)
	var far: float = stage.ride_left()
	assert_gt(far, StopView.MODEL_FADE)
	painting.place(far)
	assert_eq(_shown(painting), 0.0, "it pops up")
	painting.place(far - StopView.MODEL_FADE * 0.5)
	assert_almost_eq(_shown(painting), 0.5, 0.01)
	painting.place(0.0)
	assert_eq(_shown(painting), 1.0)
	painting.leave(stage)
	assert_eq(painting.presence(-20.0), 1.0, "it vanishes in sight")
	assert_true(painting.gone(-StopView.MODEL_GONE_AT - 1.0))


# Another road taken mid-ride: the stop never reached would stand through the next.
func test_a_stop_never_reached_goes_away_before_the_next() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage._ride_elapsed = 0.0
	var painting := _painting(Game.content.stop(SIEGED))
	painting.settle(stage)
	painting.place(12.0)
	painting.leave(stage)
	assert_eq(painting.presence(12.0), 1.0)
	assert_false(painting.gone(12.0))
	assert_true(painting.gone(12.0 - StopView.MODEL_FADE))


func test_a_clearing_takes_the_road_s_things_away_little_by_little() -> void:
	var road: RoadView = _stage(Game.content.region(REGION).stage)._road
	var thing: Array = road._things.filter(func(one: Array) -> bool: return one[2] > 4.0)[0]
	var node: Node3D = thing[0]
	var circles: Array[Array] = [[Vector2(node.position.x, node.position.z), 2.0, Vector2(1.5, 0.0), 1.0]]
	road.keep_clear(circles)
	road._process(RoadView.FADE_SECONDS * 0.5)
	assert_true(node.visible, "it pops out")
	road._process(RoadView.FADE_SECONDS)
	assert_false(node.visible, "it stands in the clearing")
	road.keep_clear([] as Array[Array])
	road._process(RoadView.FADE_SECONDS * 1.1)
	assert_true(node.visible)
	assert_true(road._shares.is_empty(), "it is still being faded")


func test_a_stop_the_catalog_refuses_stands_painted() -> void:
	var broken := Game.content.stop(SIEGED).duplicate() as StopDef
	broken.model = StopModelDef.new()
	var painting := _painting(broken)
	assert_null(painting.model)
	assert_not_null(painting.root.get_node_or_null("Layer0"))


# The fog of the road is the environment's, which is the camp's too.
func test_the_road_puts_its_fog_and_gives_the_camp_s_back() -> void:
	var stage := _stage(Game.content.region(REGION).stage)
	stage.environment = WorldEnvironment.new()
	autofree(stage.environment)
	var env := Environment.new()
	stage.environment.environment = env
	var camp := env.fog_depth_end
	stage._fog_outside()
	assert_eq(env.fog_depth_end, RoadView.FOG_END)
	stage._show(Game.content.refuge_stage())
	stage._fog_outside()
	assert_eq(env.fog_depth_end, camp)


# From the window's post, between the bodies at the glass, the named ones show.
func test_no_body_at_the_glass_hides_who_is_called() -> void:
	var eye := WindowCrowd.FACING
	var painting := _painting(Game.content.stop(SIEGED))
	painting.root.position = Vector3(0.2, 0.0, 0.7)
	var ends: Array[float] = []
	var count := Game.content.visitors().size()
	var width := StopView.Painting.size_of(painting.stop.layers[0]).x
	for index: int in count:
		var place := Crowd.named_place(index, count, true)
		for half: float in [-0.3, 0.3]:
			ends.append(_yaw(painting.root.transform * Vector3(place.x * width + half, 0.0, painting.plane() + place.y) - eye))
	for at: Vector3 in WindowCrowd.EYES:
		var half := atan(0.27 / Vector2(at.x - eye.x, at.z - eye.z).length())
		var yaw := _yaw(at - eye)
		assert_true(yaw - half > ends.max() or yaw + half < ends.min(), "the body at %s hides them" % at)


func test_the_crowd_stands_in_the_flesh_and_is_still_aimed_at() -> void:
	var stop := Game.content.stop(SIEGED)
	var painting := _painting(stop)
	var crowd := Crowd.new(stop.layers[0], painting.plane(), painting.fog(), true)
	painting.root.add_child(crowd)
	var ids: Array[StringName] = [&"visitor.bride", &"visitor.mother"]
	crowd.show_named(ids)
	assert_eq(crowd._bodies.size(), Crowd.SILHOUETTES + ids.size())
	for id: StringName in ids:
		var figure: MeshInstance3D = crowd._figures[id]
		assert_eq(figure.layers, 0, "the flat %s shows" % id)
		var from := figure.global_position + figure.global_basis.z * 6.0
		assert_eq(crowd.named_at(from, -figure.global_basis.z), id)
		# The top of the head too: the aim is as tall as the body.
		var body: Node3D = crowd._bodies.filter(func(entry: Array) -> bool: return entry[1] == figure)[0][0]
		var tall := 0.0
		for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			if mesh.layers == WorldView.ACCENT_LAYER:
				continue
			tall = maxf(tall, mesh.get_aabb().end.y * body.scale.y)
			assert_not_null(mesh.get_node_or_null("AccentCover"), "%s: a red behind shows through" % id)
		assert_almost_eq(Crowd.BODY_AIM.y, tall, 0.05, "%s: the aim is not as tall as the body" % id)
	# Someone goes to the door: their body goes too.
	crowd.show_named([ids[0]] as Array[StringName])
	assert_eq(crowd._bodies.size(), Crowd.SILHOUETTES + 1)


# REGRESSÃO — review of #192: with five waiting their boxes overlapped, and the
# aim at one's side called the neighbour.
func test_the_aim_calls_whoever_it_is_nearest_to() -> void:
	var stop := Game.content.stop(SIEGED)
	var painting := _painting(stop)
	var crowd := Crowd.new(stop.layers[0], painting.plane(), painting.fog(), true)
	painting.root.add_child(crowd)
	var ids: Array[StringName] = []
	for def: VisitorDef in Game.content.visitors():
		ids.append(def.id)
	crowd.show_named(ids)
	for id: StringName in ids:
		var figure: MeshInstance3D = crowd._figures[id]
		for off: float in [-0.14, 0.0, 0.14]:
			var from := figure.global_position + figure.global_basis.z * 6.0 + figure.global_basis.x * off
			assert_eq(crowd.named_at(from, -figure.global_basis.z), id, "%s, %.2f off its middle" % [id, off])


# REGRESSÃO — card #221: the finds hang on the plane of the aim, and what was meant to
# hold them stood up to two metres behind it: seen up close, they floated.
func test_no_find_of_a_stop_is_left_in_the_air() -> void:
	var looked := 0
	for stop: StopDef in _stops():
		var painting := _settled(stop)
		for entry: StopFindDef in stop.finds:
			# What goes round hangs on the piece that turns (card #175).
			if entry.turns_in_the_dark:
				continue
			# High on the wheel, whose rim is 4 m behind the plane: from the window's post,
			# the periscope and the hook's lens it looks tied to the rim (seen in captures).
			if stop.id == SIEGED and entry.find.id == &"find.rope":
				continue
			looked += 1
			var at := painting.spot_of(entry.find.id)
			var told := "%s, %s" % [stop.id, entry.find.id]
			if entry.find.id == &"find.rope" or entry.find.blown:
				# Nailed to something, or blown against it.
				var held := _hit(painting, at, Vector3.FORWARD)
				assert_lt(at.z - held.z, 0.3, "%s has nothing behind it" % told)
			if entry.find.id != &"find.rope":
				var under := maxf(_hit(painting, at, Vector3.DOWN).y, Stage.GROUND_HEIGHT)
				assert_almost_eq(_bottom(painting, entry), under, 0.1 if under == Stage.GROUND_HEIGHT else 0.02, "%s is in the air" % told)
	assert_gt(looked, 0, "no find was looked at")


# REGRESSÃO — card #222: brought forward to hold the finds, a crate and the broken barrel
# went into the wreck's cart; at the camp, two wagons went into each other and one into
# its crate and barrel. The loose boards on the ground lie under what they like.
func test_no_piece_of_a_stop_goes_into_another() -> void:
	var looked := 0
	for stop: StopDef in _stops():
		var painting := _settled(stop)
		var solids: Array[PackedVector3Array] = []
		var names: Array[String] = []
		for index: int in stop.model.pieces.size():
			var file := stop.model.pieces[index].model.resource_path.get_file()
			if file == "debris.glb":
				continue
			var faces := PackedVector3Array()
			for mesh: MeshInstance3D in RefugeCamp.meshes_of(painting.model.get_child(index)):
				faces.append_array(mesh.global_transform * mesh.mesh.get_faces())
			solids.append(faces)
			names.append("%s (%d)" % [file, index])
		looked += solids.size()
		for one: int in solids.size():
			var solid := TriangleMesh.new()
			solid.create_from_faces(solids[one])
			for other: int in solids.size():
				if one != other:
					assert_eq(_edges_through(solids[other], solid), 0, "%s: %s goes into %s" % [stop.id, names[other], names[one]])
	assert_gt(looked, 1, "nothing to compare")


# REGRESSÃO: the food hung before the wall, under the counter, with nothing below it (card #220).
func test_what_waits_at_the_theater_rests_on_its_counter() -> void:
	var stop: StopDef = Game.content.stop(&"stop.feira.mask_theater")
	var painting := _settled(stop)
	var booth := painting.model.find_child("tripo_booth_0", true, false) as MeshInstance3D
	var wood := booth.mesh.generate_triangle_mesh()
	var from_view := (booth.global_transform.affine_inverse() * painting.root.global_transform)
	var rested := 0
	for entry: StopFindDef in stop.finds:
		if entry.model_at.y < 1.0:
			continue
		rested += 1
		var bottom := _bottom(painting, entry)
		var at := painting.spot_of(entry.find.id)
		var hit := wood.intersect_ray(from_view * at, from_view.basis * Vector3.DOWN)
		assert_false(hit.is_empty(), "%s has nothing under it" % entry.find.id)
		if not hit.is_empty():
			var top: Vector3 = from_view.affine_inverse() * (hit["position"] as Vector3)
			assert_almost_eq(bottom, top.y, 0.02, "%s is off the counter" % entry.find.id)
	assert_eq(rested, 2, "the food and the medicine")


# REGRESSÃO — review of #220: the candle kept the height of the old counter and hung
# over the new one.
func test_the_candle_of_the_theater_stands_on_its_counter() -> void:
	var stop: StopDef = Game.content.stop(&"stop.feira.mask_theater")
	var piece := _painting(stop).model.get_child(0)
	var booth := piece.find_child("tripo_booth_0", true, false) as MeshInstance3D
	var dressing := piece.find_child("mask_theater", true, false) as MeshInstance3D
	var flame := stop.model.flames[0] - Vector3(stop.model.pieces[0].at.x, 0.0, stop.model.pieces[0].at.y)
	var hit := booth.mesh.generate_triangle_mesh().intersect_ray(flame, Vector3.DOWN)
	assert_false(hit.is_empty(), "no counter under the flame")
	if hit.is_empty():
		return
	var foot := INF
	var wick := -INF
	for corner: Vector3 in dressing.mesh.get_faces():
		if absf(corner.y - flame.y) < 0.5 and Vector2(corner.x - flame.x, corner.z - flame.z).length() < 0.1:
			foot = minf(foot, corner.y)
			wick = maxf(wick, corner.y)
	assert_almost_eq(foot, (hit["position"] as Vector3).y, 0.01, "the dish is off the counter")
	assert_between(flame.y - wick, 0.0, 0.08, "the flame is off the candle")


# Mipmaps or a filter blend the tones the booth was repainted with (card #220).
func test_the_booth_of_the_theater_wears_its_paint_whole() -> void:
	var painting := _painting(Game.content.stop(&"stop.feira.mask_theater"))
	var booth := painting.model.find_child("tripo_booth_0", true, false) as MeshInstance3D
	var worn := booth.material_override as StandardMaterial3D
	assert_eq(worn.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	assert_true(worn.albedo_texture.resource_path.ends_with("tripo_booth.png"))
	var image := worn.albedo_texture.get_image()
	assert_false(image.has_mipmaps() or image.is_compressed(), "the import changes the texture")


# A stop as the game stands it: settled, every piece sinks 3 cm into the ground, and the
# finds do not.
func _settled(stop: StopDef) -> StopView.Painting:
	var stage := _stage(Game.content.region(REGION).stage)
	stage.traveled = 31.0
	var painting := _painting(stop)
	painting.settle(stage)
	return painting


# The lowest point of a find's body, in the painting's space.
func _bottom(painting: StopView.Painting, entry: StopFindDef) -> float:
	painting.add_finds([entry.find.id] as Array[StringName], &"")
	var solid := (painting._finds[entry.find.id] as Node3D).get_node("Solid") as Node3D
	var bottom := INF
	for mesh: MeshInstance3D in RefugeCamp.meshes_of(solid):
		var box := painting.root.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bottom = minf(bottom, box.position.y)
	return bottom


# How many edges of these triangles cross a solid.
func _edges_through(faces: PackedVector3Array, solid: TriangleMesh) -> int:
	var crossed := 0
	for first: int in range(0, faces.size(), 3):
		for side: int in 3:
			if not solid.intersect_segment(faces[first + side], faces[first + (side + 1) % 3]).is_empty():
				crossed += 1
	return crossed


# The nearest point of the stop's pieces from here, this way, or -INF on every axis.
func _hit(painting: StopView.Painting, from: Vector3, way: Vector3) -> Vector3:
	var nearest := -Vector3.INF
	for index: int in painting.stop.model.pieces.size():
		for mesh: MeshInstance3D in RefugeCamp.meshes_of(painting.model.get_child(index)):
			var to_mesh := mesh.global_transform.affine_inverse() * painting.root.global_transform
			var hit := mesh.mesh.generate_triangle_mesh().intersect_ray(to_mesh * from, (to_mesh.basis * way).normalized())
			if not hit.is_empty():
				var at := to_mesh.affine_inverse() * (hit["position"] as Vector3)
				if from.distance_to(at) < from.distance_to(nearest):
					nearest = at
	return nearest


func _yaw(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


func _shown(painting: StopView.Painting) -> float:
	return 1.0 - RefugeCamp.meshes_of(painting.model)[0].transparency


func _stage(def: StageDef) -> Node3D:
	var stage: Node3D = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(stage)
	stage._show(def)
	return stage


func _painting(stop: StopDef) -> StopView.Painting:
	var view := Node3D.new()
	add_child_autofree(view)
	var painting := StopView.Painting.new(stop, Game.content.region(REGION).stage)
	view.add_child(painting.root)
	return painting


func _stops() -> Array[StopDef]:
	var stops: Array[StopDef] = []
	for node: MapNodeDef in Game.content.region(REGION).every_node():
		if node.stop != null:
			stops.append(node.stop)
	return stops
