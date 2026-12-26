# The portrait at the door (card #44): it shows a tell only once the core has
# recorded it as seen (tell_seen), so the scene never decides what the visitor
# gives away. An impostor here shows every tell of the creature and a human
# only the quirk of blinking a lot, so each test knows what can be seen. The
# lightning is the weather (card #90): it falls as time passes, and flashes
# whoever is at the door.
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
const WAIT := &"investigation.wait"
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
	var balance := ContentFixture.balance(tells)
	balance.impostor_min_tells = balance.guaranteed_slots().size()
	defs.append(balance)
	var impostor := ContentFixture.visitor(IMPOSTOR, 1.0)
	impostor.portrait = load("res://tests/fixtures/portrait_hat_man.tres")
	var human := ContentFixture.visitor(HUMAN, 0.0)
	human.portrait = load("res://tests/fixtures/portrait_hooded_woman.tres")
	human.quirks = [load("res://content/door/tell_blink_rhythm.tres") as TellDef]
	defs.append_array([impostor, human, impostor.portrait, human.portrait])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(1)
	Knocks.everyone(Game.rules)
	# Force all clues for the portrait, including optional and alternative ones.
	var every: Array[StringName] = []
	for tell: TellDef in tells:
		every.append(tell.id)
	Game.rules.state.visitors[IMPOSTOR].tells = every
	_portrait = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(_portrait)
	# Stepped by hand, so a test knows how much time went by.
	_portrait.set_process(false)


func test_the_visitor_at_the_door_shows_their_portrait() -> void:
	assert_true(_figure().visible)
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture)


# Card #196: the other of two who knock together, over the shoulder of the one at the gap.
func test_the_one_beside_shows_and_the_two_trade_places() -> void:
	var other: Node3D = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	other.beside = true
	add_child_autofree(other)
	other.set_process(false)
	var figure := other.get_node("Figure") as MeshInstance3D
	assert_false(figure.visible, "nobody is beside")
	Game.rules.state.visitors[HUMAN].place = VisitorInstance.BESIDE
	Game.state_changed.emit()
	assert_true(figure.visible)
	assert_false((other.get_node("Backdrop") as Node3D).visible, "it would hide what is behind the first")
	var shown := func() -> Texture2D: return (figure.material_override as ShaderMaterial).get_shader_parameter(&"portrait")
	assert_eq(shown.call(), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture)
	# Lit by the same flash, or they would read as the shadow the first may lack; with none
	# of their own to be taken for it, and behind the first's.
	Game.fact_recorded.emit(Fact.new(FactTypes.LIGHTNING_STRUCK, 1, {"visitor": IMPOSTOR}))
	assert_gt(float(other.get(&"flash")), 0.0)
	assert_false(other.get(&"casts_shadow"))
	assert_true(Game.submit(TurnTo.new(HUMAN)))
	assert_eq(shown.call(), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture, "with nobody leaving")
	assert_true(Game.submit(IgnoreVisitor.new(HUMAN)))
	assert_false(figure.visible)


func test_the_next_visitor_brings_their_own_portrait() -> void:
	_hold(IMPOSTOR)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture)
	assert_eq(_param(&"eyes_closed"), (Game.content.visitor(HUMAN).portrait as PortraitDef).eyes_closed)
	assert_eq(_param(&"relief"), (Game.content.visitor(HUMAN).portrait as PortraitDef).normal_map)


func test_nobody_at_the_door_shows_nobody() -> void:
	_hold(IMPOSTOR)
	_hold(HUMAN)
	assert_false(_figure().visible)


func test_a_door_empty_from_the_start_shows_nobody() -> void:
	# The scene can load with nobody knocking (a run between visitors, or no run
	# yet): the empty quad of the scene file must not show.
	_hold(IMPOSTOR)
	_hold(HUMAN)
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
		_hold(visitor)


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
	_hold(IMPOSTOR)
	_hold(HUMAN)
	Knocks.again(Game.rules)
	Game.state_changed.emit()
	assert_eq(Game.rules.visitor_at_door(), IMPOSTOR, "the impostor is back")
	assert_false(_portrait.eyes_shine)


func test_a_humans_eyes_do_not_shine_under_the_lantern() -> void:
	_hold(IMPOSTOR)
	Game.submit(Investigate.new(HUMAN, LANTERN))
	assert_false(_portrait.eyes_shine)


func test_the_lightning_flashes_once_and_the_impostor_casts_no_shadow() -> void:
	assert_eq(_portrait.flash, 0.0, "a flash before the lightning")
	_look_through_the_gap(IMPOSTOR)
	_lightning()
	assert_gt(_portrait.flash, 0.5, "no flash")
	assert_false(_portrait.casts_shadow)
	_step(2.0)
	assert_eq(_portrait.flash, 0.0, "the flash never ended")
	Game.state_changed.emit()
	assert_eq(_portrait.flash, 0.0, "the same lightning flashed again")


func test_a_human_keeps_their_shadow_in_the_lightning() -> void:
	_hold(IMPOSTOR)
	_look_through_the_gap(HUMAN)
	_lightning()
	assert_gt(_portrait.flash, 0.5)
	assert_true(_portrait.casts_shadow)
	_step(0.02)
	assert_gt(_shadow_param(&"strength"), 0.0, "the shadow is not drawn in the flash")


# REGRESSÃO — review of #90: every lightning flashed the portrait, so walking
# by the open gap an impostor the core had not seen in it cast a shadow, a false
# sign of a human. The flash lights only whom the core says it showed.
func test_a_lightning_the_core_did_not_count_lights_no_one() -> void:
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	_lightning()
	assert_eq(_portrait.flash, 0.0, "lit walking by the gap")
	_step(0.02)
	assert_eq(_shadow_param(&"strength"), 0.0, "a shadow behind the impostor")


# Waiting is not the lightning: it only lets time run (card #90).
func test_waiting_strikes_no_lightning() -> void:
	Game.submit(Investigate.new(IMPOSTOR, WAIT))
	assert_eq(_portrait.flash, 0.0)


# REGRESSÃO — review of #90: a visitor an action sent away stays in view while
# they go (#86), but the core already looks at whoever comes next, and did not
# see them in a lightning then: lit, an impostor going cast a shadow.
func test_a_lightning_while_a_visitor_goes_does_not_light_them() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	assert_eq(Game.rules.visitor_at_door(), HUMAN, "the impostor forced the door")
	_lightning()
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "the impostor's face")
	assert_eq(_portrait.flash, 0.0, "lit as they went")
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_eq(_param(&"portrait"), (Game.content.visitor(HUMAN).portrait as PortraitDef).texture, "the next one never came")


func test_what_happens_during_a_departure_shows_once_it_ends() -> void:
	(Game.content.visitor(IMPOSTOR) as VisitorDef).patience = 1
	Game.submit(Investigate.new(IMPOSTOR, DOOR_GAP))
	Game.submit(HoldDoor.new(HUMAN))
	assert_eq(_param(&"portrait"), (Game.content.visitor(IMPOSTOR).portrait as PortraitDef).texture, "cut short")
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) + FRAME)
	assert_false(_figure().visible, "the human held out still at the door")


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
	_hold(IMPOSTOR)
	assert_false(_portrait.blinks_fast, "the quirk shows before it is seen")
	Game.submit(Investigate.new(HUMAN, DOOR_GAP))
	assert_true(_portrait.blinks_fast)
	assert_true(_portrait.breathing)


# The player stands at the door and opens the gap on this visitor: they are in
# view when a lightning falls.
func _look_through_the_gap(visitor_id: StringName) -> void:
	Game.submit(EnterPost.new(RunState.POST_DOOR))
	Game.submit(Investigate.new(visitor_id, DOOR_GAP))


# Card #94: whoever the door answered goes as the answer says, up onto the step or aside out of the gap (the backdrop stands just
# behind them, so there is no depth to go back into), and the next portrait
# stands where they stood.
# Card #215 (Matheus, 26/12): they came at the eyes and dissolved there (#115).
# Now they stand still, and are gone from the doorway once the dark is whole.
func test_who_is_let_in_stands_still_until_the_dark_takes_them() -> void:
	Game.submit(OpenDoor.new(IMPOSTOR))
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) - 2.0 * FRAME)
	assert_eq(_portrait.leave_offset(), Vector3.ZERO, "came at the eyes")
	assert_true(_figure().visible, "gone before the dark")
	_portrait.leave_the_doorway()
	assert_false(_figure().visible, "still in the doorway")
	assert_false((_portrait.get_node("Backdrop") as MeshInstance3D).visible)
	_step(4.0 * FRAME)
	assert_true(_figure().visible, "the next one never came")


func test_nobody_leaves_the_doorway_without_going_in() -> void:
	_portrait.leave_the_doorway()
	assert_true(_figure().visible)


func test_who_climbs_goes_up_onto_the_step() -> void:
	Game.submit(LetClimb.new(IMPOSTOR))
	_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) - 2.0 * FRAME)
	assert_gt(_portrait.leave_offset().y, 0.1)


func test_who_is_turned_away_walks_out_of_the_gap() -> void:
	for command: Command in [HoldDoor.new(IMPOSTOR), IgnoreVisitor.new(IMPOSTOR)]:
		ContentFixture.start_game_at_the_door(1)
		Knocks.everyone(Game.rules)
		Game.state_changed.emit()
		Game.submit(command)
		_step(Portrait.departure_seconds(Game.rules, IMPOSTOR) - 2.0 * FRAME)
		assert_lt(_portrait.leave_offset().x, -0.1, "%s" % command.get_script().get_global_name())
		_step(4.0 * FRAME)
		assert_eq(_portrait.leave_offset(), Vector3.ZERO, "the next one stands where they stood")


# REGRESSÃO — card #113: whoever answers the option that ended their patience stands there
# while it is read, and goes as the door says what became of them.
func test_who_answers_as_the_patience_ends_stands_until_it_is_read() -> void:
	var visitor := Game.content.visitor(IMPOSTOR)
	var pages: Array[String] = []
	for i: int in 12:
		pages.append("line.long.%d" % i)
	var who := ContentFixture.choice(&"question.a.who", ContentFixture.line(pages))
	visitor.patience = 1
	visitor.greeting = ContentFixture.line(["line.a.greeting"], [who])
	var defs: Array[Resource] = [visitor, visitor.portrait]
	defs.append_array(ContentFixture.door())
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(1)
	Knocks.everyone(Game.rules)
	_portrait.free()
	_portrait = (load(PORTRAIT_SCENE) as PackedScene).instantiate()
	add_child_autofree(_portrait)
	_portrait.set_process(false)
	Game.submit(Choose.new(IMPOSTOR, &"question.a.who"))
	assert_eq(Game.rules.encounter_end(IMPOSTOR), FactTypes.DOOR_FORCED)
	var answer := Portrait.answer_seconds(Game.rules, IMPOSTOR)
	assert_gt(answer / Portrait.departure_seconds(Game.rules, IMPOSTOR), Portrait.MOVE_FROM, "too short an answer to tell")
	_step(answer - 2.0 * FRAME)
	assert_eq(_portrait.leave_offset(), Vector3.ZERO, "walked off in the middle of the answer")


# Holds the door against the visitor and lets them go: since card #94 every
# answer holds them in view for a while.
func _hold(visitor: StringName) -> void:
	Game.submit(HoldDoor.new(visitor))
	_step(Portrait.departure_seconds(Game.rules, visitor) + FRAME)


# Time runs to the next lightning of the day's weather.
func _lightning() -> void:
	Game.submit(PassTime.new(Game.rules.state.next_lightning - Game.rules.state.time_of_day))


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


# The visitor keeps the red of the refuge's fire off their face with their own
# outline (card #97), as it breathes, and lets go of it once they are in.
func test_the_cover_follows_the_figure() -> void:
	var cover := _figure().get_node("AccentCover") as MeshInstance3D
	var material := cover.material_override as ShaderMaterial
	for name: StringName in [&"size", &"headroom", &"shoulders"]:
		assert_eq(material.get_shader_parameter(name), _param(name), "%s" % name)
	assert_eq(material.get_shader_parameter(&"cutout"), _param(&"portrait"))
	_portrait._process(Portrait.BREATH_PERIOD * 0.4)
	assert_eq(material.get_shader_parameter(&"rise"), _param(&"rise"))
	assert_true(cover.visible)
	assert_true(Game.submit(OpenDoor.new(IMPOSTOR)))
	_portrait.leave_the_doorway()
	assert_false(cover.is_visible_in_tree(), "covers who is no longer there")
