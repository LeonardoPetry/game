# The catalog checks for the stops of card #55 (docs/arquitetura.md, section 5):
# a find nothing could ever show, or a stop no point of the map has, fails here,
# in the gate, instead of leaving the player searching for nothing.
extends GutTest

const STOP := ContentFixture.STOP
const DARK := ContentFixture.FIND_DARK
const FEIRA := &"region.feira"


func test_the_fixture_has_no_errors() -> void:
	assert_eq(ContentFixture.db(ContentFixture.region_with_stop()).errors, PackedStringArray())


# The gate is the edge of the region and the turnoff and the crossroads are only
# choices (cards #167 and #168): none has a stop.
func test_every_point_of_the_feira_but_the_gate_and_the_choices_has_a_stop_with_finds() -> void:
	var feira := ContentDB.load_dir().region(FEIRA)
	assert_eq(feira.every_node().size(), 9)
	for node: MapNodeDef in feira.every_node():
		if node == feira.map.entry or node.id in [&"map_node.feira.fork", &"map_node.feira.turnoff"]:
			assert_null(node.stop, "%s has a stop" % node.id)
		else:
			assert_not_null(node.stop, "%s has no stop" % node.id)
			if node.stop != null:
				assert_gt(node.stop.finds.size(), 0, "%s has nothing to find" % node.id)


# A rumor no find answers is a lie whatever the run drew.
func test_every_rumor_of_the_feira_speaks_of_a_find() -> void:
	var content := ContentDB.load_dir()
	for rumor: RumorDef in content.rumors_of(FEIRA):
		assert_not_null(rumor.find, "%s speaks of no find" % rumor.id)


# REGRESSÃO — card #110: the finds had 160 to 240 pixels a metre over a painting
# of 39, and through the periscope each looked like a sticker of another
# resolution.
func test_every_find_has_the_pixels_of_the_painting_it_lies_in() -> void:
	var seen := 0
	for node: MapNodeDef in ContentDB.load_dir().region(FEIRA).every_node():
		if node.stop == null:
			continue
		var layer := node.stop.layers[0]
		var painting := layer.texture.get_height() / layer.height
		for entry: StopFindDef in node.stop.finds:
			var size := entry.find.texture.get_size()
			seen += 1
			assert_almost_eq(size.y / entry.find.height, painting, painting * 0.01, "%s in %s: pixels a metre" % [entry.find.id, node.stop.id])
			# Its middle is on a whole pixel of the painting, so an odd side would
			# lay its pixels half a step off the painting's.
			assert_eq(Vector2i(size) % 2, Vector2i.ZERO, "%s: an odd side" % entry.find.id)
	assert_gt(seen, 0, "no find was measured")


func test_a_stop_on_no_point_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.NEAR) as MapNodeDef).stop = null
	_assert_error(defs, "%s: no point of a map has it" % STOP)


func test_a_stop_on_two_points_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.FAR) as MapNodeDef).stop = _stop(defs)
	_assert_error(defs, "%s: more than one point has it" % STOP)


func test_a_stop_outside_the_catalog_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	defs.erase(_stop(defs))
	_assert_error(defs, "%s: '%s' is not in the catalog" % [ContentFixture.NEAR, STOP])


func test_a_stop_without_a_view_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).layers.clear()
	_assert_error(defs, "%s: it has no layers" % STOP)


func test_a_stop_layer_without_an_image_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).layers[0].texture = null
	_assert_error(defs, "%s: layer 0 has no image" % STOP)


# The earth goes on past the painting's end from this height (card #119).
func test_an_earth_out_of_the_painting_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).earth_height = -0.1
	_assert_error(defs, "%s: its earth stands under the ground" % STOP)
	_stop(defs).earth_height = _stop(defs).layers[0].height + 0.1
	_assert_error(defs, "%s: its earth stands taller than its painting" % STOP)


func test_every_stop_of_the_feira_has_its_earth_and_the_stage_its_ground() -> void:
	var feira := ContentDB.load_dir().region(FEIRA)
	assert_not_null(feira.stage.ground, "the ground is flat")
	for node: MapNodeDef in feira.every_node():
		if node.stop != null:
			assert_gt(node.stop.earth_height, 0.0, "%s: its earth ends in a cut" % node.stop.id)


# REGRESSÃO — review of #55, block 1: the painting stands in the region's fog,
# as its layers do, and one past its end shows nothing but fog.
func test_a_stop_past_the_end_of_the_fog_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).layers[0].distance = (ContentFixture.find(defs, ContentFixture.REGION) as RegionDef).stage.fog_end
	_assert_error(defs, "%s: layer 0 stands where the fog already hides everything" % STOP)


func test_an_empty_find_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).finds[1] = null
	_assert_error(defs, "%s: find 1 is empty" % STOP)
	defs = ContentFixture.region_with_stop()
	_stop(defs).finds[1].find = null
	_assert_error(defs, "%s: find 1 is empty" % STOP)


# The run keeps what lies at a stop by find, so two of the same would be one.
func test_the_same_find_twice_at_a_stop_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).finds[0].find = _stop(defs).finds[1].find
	_assert_error(defs, "%s: '%s' is listed twice" % [STOP, DARK])


func test_a_find_outside_the_painting_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	for at: Vector2i in [Vector2i(630, 100), Vector2i(100, 270), Vector2i(-1, 100), Vector2i(100, -1)]:
		_stop(defs).finds[1].at = at
		_assert_error(defs, "%s: %s lies outside the painting" % [STOP, DARK])
	for at: Vector2i in [Vector2i.ZERO, Vector2i(629, 269)]:
		_stop(defs).finds[1].at = at
		assert_eq(ContentFixture.db(defs).errors, PackedStringArray(), "%s is in the painting" % at)


# Card #184: in 3D a piece without its model is a hole in the stop, and a find with
# no place or no model of its own is a flat picture hanging in the air.
func test_a_stop_in_3d_with_an_empty_piece_is_an_error() -> void:
	var defs := _in_3d()
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray(), "a whole stop in 3D is refused")
	_stop(defs).model.pieces[0].model = null
	_assert_error(defs, "%s: piece 0 of its model is empty" % STOP)
	_stop(defs).model.pieces.clear()
	_assert_error(defs, "%s: its model has no pieces" % STOP)


func test_a_find_with_no_place_on_the_stop_in_3d_is_an_error() -> void:
	var defs := _in_3d()
	_stop(defs).finds[1].model_at = Vector2.INF
	_assert_error(defs, "%s: %s has no place on its model" % [STOP, DARK])
	defs = _in_3d()
	_stop(defs).finds[1].find.model = null
	_assert_error(defs, "%s: %s has no model, and the stop is in 3D" % [STOP, DARK])


func test_a_light_of_a_stop_that_reaches_nothing_is_an_error() -> void:
	var defs := _in_3d()
	_stop(defs).model.lights = [null]
	_assert_error(defs, "%s: light 0 of its model lights nothing" % STOP)
	_stop(defs).model.lights = [StopLightDef.new()]
	_stop(defs).model.lights[0].reach = 0.0
	_assert_error(defs, "%s: light 0 of its model lights nothing" % STOP)


# The Feira's road is in 3D, so a stop of it left painted would stand flat there.
func test_every_stop_of_a_road_in_3d_has_its_model() -> void:
	var defs := _in_3d()
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray())
	_stop(defs).model = null
	_assert_error(defs, "%s: the road is in 3D, and it has no model" % STOP)
	assert_true(ContentDB.load_dir().region(FEIRA).stage.in_3d, "the Feira's road is painted")


func test_a_find_no_search_reveals_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).finds[1].revealed_by.clear()
	_assert_error(defs, "%s: no search reveals %s" % [STOP, DARK])


func test_a_find_revealed_by_an_action_that_searches_no_stop_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	_stop(defs).finds[1].revealed_by = [ContentFixture.find(defs, ContentFixture.ASK) as InvestigationDef]
	_assert_error(defs, "%s: %s does not search a stop, so it cannot reveal %s" % [STOP, ContentFixture.ASK, DARK])


# Card #175: what goes round with the stop is seen from the arrival and taken only
# in the dark, so nothing else may show it.
func test_a_find_that_goes_round_needs_a_stop_that_turns_and_no_search() -> void:
	var defs := ContentFixture.region_with_stop()
	var entry := _stop(defs).finds[1]
	entry.turns_in_the_dark = true
	_assert_error(defs, "%s: %s goes round, and the stop does not turn" % [STOP, DARK])
	_assert_error(defs, "%s: %s goes round, so it is in plain sight and no search shows it" % [STOP, DARK])
	_stop(defs).turn_seconds = 12
	entry.revealed_by.clear()
	entry.shown_by_lightning = false
	entry.in_plain_sight = true
	assert_eq(ContentFixture.db(defs).errors, PackedStringArray())


func test_a_find_tied_to_nothing_that_turns_is_an_error() -> void:
	var defs := _in_3d()
	var entry := _stop(defs).finds[1]
	entry.turns_in_the_dark = true
	entry.tied_to = &"nowhere"
	_assert_error(defs, "%s: %s is tied to nowhere, and no piece that turns has it" % [STOP, DARK])
	var carousel := (ContentDB.load_dir().stop(&"stop.feira.carousel") as StopDef).duplicate(true) as StopDef
	assert_eq(ContentDB.check_stop_model(carousel), PackedStringArray())
	var mask := carousel.finds.filter(func(found: StopFindDef) -> bool: return found.turns_in_the_dark)[0] as StopFindDef
	var ring := carousel.model.pieces.filter(func(piece: StopPieceDef) -> bool: return piece.turns)[0] as StopPieceDef
	# Neither the piece itself nor what stays on the ground goes round.
	for wrong: StringName in [ring.model.get_state().get_node_name(0), ring.stays[0]]:
		mask.tied_to = wrong
		assert_eq(ContentDB.check_stop_model(carousel).size(), 1, "tied to %s" % wrong)
	mask.tied_to = &"tripo_horse_pale_2"
	carousel.model.pieces.append(ring)
	assert_eq(ContentDB.check_stop_model(carousel).size(), 1, "two pieces turn")


# Either way the rumor would be a lie in every run.
func test_a_rumor_of_a_find_that_is_not_at_its_point_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	(ContentFixture.find(defs, ContentFixture.RUMOR_FAR) as RumorDef).find = _stop(defs).finds[1].find
	_assert_error(defs, "%s: %s is not among the finds of its point" % [ContentFixture.RUMOR_FAR, DARK])


# One could be true and the other false in the same run.
func test_two_rumors_of_the_same_find_are_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	for id: StringName in [ContentFixture.RUMOR_NEAR, ContentFixture.RUMOR_NEAR_LIE]:
		(ContentFixture.find(defs, id) as RumorDef).find = _stop(defs).finds[1].find
	_assert_error(defs, "%s: more than one rumor speaks of %s" % [STOP, DARK])


func test_a_find_without_an_image_or_a_size_is_an_error() -> void:
	var defs := ContentFixture.region_with_stop()
	var dark := ContentFixture.find(defs, DARK) as FindDef
	dark.texture = null
	dark.height = 0.0
	_assert_error(defs, "%s: it has no image" % DARK)
	_assert_error(defs, "%s: it needs a height above zero" % DARK)


func _stop(defs: Array[Resource]) -> StopDef:
	return ContentFixture.find(defs, STOP) as StopDef


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var errors := ContentFixture.db(defs).errors
	assert_has(errors, expected, "errors were: %s" % [errors])


func _in_3d() -> Array[Resource]:
	var defs := ContentFixture.region_with_stop()
	ContentFixture.stand_in_3d(defs)
	return defs
