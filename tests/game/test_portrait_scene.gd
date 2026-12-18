# The portrait at the door (card #44): it shows a tell only once the core has
# recorded it as seen (tell_seen), so the scene never decides what the visitor
# gives away. An impostor here shows every tell of the creature and a human
# only the quirk of blinking a lot, so each test knows what can be seen.
#
# The shader itself (game/door/portrait.gdshader) needs a renderer: its tests
# are in tests/render/render_test_portrait.gd. Here, headless, the tests read
# the shader parameters the scene sets. The Game autoload is shared by every
# test file, so its catalog and run are put back after this file.
extends GutTest

const PORTRAIT_SCENE := "res://game/door/portrait.tscn"
const Portrait := preload("res://game/door/portrait.gd")
const IMPOSTOR := &"visitor.a_impostor"
const HUMAN := &"visitor.b_human"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
const LIGHTNING := &"investigation.lightning"
const FRAME := 1.0 / 60.0

var _portrait: Node3D
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func before_each() -> void:
	var defs: Array[Resource] = []
	var tells: Array[TellDef] = []
	for file: String in ResourceLoader.list_directory("res://content/door"):
		var def: Resource = load("res://content/door".path_join(file))
		defs.append(def)
		if def is TellDef:
			tells.append(def)
	defs.append(ContentFixture.balance(tells, tells.size()))
	var impostor := ContentFixture.visitor(IMPOSTOR, 1.0)
	impostor.portrait = load("res://tests/fixtures/portrait_hat_man.tres")
	var human := ContentFixture.visitor(HUMAN, 0.0)
	human.portrait = load("res://tests/fixtures/portrait_hooded_woman.tres")
	human.quirks = [load("res://content/door/tell_blink_rhythm.tres") as TellDef]
	defs.append_array([impostor, human, impostor.portrait, human.portrait])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	Game.start_run(1)
	_portrait = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(_portrait)
	# Stepped by hand, so a test knows how much time went by.
	_portrait.set_process(false)


func test_the_visitor_at_the_door_shows_their_portrait() -> void:
	assert_true(_figure().visible)
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture)


func test_the_next_visitor_brings_their_own_portrait() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture)
	assert_eq(_param(&"eyes_closed"), (Game.content.visitor(HUMAN).portrait as PortraitDef).eyes_closed)
	assert_eq(_param(&"relief"), (Game.content.visitor(HUMAN).portrait as PortraitDef).normal_map)


func test_nobody_at_the_door_shows_nobody() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	Game.submit(HoldDoor.new(HUMAN))
	assert_false(_figure().visible)


func test_a_door_empty_from_the_start_shows_nobody() -> void:
	# The scene can load with nobody knocking (a run between visitors, or no run
	# yet): the empty quad of the scene file must not show.
	Game.submit(HoldDoor.new(IMPOSTOR))
	Game.submit(HoldDoor.new(HUMAN))
	var fresh: Node3D = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(fresh)
	assert_false((fresh.get_node("Figure") as MeshInstance3D).visible, "the figure")
	assert_false((fresh.get_node("Shadow") as MeshInstance3D).visible, "the shadow")


func test_the_figure_is_the_size_of_its_portrait_standing_on_the_waist() -> void:
	# The two test portraits differ in width (137 and 125 px): each quad takes
	# its own, and its bottom edge stays at the node, where the waist goes.
	for visitor: StringName in [IMPOSTOR, HUMAN]:
		var texture := (Game.content.visitor(visitor).portrait as PortraitDef).texture
		var expected := Vector2(texture.get_width(), texture.get_height() + Portrait.HEADROOM) * Portrait.PIXEL_SIZE
		assert_eq((_figure().mesh as QuadMesh).size, expected, "%s quad" % visitor)
		assert_almost_eq(_figure().position.y - expected.y / 2.0, 0.0, 0.0001, "%s waist" % visitor)
		Game.submit(HoldDoor.new(visitor))


func test_two_portraits_never_share_their_material_or_quad() -> void:
	# The scene changes its materials and quads in play: shared, two visitors on
	# screen at once (the periscope, a crowd) would wear one face.
	var other: Node3D = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(other)
	for node: String in ["Figure", "Shadow", "Backdrop"]:
		var a := _portrait.get_node(node) as MeshInstance3D
		var b := other.get_node(node) as MeshInstance3D
		assert_ne(a.material_override, b.material_override, "%s material" % node)
	assert_ne(_figure().mesh, (other.get_node("Figure") as MeshInstance3D).mesh, "figure quad")


func test_a_portrait_the_catalog_rejected_is_not_shown() -> void:
	# The game only logs catalog errors and carries on, so a broken portrait
	# still reaches the door: it must not take the scene down with it.
	var broken := ContentFixture.portrait(&"portrait.broken")
	broken.eye_points = PackedVector2Array([Vector2(7, 7)])
	(Game.content.visitor(IMPOSTOR) as VisitorDef).portrait = broken
	var fresh: Node3D = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(fresh)
	assert_false((fresh.get_node("Figure") as MeshInstance3D).visible)
	assert_push_error("portrait.broken")


func test_before_anything_is_seen_the_impostor_looks_like_anyone() -> void:
	assert_true(_portrait.breathing, "breathing")
	assert_false(_portrait.blinks_fast, "blinking fast")
	assert_false(_portrait.eyes_shine, "eyes shining")
	assert_true(_portrait.casts_shadow, "casting a shadow")


func test_through_the_gap_the_impostor_stops_breathing_and_blinks_fast() -> void:
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	assert_false(_portrait.breathing)
	assert_true(_portrait.blinks_fast)


func test_a_visitor_who_breathes_rises_and_one_who_does_not_stays_still() -> void:
	var rises := _rises_over(4.0)
	assert_gt(rises.max(), 0.5, "a breathing visitor never rose")
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	assert_eq(_rises_over(4.0).max(), 0.0, "rose without breathing")


func test_blinking_fast_closes_the_eyes_far_more_often() -> void:
	var normal := _blinks_over(6.0)
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	var fast := _blinks_over(6.0)
	assert_between(normal, 1, 3, "normal blinks in 6 s")
	assert_gt(fast, normal * 3, "fast blinks in 6 s: %d against %d" % [fast, normal])


func test_the_impostors_eyes_shine_under_the_lantern() -> void:
	Game.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_true(_portrait.eyes_shine)
	_step(0.1)
	assert_eq(_param(&"shine"), 1.0)


func test_the_shine_waits_for_the_lantern_when_the_visitor_comes_back() -> void:
	# The tell stays seen for the whole run, but the lantern goes back down when
	# the visitor leaves the door: the eyes only shine while it is raised.
	Game.submit(Investigate.new(IMPOSTOR, LANTERN))
	Game.submit(HoldDoor.new(IMPOSTOR))
	Game.submit(HoldDoor.new(HUMAN))
	Game.submit(StartNextDay.new())
	assert_eq(Game.rules.visitor_at_door(), IMPOSTOR, "the impostor is back")
	assert_false(_portrait.eyes_shine)


func test_a_humans_eyes_do_not_shine_under_the_lantern() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	Game.submit(Investigate.new(HUMAN, LANTERN))
	assert_false(_portrait.eyes_shine)


func test_the_lightning_flashes_once_and_the_impostor_casts_no_shadow() -> void:
	assert_eq(_portrait.flash, 0.0, "a flash before the lightning")
	Game.submit(Investigate.new(IMPOSTOR, LIGHTNING))
	assert_gt(_portrait.flash, 0.5, "no flash")
	assert_false(_portrait.casts_shadow)
	_step(2.0)
	assert_eq(_portrait.flash, 0.0, "the flash never ended")
	Game.state_changed.emit()
	assert_eq(_portrait.flash, 0.0, "the same lightning flashed again")


func test_a_human_keeps_their_shadow_in_the_lightning() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	Game.submit(Investigate.new(HUMAN, LIGHTNING))
	assert_gt(_portrait.flash, 0.5)
	assert_true(_portrait.casts_shadow)
	_step(0.02)
	assert_gt(_shadow_param(&"strength"), 0.0, "the shadow is not drawn in the flash")


func test_regression_lightning_that_ends_the_patience_still_flashes_on_the_impostor() -> void:
	# REGRESSÃO (card #74): the core records the tell as seen as the visitor goes,
	# but the scene swapped to the next portrait at once and zeroed the flash.
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, LIGHTNING))
	assert_eq(Game.rules.visitor_at_door(), HUMAN, "the impostor forced the door")
	assert_gt(_portrait.flash, 0.5, "no flash")
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "the impostor's face")
	assert_false(_portrait.casts_shadow, "the missing shadow")
	_step(0.02)
	assert_eq(_shadow_param(&"strength"), 0.0, "a shadow drawn in the flash")
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture, "the next one never came")
	assert_eq(_portrait.flash, 0.0, "the flash never ended")


func test_regression_lightning_that_ends_the_patience_shows_the_human_shadow_as_they_go() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	(Game.content.visitor(HUMAN) as VisitorDef).patience = 1
	Game.submit(Investigate.new(HUMAN, LIGHTNING))
	assert_eq(Game.rules.visitor_at_door(), &"", "the human left")
	assert_gt(_portrait.flash, 0.5, "no flash")
	assert_true(_figure().visible, "the human vanished before the flash")
	_step(0.02)
	assert_gt(_shadow_param(&"strength"), 0.0, "the shadow is not drawn in the flash")
	_step(Portrait.departure_seconds(Game.rules, HUMAN) + FRAME)
	assert_false(_figure().visible, "the human stayed at an empty door")


func test_what_happens_during_the_last_flash_shows_once_it_ends() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, LIGHTNING))
	Game.submit(HoldDoor.new(HUMAN))
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "cut short")
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_false(_figure().visible, "the human held out still at the door")


func test_a_lightning_on_the_next_visitor_during_the_last_flash_still_flashes() -> void:
	# REGRESSÃO — card #74, review finding 1: the door plaque waits for the flash
	# too, but whatever reaches the core meanwhile must still show once it ends.
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, LIGHTNING))
	Game.submit(Investigate.new(HUMAN, LIGHTNING))
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture, "the next one never came")
	assert_gt(_portrait.flash, 0.5, "the human's lightning never flashed")
	assert_true(_portrait.casts_shadow)


# REGRESSÃO — card #86: only the lightning held the visitor it sent away, so any
# other action that spent the last patience swapped the portrait at once and
# what it showed was never seen. Matheus decided on 18/12 that every such
# departure holds, the same for a human and an impostor.
# REGRESSÃO — card #86, review finding 1: the gap that spent the last patience
# showed the fast blinking, but the blink waited out the slow rhythm's gap, longer
# than the departure, so the visitor went without blinking once.
func test_the_fast_blinking_the_last_gap_showed_blinks_while_the_visitor_goes() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	assert_eq(Game.rules.visitor_at_door(), HUMAN, "the impostor forced the door")
	assert_true(_portrait.blinks_fast)
	var blinks := _blinks_over(Portrait.departure_seconds(Game.rules, IMPOSTOR) - FRAME)
	assert_gt(blinks, 1, "blinks while going")


# Card #86: the encounter's queries stop at the door, so the shine comes with the
# lantern that sent the visitor away.
func test_the_lantern_that_sent_the_impostor_away_shows_their_eyes_shine() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, LANTERN))
	assert_eq(Game.rules.visitor_at_door(), HUMAN, "the impostor forced the door")
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "the impostor's face")
	assert_true(_portrait.eyes_shine, "the eyes went dark as they went")


func test_a_visitor_another_action_sent_away_stays_in_view_as_they_go() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, &"investigation.ask"))
	assert_eq(Game.rules.visitor_at_door(), HUMAN, "the impostor forced the door")
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "gone before the answer")
	assert_eq(_portrait.flash, 0.0, "asking struck a lightning")
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture, "the next one never came")


func test_the_humans_quirk_shows_once_seen_and_they_still_breathe() -> void:
	Game.submit(HoldDoor.new(IMPOSTOR))
	assert_false(_portrait.blinks_fast, "the quirk shows before it is seen")
	Game.submit(Investigate.new(HUMAN, DOOR_GAP))
	assert_true(_portrait.blinks_fast)
	assert_true(_portrait.breathing)


func _step(seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		_portrait._process(FRAME)


func _rises_over(seconds: float) -> Array[float]:
	var rises: Array[float] = []
	for i: int in roundi(seconds / FRAME):
		_portrait._process(FRAME)
		rises.append(float(_param(&"rise")))
	return rises


# Counts each time the eyes go from open to shut.
func _blinks_over(seconds: float) -> int:
	var blinks := 0
	var was_shut := false
	for i: int in roundi(seconds / FRAME):
		_portrait._process(FRAME)
		var shut := float(_param(&"eyes_shut")) > 0.5
		if shut and not was_shut:
			blinks += 1
		was_shut = shut
	return blinks


func _param(name: StringName) -> Variant:
	var figure := _portrait.get_node("Figure") as MeshInstance3D
	return (figure.material_override as ShaderMaterial).get_shader_parameter(name)


func _shadow_param(name: StringName) -> Variant:
	var shadow := _portrait.get_node("Shadow") as MeshInstance3D
	return (shadow.material_override as ShaderMaterial).get_shader_parameter(name)


func _figure() -> MeshInstance3D:
	return _portrait.get_node("Figure") as MeshInstance3D
