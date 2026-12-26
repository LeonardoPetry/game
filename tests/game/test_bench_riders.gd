# Who rides inside, on the bench (card #126): one model for each one the core
# says travels inside, on a seat the player then cannot take, appearing only
# once their way through the door is over and out of the player's sight; and
# what the figure does by itself: breathe, blink and turn its head to the
# player, within a neck's reach and the same whatever the nature.
# Driven through the Game autoload; its catalog and run are put back after.
# Left out on purpose: how the figure looks, checked in captures.
extends GutTest

const CARRIAGE := "res://game/carriage/carriage.tscn"
const SEED := 20261222
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"
const BODILESS := &"visitor.d"
## Everyone with a body made to sit there.
const BODIES: Array[StringName] = [&"visitor.lamplighter", &"visitor.bride", &"visitor.mother", &"visitor.masked_boy", &"visitor.courier", &"visitor.ticket_seller", &"visitor.gravedigger"]
## Longer than any way in through the door.
const WAY_IN := 60.0

var _saved_content: ContentDB
var _saved_rules: RunRules
var _carriage: Node3D
var _riders: BenchRiders
var _walker: CabinWalker


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	var defs := ContentFixture.region()
	for id: StringName in [A, B, C, BODILESS]:
		var visitor := ContentFixture.visitor(id, 0.0)
		visitor.portrait = ContentFixture.portrait(StringName("portrait.%s" % id))
		visitor.body = _body() if id != BODILESS else null
		defs.append_array([visitor, visitor.portrait])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	_carriage = (load(CARRIAGE) as PackedScene).instantiate() as Node3D
	add_child_autofree(_carriage)
	_riders = _carriage.get_node("BenchRiders") as BenchRiders
	_walker = _carriage.get_node("Walker") as CabinWalker
	_look_at_the_door()


# --- Who is on the bench ---


func test_nobody_rides_at_first() -> void:
	_wait()
	assert_eq(_riders.shown(), [])


func test_whoever_goes_in_takes_a_seat_after_their_way_through_the_door() -> void:
	_let_in(A)
	_riders._process(0.1)
	assert_eq(_riders.shown(), [], "seen at the door and on the bench at once")
	assert_not_null(_riders.seat_of(A), "the seat is still free to sit on")
	_wait()
	assert_eq(_riders.shown(), [A])


# Card #215: when the light is back they are already there, looked at or not.
func test_whoever_goes_in_is_on_the_bench_as_the_dark_lifts() -> void:
	_let_in(A)
	_walker.angles = Vector2(-0.2, PI)
	_walker.place_eyes(0.0)
	(_carriage.get_node("WayInDark") as WayInDark)._process(WayInDark.CLOSES)
	assert_eq(_riders.shown(), [A])


func test_nobody_sits_down_in_the_dark_over_the_player() -> void:
	_let_in(A)
	_walker.global_position = _riders.seat_of(A).global_position + Vector3(0.0, 0.0, 3.0)
	(_carriage.get_node("WayInDark") as WayInDark)._process(WayInDark.CLOSES)
	assert_eq(_riders.shown(), [])


# Out of the dark, for whoever missed it.
func test_nobody_appears_on_the_bench_under_the_players_eyes() -> void:
	_let_in(A)
	_walker.angles = Vector2(-0.2, PI)
	_walker.place_eyes(0.0)
	_wait()
	assert_eq(_riders.shown(), [], "popped into view")
	_look_at_the_door()
	_wait()
	assert_eq(_riders.shown(), [A])


# REGRESSÃO — review of #126: only the middle line of the body was looked for,
# and an arm and a leg popped in at the edge of the picture.
func test_nobody_appears_with_an_arm_in_view() -> void:
	_let_in(A)
	var seat := _riders.seat_of(A)
	var camera := _walker.eyes
	for yaw_step: int in 120:
		_walker.angles = Vector2(-0.1, PI + yaw_step * deg_to_rad(1.0))
		_walker.place_eyes(0.0)
		var arm := false
		for side: float in [-0.21, 0.21]:
			for at: Vector3 in [Vector3(side, 0.8, 3.45), Vector3(side, 0.6, 3.35)]:
				arm = arm or camera.is_position_in_frustum(seat.global_transform * at)
		if arm:
			_riders._process(WAY_IN)
			assert_eq(_riders.shown(), [], "appeared with an arm in view, %d° off" % yaw_step)
			if not _riders.shown().is_empty():
				return


func test_nobody_appears_over_the_player_standing_there() -> void:
	_let_in(A)
	_walker.global_position = _riders.seat_of(A).global_position + Vector3(0.0, 0.0, 3.0)
	_walker.place_eyes(0.0)
	_wait()
	assert_eq(_riders.shown(), [])


func test_whoever_climbs_the_step_is_not_on_the_bench() -> void:
	assert_true(Game.submit(LetClimb.new(A)))
	_wait()
	assert_eq(_riders.shown(), [])


func test_back_at_the_refuge_the_bench_is_free() -> void:
	_let_in(A)
	_wait()
	var seat := _riders.seat_of(A)
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(_riders.shown(), [A], "left the bench on the road")
	assert_true(Game.submit(ReturnToRefuge.new()))
	assert_eq(_riders.shown(), [])
	assert_eq(seat.collision_layer, CabinWalker.USABLE, "the seat stays taken")


# REGRESSÃO — card #126 met the fogueira (card #97): whom it chose appeared at
# once on the bench, also over a player standing there. It chooses with the player in the cabin or out.
func test_whoever_the_fogueira_sends_inside_does_not_pop_onto_the_bench() -> void:
	_let_in(A)
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Game.submit(ReturnToRefuge.new()))
	_walker.global_position = Vector3(0.5, 0.0, 3.0)
	_walker.angles = Vector2(-0.2, PI)
	_walker.place_eyes(0.0)
	assert_true(Game.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	_riders._process(0.1)
	assert_eq(_riders.shown(), [], "popped onto the player")
	_look_at_the_door()
	_riders._process(0.1)
	assert_eq(_riders.shown(), [A], "waits as if they came in by the door")
	assert_true(Game.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)))
	assert_eq(_riders.shown(), [])


# No fact comes with a run loaded, and nobody is going through the door.
func test_a_run_loaded_with_someone_inside_shows_them_at_once() -> void:
	_let_in(A)
	var loaded := RunSave.from_text(RunSave.to_text(Game.rules.state))
	ContentFixture.start_game_at_the_door(SEED)
	assert_null(_riders.seat_of(A))
	Game.rules.state = loaded
	Game.state_changed.emit()
	assert_eq(_riders.shown(), [A])


func test_whoever_has_no_model_takes_no_seat() -> void:
	_let_in(BODILESS)
	_wait()
	assert_eq(_riders.shown(), [])
	assert_null(_riders.seat_of(BODILESS))


# --- The seats ---


func test_two_ride_on_two_seats_and_the_player_keeps_the_third() -> void:
	_let_in(A)
	_let_in(B)
	_wait()
	assert_eq(_riders.shown(), [A, B])
	assert_ne(_riders.seat_of(A), _riders.seat_of(B))
	assert_eq(_free_seats(), 1)


# Who forces the door comes in without room (BalanceDef.inside_room).
func test_a_third_never_takes_the_players_seat() -> void:
	Game.content.balance().inside_room = 3
	for id: StringName in [A, B, C]:
		_let_in(id)
	_wait()
	assert_eq(_riders.shown().size(), 2)
	assert_eq(_free_seats(), 1)


# REGRESSÃO — checklist of #126: the third, with no seat until another left it,
# had been forgotten as someone just come in, and appeared in full view.
func test_the_third_does_not_pop_onto_the_seat_another_leaves() -> void:
	Game.content.balance().inside_room = 3
	for id: StringName in [A, B, C]:
		_let_in(id)
	_wait()
	_walker.angles = Vector2(-0.2, PI)
	_walker.place_eyes(0.0)
	assert_true(Game.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)))
	assert_eq(_riders.shown(), [B], "popped into view")
	_look_at_the_door()
	_wait()
	assert_eq(_riders.shown(), [B, C])


func test_nobody_takes_the_seat_the_player_is_on() -> void:
	for side: String in ["Right", "Left", "Middle"]:
		var seat := _carriage.get_node("Cabin/Seats/%s" % side) as Area3D
		_walker.sit_on(seat)
		_let_in(A)
		assert_ne(_riders.seat_of(A), seat, "%s: sat on the player" % side)
		ContentFixture.start_game_at_the_door(SEED)
		_walker.get_up()


func test_a_taken_seat_is_not_the_sights_to_find() -> void:
	_let_in(A)
	_wait()
	var seat := _riders.seat_of(A)
	assert_eq(seat.collision_layer, 0)
	_walker.global_position = Vector3(seat.global_position.x, 0.0, 2.6)
	_walker.angles = Vector2(-0.6, PI)
	_walker.place_eyes(0.0)
	await wait_physics_frames(2)
	assert_null(_walker.aimed())


func test_the_rider_sits_on_the_seat_and_faces_the_door() -> void:
	_let_in(A)
	_wait()
	var rider := _riders.rider_of(A)
	var head := _head_of(rider)
	assert_almost_eq(head.origin.x, _riders.seat_of(A).global_position.x, 0.05)
	assert_between(head.origin.y, 0.8, 1.1, "not a seated head's height")
	assert_between(head.origin.z, 3.0, 3.6, "the head is not over the bench")


func test_the_player_gets_up_beside_a_rider() -> void:
	_let_in(A)
	_wait()
	_walker.sit_on(_carriage.get_node("Cabin/Seats/Middle"))
	_walker.place_eyes(10.0)
	_walker.get_up()
	_walker.place_eyes(10.0)
	await wait_physics_frames(2)
	assert_false(_walker.test_move(_walker.global_transform, Vector3.ZERO), "stood up inside the rider's legs")


# --- The figure ---


func test_the_head_turns_to_the_player_and_back() -> void:
	var rider := _rider()
	rider.player_eyes = Vector3(-0.8, 1.2, -1.5)
	var turned := 0.0
	var looks := 0
	var was_looking := false
	for frame: int in 60 * 60:
		rider.advance(1.0 / 60.0)
		if rider.looks_at_player and not was_looking:
			looks += 1
		was_looking = rider.looks_at_player
		if was_looking:
			turned = maxf(turned, rider.facing.x)
	assert_between(looks, 2, 8, "looks in a minute")
	assert_gt(turned, deg_to_rad(20.0), "never turned to the player, on their left")


# The whole turn is in the head's bone, and the neck has only its share.
func test_the_bones_follow_the_look() -> void:
	var rider := _rider()
	var skeleton := _skeleton_of(rider)
	var at_rest: Dictionary[String, Basis] = {}
	for turn: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0)]:
		rider.facing = turn
		rider._pose()
		for bone: String in ["neck", "head"]:
			var now := skeleton.get_bone_global_pose(skeleton.find_bone(bone)).basis.orthonormalized()
			if turn == Vector2.ZERO:
				at_rest[bone] = now
				continue
			var share := 1.0 if bone == "head" else SeatedRider.NECK_SHARE
			assert_almost_eq((now * at_rest[bone].inverse()).get_euler().y, share, 0.01, bone)


func test_the_head_never_jumps_nor_turns_past_the_neck() -> void:
	var rider := _rider()
	# Behind them: no neck reaches it.
	rider.player_eyes = Vector3(0.6, 1.0, 1.0)
	var before := rider.facing
	for frame: int in 60 * 60:
		rider.advance(1.0 / 60.0)
		if absf(rider.facing.x) > SeatedRider.LOOK_YAW + 0.001:
			fail_test("turned %.2f" % rider.facing.x)
			return
		if rider.facing.distance_to(before) > 0.06:
			fail_test("jumped %.3f in a frame" % rider.facing.distance_to(before))
			return
		before = rider.facing
	pass_test("ok")


func test_the_head_looks_where_the_player_is() -> void:
	assert_almost_eq(SeatedRider.toward(Vector3(0.0, 0.0, -1.0)), Vector2.ZERO, Vector2.ONE * 0.001)
	assert_gt(SeatedRider.toward(Vector3(-1.0, 0.0, -1.0)).x, 0.5, "to -x, their left")
	assert_lt(SeatedRider.toward(Vector3(1.0, 0.0, -1.0)).x, -0.5)
	assert_gt(SeatedRider.toward(Vector3(0.0, 0.3, -1.0)).y, 0.2, "up")
	assert_lt(SeatedRider.toward(Vector3(0.0, -0.3, -1.0)).y, -0.2, "down")
	# As far as a neck goes: to someone beside them, over them, at their feet.
	assert_almost_eq(rad_to_deg(SeatedRider.toward(Vector3(-1.0, 0.0, 0.0)).x), 70.0, 0.1)
	assert_almost_eq(rad_to_deg(SeatedRider.toward(Vector3(0.0, 1.0, -0.1)).y), 22.0, 0.1)
	assert_almost_eq(rad_to_deg(SeatedRider.toward(Vector3(0.0, -1.0, -0.1)).y), -28.0, 0.1)


func test_it_blinks_with_the_other_paint() -> void:
	var rider := _rider()
	var mesh := rider.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var body := _body()
	var blinks := 0
	var was_shut := false
	for frame: int in 60 * 30:
		rider.advance(1.0 / 60.0)
		var paint := (mesh.material_override as StandardMaterial3D).albedo_texture
		if rider.eyes_shut != was_shut:
			assert_eq(paint, body.eyes_closed if rider.eyes_shut else body.albedo)
		if rider.eyes_shut and not was_shut:
			blinks += 1
		was_shut = rider.eyes_shut
	assert_between(blinks, 5, 13, "blinks in half a minute")


func test_it_breathes() -> void:
	var rider := _rider()
	var skeleton := _skeleton_of(rider)
	var low := INF
	var high := -INF
	for frame: int in 60 * 5:
		rider.advance(1.0 / 60.0)
		var chest := skeleton.get_bone_global_pose(skeleton.find_bone("chest")).origin.y
		low = minf(low, chest)
		high = maxf(high, chest)
	assert_almost_eq(high - low, SeatedRider.BREATH_RISE, 0.001)


# REGRESSÃO — card #126 met the fogueira too: the red of the refuge's fire showed through whoever stood in front of it
# (card #97): the cover has to sit and turn with them, not stand at rest.
func test_the_figure_covers_the_red_behind_it_as_it_sits() -> void:
	var rider := _rider()
	var mesh := rider.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var cover := mesh.get_node_or_null("AccentCover") as MeshInstance3D
	assert_not_null(cover)
	if cover != null:
		assert_eq(cover.skin, mesh.skin)
		assert_eq(cover.get_node_or_null(cover.skeleton), _skeleton_of(rider))


# What the player sees on the bench must not tell the nature.
func test_the_figure_never_asks_the_nature() -> void:
	for path: String in ["res://game/carriage/seated_rider.gd", "res://game/carriage/bench_riders.gd"]:
		var code := ""
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if not line.strip_edges().begins_with("#"):
				code += line + "\n"
		for word: String in ["nature", "is_impostor", "seen_tells", "quirks"]:
			assert_false(code.contains(word), "%s asks for %s" % [path, word])


# --- Helpers ---


func _let_in(visitor_id: StringName) -> void:
	if visitor_id != A:
		Game.rules.state.visitors[visitor_id].knock_again()
	assert_true(Game.submit(OpenDoor.new(visitor_id)), "%s did not go in" % visitor_id)


func _wait() -> void:
	_riders._process(WAY_IN)


func _look_at_the_door() -> void:
	_walker.global_position = Vector3(0.0, 0.0, 0.25)
	_walker.angles = Vector2.ZERO
	_walker.place_eyes(0.0)


func _free_seats() -> int:
	var free := 0
	for seat: Area3D in _carriage.get_node("Cabin/Seats").get_children():
		free += 1 if seat.collision_layer == CabinWalker.USABLE else 0
	return free


func _rider() -> SeatedRider:
	var rider := SeatedRider.of(_body())
	add_child_autofree(rider)
	rider.set_process(false)
	return rider


func _skeleton_of(rider: SeatedRider) -> Skeleton3D:
	return rider.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


func _head_of(rider: SeatedRider) -> Transform3D:
	var skeleton := _skeleton_of(rider)
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))


static func _body() -> BodyDef:
	var body := BodyDef.new()
	body.model = load("res://assets/graphics/visitors/lamplighter.glb")
	body.albedo = load("res://assets/graphics/visitors/lamplighter_albedo.png")
	body.eyes_closed = load("res://assets/graphics/visitors/lamplighter_eyes_closed.png")
	return body


# Card #198: her shovel stands by her hand as she sits. On her feet nobody holds
# it, and it would stand alone beside her at the window and on the road.
func test_the_gravediggers_shovel_is_only_there_when_she_sits() -> void:
	var def := ContentDB.load_dir().visitor(&"visitor.gravedigger").body
	var rider := SeatedRider.of(def)
	add_child_autofree(rider)
	var body := Crowd.body_in(def, StandardMaterial3D.new(), Color.WHITE)
	add_child_autofree(body)
	Crowd.pose_arms(body, 0)
	for figure: Node3D in [rider, body]:
		var bones := figure.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var at := bones.find_bone(Crowd.LEANT)
		assert_gt(at, -1, "no shovel")
		assert_eq(bones.get_bone_pose_scale(at).x > 0.5, figure == rider, "seated: %s" % (figure == rider))


# REGRESSÃO — review of #198: the blade went through the left foot of whoever sat
# on her right, and the player beside her sat in the shaft. The seats are 0.5 m
# apart: the others' feet come to 0.29 m of her, and the player's body to 0.32.
# Modelled as she sits, so the mesh's own points are where the shovel is.
func test_the_gravediggers_shovel_stays_out_of_the_next_seat() -> void:
	var model := ContentDB.load_dir().visitor(&"visitor.gravedigger").body.model.instantiate()
	add_child_autofree(model)
	var farthest := 0.0
	var points := 0
	for body: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var arrays := body.mesh.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / at.size()
		for index: int in bones.size():
			if weights[index] > 0.5 and body.skin.get_bind_name(bones[index]) == Crowd.LEANT:
				farthest = maxf(farthest, absf(at[index / each].x))
				points += 1
	assert_gt(points, 0, "no shovel")
	assert_lt(farthest, 0.28)


# REGRESSÃO — review of #213: pieces of the coat hung from the hand's bone, and as
# the ticket seller sat they crossed his lap as two black blades 0.3 m long. The most
# a sound body stretches is 0.22 m, the courier's satchel going up to her lap.
func test_nothing_is_pulled_out_of_a_body_as_it_sits(who: StringName = use_parameters(BODIES)) -> void:
	var rider := SeatedRider.of(ContentDB.load_dir().visitor(who).body)
	add_child_autofree(rider)
	rider.set_process(false)
	rider._pose()
	var skeleton := _skeleton_of(rider)
	var mesh := rider.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var arrays := mesh.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each := bones.size() / points.size()
	var poses: Array[Transform3D] = []
	for bind: int in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		poses.append(skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
	var seated := PackedVector3Array()
	for index: int in points.size():
		var at := Vector3.ZERO
		for k: int in each:
			at += poses[bones[index * each + k]] * points[index] * weights[index * each + k]
		seated.append(at)
	var most := 0.0
	for index: int in corners.size():
		var a := corners[index]
		var b := corners[index - 2 if index % 3 == 2 else index + 1]
		most = maxf(most, seated[a].distance_to(seated[b]) - points[a].distance_to(points[b]))
	assert_gt(corners.size(), 0, "no body")
	assert_lt(most, 0.25)
