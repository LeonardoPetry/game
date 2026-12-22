# The catalog checks for the stage of card #48 (docs/arquitetura.md, section 5):
# a stage with a layer the carriage could never see, or a region with nothing
# outside its roads, fails here, in the gate, instead of showing the void.
extends GutTest

const REGION := ContentFixture.REGION
const STAGE := ContentFixture.STAGE
const FEIRA := &"region.feira"


func test_the_feira_rides_through_a_sky_and_its_layers() -> void:
	var feira := ContentDB.load_dir().region(FEIRA)
	assert_not_null(feira, "the catalog has no Feira")
	if feira == null:
		return
	assert_not_null(feira.stage, "the Feira has no stage")
	assert_not_null(feira.stage.sky)
	assert_gt(feira.stage.layers.size(), 1)


# Card #127: the run begins at the refuge, and with no stage there the windows
# showed one flat dark, as if the game had not loaded.
func test_the_refuge_has_a_sky_a_layer_and_a_ground() -> void:
	var refuge := ContentDB.load_dir().refuge_stage()
	assert_not_null(refuge, "nothing stands outside the refuge")
	if refuge == null:
		return
	assert_not_null(refuge.sky)
	assert_gt(refuge.layers.size(), 0)
	assert_not_null(refuge.ground)


# No region uses the refuge's stage, and that one is no error.
func test_the_refuge_s_stage_needs_no_region() -> void:
	assert_eq(ContentFixture.db(ContentFixture.with_refuge_stage()).errors, PackedStringArray())


# A region with the refuge's stage would ride through the place it left.
func test_a_region_with_the_refuge_s_stage_is_an_error() -> void:
	var defs := ContentFixture.with_refuge_stage()
	defs.erase(_stage(defs))
	_find(defs, REGION).set(&"stage", _find(defs, ContentDB.REFUGE_STAGE))
	_assert_error(defs, "%s: its stage is the refuge's" % REGION)


func test_a_region_without_a_stage_is_an_error() -> void:
	var defs := ContentFixture.region()
	_find(defs, REGION).set(&"stage", null)
	_assert_error(defs, "%s: it has no stage" % REGION)


func test_a_stage_outside_the_catalog_is_an_error() -> void:
	var defs := ContentFixture.region()
	defs.erase(_find(defs, STAGE))
	_assert_error(defs, "%s: '%s' is not in the catalog" % [REGION, STAGE])


# REGRESSÃO — review of #48, block 1: a stage no region uses passed the
# catalog, like a map no region used before #54; its sky and layers never show.
func test_a_stage_no_region_uses_is_an_error() -> void:
	var defs := ContentFixture.region()
	var spare := ContentFixture.stage()
	spare.id = &"stage.spare"
	defs.append(spare)
	_assert_error(defs, "stage.spare: no region uses it")


func test_a_stage_without_a_sky_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).sky = null
	_assert_error(defs, "%s: it has no sky" % STAGE)


func test_a_stage_without_layers_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers.clear()
	_assert_error(defs, "%s: it has no layers" % STAGE)


func test_an_empty_layer_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[1] = null
	_assert_error(defs, "%s: layer 1 is empty" % STAGE)


func test_a_layer_without_an_image_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[0].texture = null
	_assert_error(defs, "%s: layer 0 has no image" % STAGE)


func test_a_layer_at_no_distance_or_of_no_height_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[0].distance = 0.0
	_stage(defs).layers[1].height = -1.0
	_assert_error(defs, "%s: layer 0 needs a distance and a height above zero" % STAGE)
	_assert_error(defs, "%s: layer 1 needs a distance and a height above zero" % STAGE)


# REGRESSÃO — review of #48, block 1: a layer of no height past the fog showed
# only the first problem, and the second waited for the next gate.
func test_a_layer_of_no_height_past_the_fog_shows_both_problems() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[0].height = 0.0
	_stage(defs).layers[0].distance = _stage(defs).fog_end + 1.0
	_assert_error(defs, "%s: layer 0 needs a distance and a height above zero" % STAGE)
	_assert_error(defs, "%s: layer 0 stands where the fog already hides everything" % STAGE)


# REGRESSÃO — review of #48, block 1: a rise of minus the height buried the
# whole layer under the ground, and the catalog let it pass.
func test_a_layer_sunk_whole_under_the_ground_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[1].rise = -_stage(defs).layers[1].height
	_assert_error(defs, "%s: layer 1 is sunk whole under the ground" % STAGE)


func test_a_fog_that_ends_before_it_begins_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).fog_end = _stage(defs).fog_begin
	_assert_error(defs, "%s: the fog must end past where it begins" % STAGE)


# Past the end of the fog a layer is all fog: it would cost a panel and never
# show (card #48).
func test_a_layer_past_the_end_of_the_fog_is_an_error() -> void:
	var defs := ContentFixture.region()
	_stage(defs).layers[1].distance = _stage(defs).fog_end
	_assert_error(defs, "%s: layer 1 stands where the fog already hides everything" % STAGE)


func _stage(defs: Array[Resource]) -> StageDef:
	return _find(defs, STAGE) as StageDef


func _find(defs: Array[Resource], id: StringName) -> Resource:
	var def := ContentFixture.find(defs, id)
	assert_not_null(def, "no %s in the fixture" % id)
	return def


func _assert_error(defs: Array[Resource], expected: String) -> void:
	var errors := ContentFixture.db(defs).errors
	assert_has(errors, expected, "errors were: %s" % [errors])
