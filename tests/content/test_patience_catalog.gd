# The catalog after the patience that falls with time (card #91): each visitor
# of the game has the pace of their temperament, and the balance has the sighs
# and the seconds of door the floor reserves for each action. The checks keep
# numbers the rules cannot use from reaching a run.
extends GutTest

const KNOCKER := &"visitor.knocker"


func test_the_real_catalog_gives_every_visitor_a_pace() -> void:
	# The catalog lets a visitor go without one, so the core tests need not
	# think of the time; the game's own visitors always have it, or walking to
	# the periscope would be free again (docs/brainstorm.md, "A paciência por
	# tempo").
	var db := ContentDB.load_dir()
	assert_eq(db.errors, PackedStringArray())
	assert_gt(db.visitors().size(), 1)
	for visitor: VisitorDef in db.visitors():
		assert_gt(visitor.seconds_per_patience, 0.0, "%s has no pace" % visitor.id)


func test_a_visitor_with_a_pace_is_valid() -> void:
	var visitor := ContentFixture.visitor(KNOCKER)
	visitor.seconds_per_patience = 30.0
	assert_eq(ContentFixture.db([visitor]).errors, PackedStringArray())


func test_a_pace_below_zero_is_an_error() -> void:
	var visitor := ContentFixture.visitor(KNOCKER)
	visitor.seconds_per_patience = -1.0
	_assert_error([visitor], "visitor.knocker: a pace of patience below zero")


func test_a_sigh_of_nothing_or_of_more_than_a_point_is_an_error() -> void:
	for every: float in [0.0, 1.5]:
		var defs := ContentFixture.door()
		(ContentFixture.find(defs, &"balance.door") as BalanceDef).sigh_every = every
		_assert_error(defs, "balance.door: a sigh must come between none and one point of patience")


func test_door_seconds_below_zero_are_an_error() -> void:
	var defs := ContentFixture.door()
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).door_seconds_per_action = -1.0
	_assert_error(defs, "balance.door: the seconds of door for each action are below zero")


# Card #98: what an ignored visitor does is drawn by these weights and numbers.
func test_ignored_weights_or_grudge_below_zero_are_an_error() -> void:
	for field: StringName in [&"ignored_leave_weight", &"ignored_wait_weight", &"ignored_window_weight", &"ignored_later_weight", &"ignored_grudge"]:
		var defs := ContentFixture.door()
		(ContentFixture.find(defs, &"balance.door") as BalanceDef).set(field, -1)
		_assert_error(defs, "balance.door: what an ignored visitor does weighs below zero")


func test_an_ignored_visitor_s_return_out_of_order_is_an_error() -> void:
	for least_most: Vector2 in [Vector2(-1.0, 12.0), Vector2(13.0, 12.0)]:
		var defs := ContentFixture.door()
		var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
		balance.ignored_return_least = least_most.x
		balance.ignored_return_most = least_most.y
		_assert_error(defs, "balance.door: an ignored visitor must come back between least and most seconds")


func test_a_face_at_the_window_for_no_time_is_an_error() -> void:
	var defs := ContentFixture.door()
	(ContentFixture.find(defs, &"balance.door") as BalanceDef).window_face_seconds = 0.0
	_assert_error(defs, "balance.door: the face at the window must stay a while")


# Card #99.
func test_a_stowaway_s_numbers_out_of_order_are_an_error() -> void:
	for chance: float in [-0.1, 1.1]:
		var defs := ContentFixture.door()
		(ContentFixture.find(defs, &"balance.door") as BalanceDef).stowaway_chance = chance
		_assert_error(defs, "balance.door: the chance of a stowaway is not between 0 and 1")
	for least_most: Vector2 in [Vector2(0.0, 60.0), Vector2(61.0, 60.0)]:
		var defs := ContentFixture.door()
		var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
		balance.noise_least = least_most.x
		balance.noise_most = least_most.y
		_assert_error(defs, "balance.door: the stowaway's noises must come between least and most seconds")


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var db := ContentFixture.db(defs)
	for error: String in db.errors:
		if error.contains(expected):
			pass_test(error)
			return
	fail_test("no error mentions %s; errors: %s" % [expected, db.errors])
