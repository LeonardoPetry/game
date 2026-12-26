# The content catalog of docs/arquitetura.md, section 5: everything in content/
# loads, is indexed by its stable id and is validated (ids, references,
# translation keys). The same validation runs in CI through this file.
extends GutTest

const TEST_VISITOR := &"visitor.test_knocker"
const TEST_RULE := &"rule.test.opened_and_returned"
const FIXTURES := "res://tests/fixtures"


func test_the_real_catalog_loads_without_errors() -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.errors, PackedStringArray(), "content/ has errors")


# REGRESSÃO — card #82: the test visitors and rule lived in content/test/ and
# knocked in the game next to the Feira's; they live in tests/fixtures/, which
# the game's catalog never loads.
func test_the_game_catalog_holds_no_test_content() -> void:
	var db := ContentDB.load_dir()
	assert_null(db.visitor(TEST_VISITOR))
	assert_gt(db.visitors().size(), 0, "the game has visitors")
	for visitor: VisitorDef in db.visitors():
		assert_false(String(visitor.id).begins_with("visitor.test_"), "%s knocks in the game" % visitor.id)
	for checkpoint: StringName in Checkpoints.ALL:
		for rule: ConsequenceRuleDef in db.rules_at(checkpoint):
			assert_ne(rule.id, TEST_RULE, "the test rule fires in the game")


func test_the_test_fixtures_load_into_a_valid_catalog() -> void:
	var defs: Array[Resource] = []
	for file: String in ResourceLoader.list_directory(FIXTURES):
		if file.ends_with(".tres"):
			defs.append(load(FIXTURES.path_join(file)))
	for folder: String in ["res://content/door", "res://content/balance"]:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))
	var db := ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(db.errors, PackedStringArray())
	assert_not_null(db.visitor(TEST_VISITOR))
	assert_not_null(db.visitor(&"visitor.test_hooded"))


func test_a_valid_set_has_no_errors() -> void:
	var db := ContentFixture.db([_visitor(), _rule()])
	assert_eq(db.errors, PackedStringArray())


# The lists are kept since card #146, in id order whatever order the files came
# in, and whoever asks may change the one they got.
func test_the_lists_come_in_id_order_and_are_the_caller_s_own() -> void:
	var first := ContentFixture.visitor(&"visitor.a")
	var last := ContentFixture.visitor(&"visitor.z")
	var defs := ContentFixture.door()
	defs.append_array([last, first])
	var db := ContentFixture.db(defs)
	var visitors := db.visitors()
	assert_eq(visitors, [first, last] as Array[VisitorDef])
	var actions := db.investigations()
	assert_gt(actions.size(), 1)
	for i: int in range(1, actions.size()):
		assert_lt(String(actions[i - 1].id), String(actions[i].id))
	var known := [visitors.size(), actions.size()]
	visitors.clear()
	actions.clear()
	assert_eq([db.visitors().size(), db.investigations().size()], known)


func test_a_repeated_id_is_an_error() -> void:
	_assert_error([_visitor(), _visitor()], "visitor.a")


func test_an_id_without_its_type_prefix_is_an_error() -> void:
	_assert_error([ContentFixture.visitor(&"rule.a")], "rule.a")


func test_an_id_that_is_not_lowercase_is_an_error() -> void:
	_assert_error([ContentFixture.visitor(&"visitor.HatMan")], "visitor.HatMan")


func test_a_missing_translation_key_is_an_error() -> void:
	var visitor := _visitor()
	var translation := _translation_for(visitor)
	visitor.name_key = "visitor.a.not_translated"
	_assert_has_error(ContentDB.from_defs([visitor], translation), "visitor.a.not_translated")


# The reaction to being held is part of the personality (card #94): one of the
# three, with the line they say.
func test_an_unknown_held_reaction_is_an_error() -> void:
	var visitor := _visitor()
	visitor.held_reaction = &"shrugs"
	_assert_error([visitor], "shrugs")


func test_a_missing_held_line_is_an_error() -> void:
	var visitor := _visitor()
	var translation := _translation_for(visitor)
	translation.add_message(visitor.held_line_key, "fala")
	visitor.held_line_key = "visitor.a.held_not_translated"
	_assert_has_error(ContentDB.from_defs([visitor], translation), "visitor.a.held_not_translated")


# Without a body, whoever went in is seen neither on the bench nor at the fire
# (cards #126, #135 and #148).
func test_every_visitor_has_their_own_body() -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.visitors().size(), 7)
	for visitor: VisitorDef in db.visitors():
		var id := visitor.id
		var body := visitor.body
		assert_not_null(body, id)
		if body != null:
			assert_eq(ContentDB.check_body(id, body), PackedStringArray())
			assert_string_contains(body.model.resource_path, String(id).trim_prefix("visitor."), "someone else's body")


# REGRESSÃO — review of #135: the bride's and the mother's closed lids were
# lighter than their eyes, and each blink flashed two blank ovals, which reads as
# an impostor's sign.
func test_a_blink_never_lights_the_eyes_up() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		if visitor.body == null:
			continue
		var open := visitor.body.albedo.get_image()
		var shut := visitor.body.eyes_closed.get_image()
		var changed := 0
		var lighter := 0.0
		for y: int in open.get_height():
			for x: int in open.get_width():
				var before := open.get_pixel(x, y)
				var after := shut.get_pixel(x, y)
				if before != after:
					changed += 1
					lighter += after.get_luminance() - before.get_luminance()
		assert_gt(changed, 0, "%s never blinks" % visitor.id)
		assert_lt(lighter / maxi(changed, 1), 0.0, "the closed lids of %s" % visitor.id)


# Whoever sits at the refuge's fire has something to say there (card #133).
func test_every_visitor_with_a_body_has_lines_for_the_fire() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		if visitor.body != null:
			assert_gt(visitor.fire_lines.size(), 1, visitor.id)


func test_a_missing_line_for_the_fire_is_an_error() -> void:
	var visitor := _visitor()
	visitor.fire_lines = ["line.a.fire.not_translated"]
	_assert_has_error(ContentDB.from_defs([visitor], _translation_for(visitor)), "line.a.fire.not_translated")


func test_a_visitor_with_only_some_words_of_the_watch_is_an_error() -> void:
	var visitor := ContentFixture.with_lookout(_visitor())
	visitor.lookout_near_key = ""
	assert_true("\n".join(ContentFixture.db([visitor]).errors).contains("all four words of the watch"))


# Card #162: one who never errs, or a human who errs more, would be known by a word.
func test_a_watch_whose_errors_give_anyone_away_is_an_error() -> void:
	for case: Array in [[0.0, 0.3], [0.4, 0.3], [0.2, 1.0]]:
		var balance := ContentFixture.find(ContentFixture.door(), &"balance.door") as BalanceDef
		balance.lookout_wrong_human = case[0]
		balance.lookout_wrong_impostor = case[1]
		assert_true("\n".join(ContentDB._check_lookout(balance)).contains("must err sometimes"), "%s" % [case])


func test_a_watch_with_impossible_times_is_an_error() -> void:
	for case: Array in [
		[&"lookout_late", 1.5, "late by a chance"], [&"lookout_late_seconds", 0.0, "late by a chance"],
		[&"lookout_first_seconds", 0.0, "late by a chance"], [&"lookout_least", 90.0, "between least and most"],
		[&"lookout_near_seconds", 0.0, "some way behind"],
	]:
		var balance := ContentFixture.find(ContentFixture.door(), &"balance.door") as BalanceDef
		balance.set(case[0], case[1])
		assert_true("\n".join(ContentDB._check_lookout(balance)).contains(case[2]), "%s" % [case])


# What an impostor leaves behind on the last night (card #50).
func test_every_visitor_leaves_a_scene_for_the_morning() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		assert_ne(visitor.morning_key, "", visitor.id)


func test_a_missing_scene_of_the_morning_is_an_error() -> void:
	var visitor := _visitor()
	visitor.morning_key = "line.a.morning.not_translated"
	_assert_has_error(ContentDB.from_defs([visitor], _translation_for(visitor)), "line.a.morning.not_translated")


# What the others tell of a visitor at the fire (card #130): the mania, the sore
# point and the lie, each with its text.
func test_every_visitor_has_the_three_rumors() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		for key: String in [visitor.quirk_rumor_key, visitor.sore_rumor_key, visitor.lie_rumor_key]:
			assert_ne(key, "", visitor.id)
		assert_eq(visitor.quirks.size(), 1, "%s: the rumor speaks of one mania" % visitor.id)
		assert_not_null(visitor.sore_point, visitor.id)


# On the screen a rumor has only the name of who tells it, so it says whom it is
# about; and if only the true one did, the missing name would give the lie away
# (review of #130).
func test_every_rumor_says_whom_it_is_about() -> void:
	var known_as := {
		"pt_BR": {&"visitor.mother": "boneca", &"visitor.lamplighter": "lampiões", &"visitor.bride": "noiva", &"visitor.masked_boy": "menino", &"visitor.courier": "capuz", &"visitor.ticket_seller": "terno", &"visitor.gravedigger": "coveira"},
		"en": {&"visitor.mother": "doll", &"visitor.lamplighter": "lamps", &"visitor.bride": "bride", &"visitor.masked_boy": "boy", &"visitor.courier": "hood", &"visitor.ticket_seller": "suit", &"visitor.gravedigger": "gravedigger"},
	}
	for language: String in known_as:
		var translation := load("res://i18n/%s.po" % language) as Translation
		for visitor: VisitorDef in ContentDB.load_dir().visitors():
			for key: String in [visitor.quirk_rumor_key, visitor.sore_rumor_key, visitor.lie_rumor_key]:
				assert_string_contains(String(translation.get_message(key)), known_as[language][visitor.id])


func test_a_rumor_without_its_text_is_an_error() -> void:
	for missing: String in ["quirk", "sore", "lie"]:
		var visitor := ContentFixture.with_rumors(_visitor())
		var translation := _translation_for(visitor)
		for matter: String in ["quirk", "sore", "lie"]:
			if matter != missing:
				translation.add_message("%s.%s" % [visitor.id, matter], "boato")
		_assert_has_error(ContentDB.from_defs([visitor], translation), "%s.%s" % [visitor.id, missing])


# Half of them would leave whoever tells it without the lie, or the truth.
func test_a_visitor_with_only_some_rumors_is_an_error() -> void:
	var visitor := ContentFixture.with_rumors(_visitor())
	visitor.lie_rumor_key = ""
	_assert_error([visitor], "all three rumors")


func test_an_unknown_checkpoint_is_an_error() -> void:
	var rule := _rule()
	rule.checkpoint = &"midnight"
	_assert_error([rule], "midnight")


func test_a_rule_without_condition_is_an_error() -> void:
	var rule := _rule()
	rule.condition = null
	_assert_error([rule], "rule.a: a condition is missing")


func test_an_unknown_fact_type_in_a_condition_is_an_error() -> void:
	var rule := _rule()
	rule.condition = ContentFixture.fact_count(&"door_kicked")
	_assert_error([rule], "door_kicked")


# REGRESSÃO — review of #34, finding 5: a typo in a filter key or in the id it
# names passed the catalog and the rule never fired.
func test_a_filter_key_the_fact_type_does_not_carry_is_an_error() -> void:
	var rule := _rule()
	rule.condition = ContentFixture.fact_count(
		FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 1, {"vistor": &"visitor.a"}
	)
	_assert_error([_visitor(), rule], "vistor")


func test_a_filter_naming_an_id_outside_the_catalog_is_an_error() -> void:
	var rule := _rule()
	rule.condition = ContentFixture.fact_count(
		FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 1, {"visitor": &"visitor.hat_mna"}
	)
	_assert_error([_visitor(), rule], "visitor.hat_mna")


func test_a_filter_naming_a_catalog_id_is_valid() -> void:
	var rule := _rule()
	rule.condition = ContentFixture.fact_count(
		FactTypes.DOOR_OPENED, FactCountDef.Comparison.AT_LEAST, 1, {"visitor": &"visitor.a"}
	)
	assert_eq(ContentFixture.db([_visitor(), rule]).errors, PackedStringArray())


# REGRESSÃO — review of #34, finding 13: without the pt_BR translation the
# catalog crashed on the first visitor instead of reporting it.
func test_a_missing_translation_file_is_an_error() -> void:
	var db := ContentDB.from_defs([_visitor()], null)
	_assert_has_error(db, "translation")


func test_a_broken_branch_deep_in_the_tree_is_an_error() -> void:
	var negated := NotDef.new()
	var all := AllOfDef.new()
	all.conditions = [ContentFixture.fact_count(FactTypes.DOOR_OPENED), negated]
	var rule := _rule()
	rule.condition = all
	_assert_error([rule], "rule.a: a condition is missing")


func test_an_empty_all_of_is_an_error() -> void:
	var rule := _rule()
	rule.condition = AllOfDef.new()
	_assert_error([rule], "rule.a: AllOf/AnyOf without conditions")


func test_a_resource_that_is_not_a_def_is_an_error() -> void:
	_assert_error([Resource.new()], "not a content definition")


func test_the_real_catalog_has_the_door() -> void:
	var db := ContentDB.load_dir()
	assert_not_null(db.balance())
	assert_gt(db.balance().impostor_tells.size(), 0)
	assert_not_null(db.investigation(&"investigation.ask"))


# Decided by Leonardo on card #94 (docs/visitantes.md): the lamplighter forces
# the door, the mother and the boy are sad, the bride blames the player.
func test_the_real_catalog_holds_the_decided_reactions_to_the_held_door() -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.visitor(&"visitor.lamplighter").held_reaction, VisitorDef.HELD_FORCES)
	assert_eq(db.visitor(&"visitor.mother").held_reaction, VisitorDef.HELD_SAD)
	assert_eq(db.visitor(&"visitor.bride").held_reaction, VisitorDef.HELD_BLAMES)
	assert_eq(db.visitor(&"visitor.masked_boy").held_reaction, VisitorDef.HELD_SAD)
	assert_eq(db.visitor(&"visitor.courier").held_reaction, VisitorDef.HELD_BLAMES, "card #192")
	assert_eq(db.visitor(&"visitor.ticket_seller").held_reaction, VisitorDef.HELD_SAD, "card #193")
	assert_eq(db.visitor(&"visitor.gravedigger").held_reaction, VisitorDef.HELD_FORCES, "card #194")


func test_the_investigations_come_in_id_order() -> void:
	var periscope := ContentFixture.investigation(&"investigation.periscope")
	var door_gap := ContentFixture.investigation(&"investigation.door_gap")
	# The fixture's door adds ask and lantern after these two.
	var db := ContentFixture.db([periscope, _visitor(), door_gap])
	assert_eq(db.errors, PackedStringArray())
	var ids: Array[StringName] = []
	for action: InvestigationDef in db.investigations():
		ids.append(action.id)
	var expected: Array[StringName] = [
		&"investigation.ask", &"investigation.door_gap", &"investigation.lantern", &"investigation.periscope",
	]
	assert_eq(ids, expected)


# Card #88: an action is taken from a post of the cabin, the one where the
# encounter is (the door, the window) unless it names its own.
func test_an_investigation_from_a_post_outside_the_cabin_is_an_error() -> void:
	var stray := ContentFixture.investigation(&"investigation.stray")
	stray.post = &"roof"
	_assert_error([_visitor(), stray], "investigation.stray: unknown post 'roof'")


func test_the_real_periscope_is_used_from_its_post() -> void:
	var db := ContentDB.load_dir()
	assert_eq(db.investigation(&"investigation.periscope").post, RunState.POST_PERISCOPE)
	for action: InvestigationDef in db.investigations():
		if action.id != &"investigation.periscope":
			assert_eq(action.post, &"", "%s is taken where the encounter is" % action.id)


func test_a_catalog_without_a_balance_is_an_error() -> void:
	var defs: Array[Resource] = [_visitor()]
	_assert_has_error(ContentDB.from_defs(defs, _translation_for(_visitor())), "exactly one balance")


func test_two_balances_are_an_error() -> void:
	var door := ContentFixture.door()
	var second := ContentFixture.balance(door[4].impostor_tells)
	second.id = &"balance.other"
	var defs: Array[Resource] = [second]
	defs.append_array(door)
	_assert_error(defs, "exactly one balance")


func test_hook_shares_past_one_together_are_an_error() -> void:
	var door := ContentFixture.door()
	var balance := ContentFixture.find(door, &"balance.door") as BalanceDef
	balance.hook_follow_share = 0.6
	balance.hook_lost_share = 0.5
	_assert_error(door, "follow and lost shares")


func test_a_balance_asking_more_tells_than_the_creature_has_is_an_error() -> void:
	var door := ContentFixture.door()
	(door[4] as BalanceDef).impostor_min_tells = 3
	_assert_error(door, "balance.door: impostors must show 3 tells")


func test_a_tell_no_action_reveals_is_an_error() -> void:
	var door := ContentFixture.door()
	(door[2] as TellDef).revealed_by = []
	_assert_error(door, "tell.no_breath: no action reveals it")


func test_a_reference_outside_the_catalog_is_an_error() -> void:
	var stray := ContentFixture.investigation(&"investigation.stray")
	var door := ContentFixture.door()
	(door[2] as TellDef).revealed_by = [stray]
	_assert_error(door, "tell.no_breath: 'investigation.stray' is not in the catalog")


func test_a_visitor_with_more_quirks_than_m_is_an_error() -> void:
	var door := ContentFixture.door()
	var visitor := _visitor()
	visitor.quirks = [door[2], door[3]]
	var defs: Array[Resource] = [visitor]
	defs.append_array(door)
	_assert_error(defs, "visitor.a: 2 quirks, a human shows at most 1")


# REGRESSÃO — review of #43, finding 3: the limit M counted distinct ids, so a
# quirk listed twice passed.
func test_a_tell_listed_twice_is_an_error() -> void:
	var door := ContentFixture.door()
	var visitor := _visitor()
	visitor.quirks = [door[3], door[3]]
	var defs: Array[Resource] = [visitor]
	defs.append_array(door)
	_assert_error(defs, "visitor.a: 'tell.eye_shine' is listed twice")


func test_a_visitor_whose_sore_point_is_outside_the_catalog_is_an_error() -> void:
	var visitor := _visitor()
	visitor.sore_point = ContentFixture.investigation(&"investigation.stray")
	_assert_error([visitor], "visitor.a: 'investigation.stray' is not in the catalog")


func test_an_investigation_without_its_translation_is_an_error() -> void:
	var defs: Array[Resource] = [_visitor()]
	defs.append_array(ContentFixture.door())
	_assert_has_error(ContentDB.from_defs(defs, _translation_for(_visitor())), "investigation.ask: translation key")


func test_the_real_catalog_gives_every_visitor_a_portrait() -> void:
	# The catalog lets a visitor go without one, so the core tests need no
	# images; the game's own visitors always have it, or nobody shows at the gap.
	var db := ContentDB.load_dir()
	assert_gt(db.visitors().size(), 1, "the visitors of the Feira (card #79)")
	for visitor: VisitorDef in db.visitors():
		assert_not_null(visitor.portrait, "%s has no portrait" % visitor.id)


# The catalog lets a visitor go without a voice, so the core tests need no
# sound; the game's own visitors always speak (card #46).
func test_the_real_catalog_gives_every_visitor_a_voice() -> void:
	var db := ContentDB.load_dir()
	assert_gt(db.visitors().size(), 1, "the visitors of the Feira (card #79)")
	for visitor: VisitorDef in db.visitors():
		assert_not_null(visitor.voice, "%s has no voice" % visitor.id)


# The player tells who knocks before going to the door (card #138).
func test_every_visitor_of_the_game_has_a_knock_of_their_own() -> void:
	var heard: Array[AudioStream] = []
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		assert_not_null(visitor.knock, "%s has no knock" % visitor.id)
		assert_does_not_have(heard, visitor.knock, "%s has another's knock" % visitor.id)
		heard.append(visitor.knock)


# Card #198: only the gravedigger has a shovel to hit the door with.
func test_the_gravedigger_ends_her_patience_with_the_shovel() -> void:
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		if visitor.id == &"visitor.gravedigger":
			assert_not_null(visitor.last_knock, "no shovel")
			assert_ne(visitor.last_knock, visitor.knock)
		else:
			assert_null(visitor.last_knock, "%s" % visitor.id)


# REGRESSÃO — card #111: the four sounded alike. Each has a murmur of its own.
func test_no_two_visitors_share_a_voice() -> void:
	var heard: Array[AudioStream] = []
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		assert_does_not_have(heard, visitor.voice.murmur, "%s has another's voice" % visitor.id)
		heard.append(visitor.voice.murmur)


func test_a_valid_voice_has_no_errors() -> void:
	var visitor := _visitor()
	visitor.voice = ContentFixture.voice()
	assert_eq(ContentFixture.db([visitor]).errors, PackedStringArray())


func test_a_voice_without_a_murmur_is_an_error() -> void:
	var visitor := _visitor()
	visitor.voice = ContentFixture.voice()
	visitor.voice.murmur = null
	_assert_error([visitor], "visitor.a: the voice has no murmur")


# The default .import plays a sound once: a line longer than it would go silent.
func test_a_murmur_that_does_not_repeat_is_an_error() -> void:
	var visitor := _visitor()
	visitor.voice = ContentFixture.voice()
	(visitor.voice.murmur as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	_assert_error([visitor], "visitor.a: the voice's murmur does not repeat")


# The bench poses it by these (game/carriage/seated_rider.gd): a model without
# them breaks when it sits.
func test_the_real_bodies_have_the_bones_and_the_pose_of_the_bench() -> void:
	var bodies := 0
	for visitor: VisitorDef in ContentDB.load_dir().visitors():
		if visitor.body == null:
			continue
		bodies += 1
		var model := autofree(visitor.body.model.instantiate()) as Node
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for bone: String in ["chest", "neck", "head"]:
			assert_gt(skeleton.find_bone(bone), -1, "%s has no %s" % [visitor.id, bone])
		var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		assert_true(player.has_animation(BodyDef.SIT), "%s cannot sit" % visitor.id)
	assert_gt(bodies, 0)


# The bench seats only a whole body (card #126), and the blink swaps its paints.
func test_a_body_missing_a_part_is_an_error() -> void:
	var visitor := _visitor()
	visitor.body = BodyDef.new()
	_assert_error([visitor], "visitor.a: the body has no model")
	_assert_error([visitor], "visitor.a: the body needs its paint with the eyes open and closed")
	visitor.body.albedo = ContentFixture.image_texture(8, 8)
	visitor.body.eyes_closed = ContentFixture.image_texture(8, 4)
	_assert_error([visitor], "visitor.a: the body's two paints differ in size")


func test_a_valid_portrait_has_no_errors() -> void:
	var visitor := _visitor()
	visitor.portrait = ContentFixture.portrait()
	assert_eq(ContentFixture.db([visitor, visitor.portrait]).errors, PackedStringArray())


func test_a_portrait_missing_an_image_is_an_error() -> void:
	var portrait := ContentFixture.portrait()
	portrait.normal_map = null
	_assert_error([portrait], "portrait.a: the normal_map image is missing")


func test_portrait_images_of_different_sizes_are_an_error() -> void:
	# The eye box of the variant is laid over the base: if the two do not line
	# up, the eyes jump at every blink.
	var portrait := ContentFixture.portrait()
	portrait.eyes_closed = ContentFixture.image_texture(20, 31)
	_assert_error([portrait], "portrait.a: eyes_closed is 20×31, the portrait is 20×30")


func test_an_eye_box_outside_the_portrait_is_an_error() -> void:
	var portrait := ContentFixture.portrait()
	portrait.eye_rect = Rect2i(15, 6, 10, 2)
	_assert_error([portrait], "portrait.a: the eye box is not inside the portrait")


func test_eye_points_must_be_two_inside_the_eye_box() -> void:
	var portrait := ContentFixture.portrait()
	portrait.eye_points = PackedVector2Array([Vector2(7, 7), Vector2(12, 20)])
	_assert_error([portrait], "portrait.a: the eye points must be two, inside the eye box")


func test_shoulders_outside_the_figure_are_an_error() -> void:
	var portrait := ContentFixture.portrait()
	portrait.shoulders = 1.0
	_assert_error([portrait], "portrait.a: shoulders must be between 0 and 1")


func test_a_visitor_whose_portrait_is_outside_the_catalog_is_an_error() -> void:
	var visitor := _visitor()
	visitor.portrait = ContentFixture.portrait()
	_assert_error([visitor], "visitor.a: 'portrait.a' is not in the catalog")


func test_a_visitor_with_a_valid_talk_has_no_errors() -> void:
	var db := ContentFixture.db([_talker(), _waiting()])
	assert_eq(db.errors, PackedStringArray())
	assert_not_null(db.choice(&"choice.a.name"), "an option deeper in the talk is indexed too")
	assert_not_null(db.choice(&"question.a.who"), "a question of the script before #89 keeps its id")


func test_a_page_without_its_translation_is_an_error() -> void:
	var visitor := _talker()
	var defs: Array[Resource] = [visitor]
	defs.append_array(ContentFixture.door())
	var translation := _translation_for(visitor)
	ContentFixture.add_dialogue_keys(visitor, translation)
	visitor.greeting.page_keys.append("line.a.not_translated")
	_assert_has_error(ContentDB.from_defs(defs, translation), "visitor.a: translation key 'line.a.not_translated' is missing")


func test_an_option_without_its_translation_is_an_error() -> void:
	var visitor := _talker()
	var defs: Array[Resource] = [visitor]
	defs.append_array(ContentFixture.door())
	var translation := _translation_for(visitor)
	ContentFixture.add_dialogue_keys(visitor, translation)
	visitor.greeting.choices[0].text_key = "question.a.who.not_translated"
	_assert_has_error(ContentDB.from_defs(defs, translation), "question.a.who: translation key 'question.a.who.not_translated' is missing")


func test_a_line_that_says_nothing_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.page_keys = []
	_assert_error([visitor], "visitor.a: a line of the talk says nothing")


# The slip of an impostor (card #192) needs its text and the tell it shows.
func test_half_a_slip_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.slip_page_keys = ["line.a.slip"]
	_assert_error([visitor], "visitor.a: a line's slip needs both its pages and its tell")
	visitor = _talker()
	visitor.greeting.slip_tell = ContentFixture.tell(ContentFixture.NO_BREATH, [])
	_assert_error([visitor], "visitor.a: a line's slip needs both its pages and its tell")


func test_a_slip_without_its_translation_is_an_error() -> void:
	var visitor := _talker()
	var defs: Array[Resource] = [visitor]
	var door := ContentFixture.door()
	defs.append_array(door)
	var translation := _translation_for(visitor)
	ContentFixture.add_dialogue_keys(visitor, translation)
	visitor.greeting.slip_page_keys = ["line.a.slip.not_translated"]
	visitor.greeting.slip_tell = (door[4] as BalanceDef).impostor_tells[0]
	_assert_has_error(ContentDB.from_defs(defs, translation), "visitor.a: translation key 'line.a.slip.not_translated' is missing")


func test_an_unknown_tone_or_effect_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.choices[0].tone = "pity"
	_assert_error([visitor], "question.a.who: unknown tone 'pity'")
	visitor = _talker()
	visitor.greeting.choices[0].effect = "shrug"
	_assert_error([visitor], "question.a.who: unknown effect 'shrug'")


func test_an_option_id_without_its_prefix_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.choices[0].id = &"visitor.a.who"
	_assert_error([visitor], "visitor.a.who: id must be lowercase and start with choice.")


func test_one_option_id_in_two_visitors_is_an_error() -> void:
	var other := _talker(&"visitor.b")
	other.greeting.choices[0].id = &"question.a.who"
	_assert_error([_talker(), other], "question.a.who: id is used twice")


func test_a_line_with_no_answer_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.choices[0].next = null
	_assert_error([visitor], "question.a.who: a line with no answer")


func test_an_end_with_a_line_after_it_is_an_error() -> void:
	var visitor := _talker()
	_option(visitor, &"choice.a.end").next = ContentFixture.line(["line.a.after"])
	_assert_error([visitor], "choice.a.end: the talk ends, and a line comes after it")


func test_oil_given_wrong_is_an_error() -> void:
	var visitor := _talker()
	_option(visitor, &"choice.a.oil").oil = 0
	_assert_error([visitor], "choice.a.oil: gives no oil")
	visitor = _talker()
	_option(visitor, &"choice.a.oil").next.choices = [_option(visitor, &"choice.a.end")]
	_assert_error([visitor], "choice.a.oil: the visitor goes with the oil, and their line offers options")
	visitor = _talker()
	visitor.greeting.choices[0].oil = 2
	_assert_error([visitor], "question.a.who: oil on an option that gives none")


func test_an_opening_without_its_condition_is_an_error() -> void:
	var visitor := _talker()
	_option(visitor, &"choice.a.name").condition = null
	_assert_error([visitor], "choice.a.name: an opening with no condition")


func test_a_condition_on_facts_an_encounter_never_records_is_an_error() -> void:
	var visitor := _talker()
	_option(visitor, &"choice.a.name").condition = ContentFixture.fact_count(FactTypes.DOOR_OPENED)
	_assert_error([visitor], "choice.a.name: the condition counts door_opened facts")


func test_a_broken_condition_is_an_error() -> void:
	var visitor := _talker()
	_option(visitor, &"choice.a.name").condition = ContentFixture.fact_count(
		FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 1, {"mood": "calm"}
	)
	_assert_error([visitor], "choice.a.name: question_asked facts carry no arg 'mood'")


func test_an_option_that_costs_patience_with_no_investigation_to_be_is_an_error() -> void:
	var door := ContentFixture.door()
	(door[0] as InvestigationDef).choice_effect = &""
	var defs: Array[Resource] = [_talker()]
	defs.append_array(door)
	_assert_error(defs, "question.a.who: costs patience, and no investigation is 'say'")


# REGRESSÃO — revisão do #89: com quem conversa, perguntar e esperar são só
# opções; uma conversa que nunca pergunta, ou uma fala sem o "…", deixava os
# sinais dessas ações fora do alcance, e só o simulador, por sorte, pegaria.
func test_a_talk_that_never_asks_or_a_line_without_the_silence_is_an_error() -> void:
	var visitor := _talker()
	visitor.greeting.choices[0].patience_cost = 0
	_assert_error([visitor], "visitor.a: the talk never asks: no line costs patience to say")
	visitor = _talker()
	visitor.greeting.choices.remove_at(3)
	_assert_error([visitor], "visitor.a: a line offers options and no '…' that waits")


# REGRESSÃO — revisão do #89: as opções que eram perguntas guardam o prefixo
# question., que a checagem dos filtros deixou de reconhecer, e um id com erro de
# digitação numa condição passava calado.
func test_a_filter_naming_a_question_outside_the_catalog_is_an_error() -> void:
	var rule := ContentFixture.rule(
		&"rule.a", Checkpoints.REFUGE_RETURN,
		ContentFixture.fact_count(FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 1, {"question": "question.a.whoo"})
	)
	_assert_error([_talker(), rule], "rule.a: filter names 'question.a.whoo', which is not in the catalog")


func test_an_investigation_of_an_unknown_effect_or_of_a_taken_one_is_an_error() -> void:
	var door := ContentFixture.door()
	(door[1] as InvestigationDef).choice_effect = &"sing"
	_assert_error(door, "investigation.lantern: no option of the talk is 'sing'")
	door = ContentFixture.door()
	(door[1] as InvestigationDef).choice_effect = ChoiceDef.SAY
	_assert_error(door, "investigation.lantern: another investigation is 'say' too")


func test_the_real_catalog_gives_every_visitor_a_talk_with_an_opening_and_a_silence() -> void:
	var db := ContentDB.load_dir()
	for visitor: VisitorDef in db.visitors():
		assert_not_null(visitor.greeting, "%s does not talk" % visitor.id)
		if visitor.greeting == null:
			continue
		var openings := 0
		for said: LineDef in ContentDB.lines_of(visitor):
			for option: ChoiceDef in said.choices:
				openings += 1 if option.opening else 0
		assert_gt(openings, 0, "%s has no opening" % visitor.id)
		var silence := StringName("choice.%s.silence" % String(visitor.id).trim_prefix("visitor."))
		assert_has(_ids_of(visitor.greeting.choices), silence, "%s: the greeting offers no silence" % visitor.id)
	assert_eq(db.visitors().size(), 7, "the visitors of docs/visitantes.md")


# The questions of the script before #89 are options now, with their ids,
# which saved facts name (docs/arquitetura.md, section 5).
func test_the_real_questions_kept_their_ids() -> void:
	var db := ContentDB.load_dir()
	for id: StringName in [
		&"question.mother.who", &"question.mother.is_he_ok", &"question.mother.why_alone", &"question.mother.his_name",
		&"question.lamplighter.who", &"question.lamplighter.are_you_hurt", &"question.lamplighter.what_you_want",
		&"question.lamplighter.how_many_lamps", &"question.bride.who", &"question.bride.need_help",
		&"question.bride.not_coming", &"question.bride.waiting_for", &"question.masked_boy.who",
		&"question.masked_boy.where_father", &"question.masked_boy.take_off_mask", &"question.masked_boy.until_when",
	]:
		assert_not_null(db.choice(id), "%s is gone" % id)


func _visitor() -> VisitorDef:
	return ContentFixture.visitor(&"visitor.a")


# A visitor who talks: a question of the old script, free talk with the
# opening for whoever welcomes, the end and a gift of oil.
func _talker(id: StringName = &"visitor.a") -> VisitorDef:
	var visitor := ContentFixture.visitor(id)
	var short := String(id).trim_prefix("visitor.")
	var end := ContentFixture.choice(StringName("choice.%s.end" % short), null, ChoiceDef.NEUTRAL, ChoiceDef.END, 0)
	var silence := ContentFixture.choice(StringName("choice.%s.silence" % short), null, ChoiceDef.NEUTRAL, ChoiceDef.WAIT)
	var name := ContentFixture.choice(StringName("choice.%s.name" % short), ContentFixture.line(["line.%s.name" % short], [silence, end]))
	name.opening = true
	name.condition = ContentFixture.fact_count(FactTypes.QUESTION_ASKED, FactCountDef.Comparison.AT_LEAST, 1, {"tone": "welcome"})
	var welcome := ContentFixture.choice(
		StringName("choice.%s.welcome" % short), ContentFixture.line(["line.%s.welcome" % short], [name, silence, end]),
		ChoiceDef.WELCOME, ChoiceDef.SAY, 0
	)
	var who := ContentFixture.choice(
		StringName("question.%s.who" % short), ContentFixture.line(["line.%s.who" % short], [welcome, silence, end])
	)
	var oil := ContentFixture.choice(
		StringName("choice.%s.oil" % short), ContentFixture.line(["line.%s.thanks" % short]), ChoiceDef.NEUTRAL, ChoiceDef.GIVE_OIL, 0
	)
	oil.oil = 2
	visitor.greeting = ContentFixture.line(["line.%s.greeting" % short], [who, welcome, oil, silence, end])
	return visitor


# The investigation the "…" is: ContentFixture.door() has only asking and the
# lantern.
func _waiting() -> InvestigationDef:
	var wait := ContentFixture.investigation(&"investigation.wait")
	wait.choice_effect = ChoiceDef.WAIT
	return wait


func _option(visitor: VisitorDef, id: StringName) -> ChoiceDef:
	for said: LineDef in ContentDB.lines_of(visitor):
		for option: ChoiceDef in said.choices:
			if option.id == id:
				return option
	return null


static func _ids_of(options: Array[ChoiceDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for option: ChoiceDef in options:
		ids.append(option.id)
	return ids


func _rule() -> ConsequenceRuleDef:
	return ContentFixture.rule(
		&"rule.a", Checkpoints.REFUGE_RETURN, ContentFixture.fact_count(FactTypes.DOOR_OPENED)
	)


func _translation_for(visitor: VisitorDef) -> Translation:
	var translation := Translation.new()
	translation.add_message(visitor.name_key, "nome")
	translation.add_message(visitor.held_line_key, "fala")
	return translation


func _assert_error(defs: Array[Resource], expected: String) -> void:
	_assert_has_error(ContentFixture.db(defs), expected)


func _assert_has_error(db: ContentDB, expected: String) -> void:
	for error: String in db.errors:
		if error.contains(expected):
			pass_test(error)
			return
	fail_test("no error mentions %s; errors: %s" % [expected, db.errors])


# Each one's story can fail to hold (card #193), and the girl's letter can slip
# (card #192): a tell nobody can say would count for N and never be heard.
func test_every_visitor_has_a_line_where_the_story_changes() -> void:
	var db := ContentDB.load_dir()
	for visitor: VisitorDef in db.visitors():
		var told := ContentDB.lines_of(visitor).filter(func(said: LineDef) -> bool: return said.slip_tell != null and said.slip_tell.id == &"tell.story_changes" and not said.slip_page_keys.is_empty())
		assert_gt(told.size(), 0, "%s: no line changes" % visitor.id)
	var letter: LineDef = db.choice(&"question.courier.for_whom").next
	assert_eq(letter.slip_tell.id, &"tell.distorted_speech")
	assert_eq(letter.slip_page_keys, ["question.courier.for_whom.slip"] as Array[String])


# Whoever rides on the bench can be accused by the gravedigger (card #194).
func test_every_mania_can_be_told_by_the_gravedigger() -> void:
	var db := ContentDB.load_dir()
	for visitor: VisitorDef in db.visitors():
		for quirk: TellDef in visitor.quirks:
			assert_ne(quirk.told_key, "", "%s, of %s" % [quirk.id, visitor.id])
			assert_ne(quirk.beside_key, "", "%s, of %s" % [quirk.id, visitor.id])
	var how: ChoiceDef = db.choice(&"question.gravedigger.how_know")
	assert_true(how.about_bench and how.next.tells_mania)
	assert_gt(how.patience_cost, 0, "asked for free it is asked every time")
	assert_eq(db.visitor(&"visitor.gravedigger").greeting.bench_page_keys, ["line.gravedigger.accuses"] as Array[String])
