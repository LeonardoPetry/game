# The carriage interior of card #42: the cabin shows what the core decided at
# the door. The gap opens and the lantern is raised toward the door while the
# visitor there has been investigated with them in this encounter, and both go
# back when the visitor leaves the door. The cabin lives in the world's
# SubViewport of the main scene, seen through the eyes of the player on foot
# (card #88).
#
# The catalog is the test visitor plus the door's actions and the balance, as
# in test_door_scene.gd, so new visitors in content/ do not move these tests.
# The Game autoload is shared by every test file, so its catalog and run are
# put back after this file.
extends GutTest

const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261214
const TEST_VISITOR := &"visitor.test_knocker"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
const WAIT := &"investigation.wait"
const EYE_SHINE := &"tell.eye_shine"
const Carriage := preload("res://game/carriage/carriage.gd")
const Portrait := preload("res://game/door/portrait.gd")
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
# Long enough for the door and the lantern to settle where the core put them.
const SETTLE_FRAMES := 60
const FRAME := 1.0 / 30.0
# Where the eyes were on the bench before card #88: the side windows were laid
# out for that look.
const AISLE_EYE := Vector3(0.0, 1.1, 0.7)

var _carriage: Node3D
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules


func before_each() -> void:
	var defs: Array[Resource] = [
		load("res://tests/fixtures/visitor_test_knocker.tres"),
		load("res://tests/fixtures/portrait_hat_man.tres"),
	]
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	assert_eq(Game.content.errors, PackedStringArray())
	_start_on_the_road()
	_carriage = _new_carriage()


func test_the_door_starts_shut_and_the_lantern_hanging() -> void:
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)
	assert_lantern_at("LanternRest")


func test_the_gap_opens_when_the_core_records_it() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	assert_gt(_door_angle(), 0.1, "the door did not swing out")
	assert_lantern_at("LanternRest")


func test_the_gap_shuts_when_the_visitor_leaves_the_door() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	Game.submit(HoldDoor.new(TEST_VISITOR))
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME), FRAME)
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)


# REGRESSÃO — card #73: raised at a shut door, the lantern counted the shine as
# seen while the player saw nothing. It now glints between the planks.
func test_the_lantern_at_the_shut_door_shows_the_eyes_shine_between_the_planks() -> void:
	_let_the_visitor_show([EYE_SHINE])
	_settle()
	assert_false(_glints_seen(), "shining before the lantern")
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	assert_has(Game.rules.seen_tells(TEST_VISITOR), EYE_SHINE)
	assert_true(_glints_seen(), "the core counted a shine nobody saw")


func test_eyes_that_do_not_shine_show_nothing_between_the_planks() -> void:
	_let_the_visitor_show([&"tell.no_breath"])
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	assert_false(_glints_seen(), "a lantern alone tells nothing")


# Ajar, the player sees the eyes themselves: the glints would be a second pair.
func test_the_gap_takes_the_glints_off_the_planks() -> void:
	_let_the_visitor_show([EYE_SHINE])
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	assert_eq(Game.rules.visitor_at_door(), TEST_VISITOR, "gone before the gap could show")
	assert_false(_glints_seen(), "two pairs of eyes")


func test_the_glints_blink_with_the_eyes_and_go_with_the_lantern() -> void:
	_let_the_visitor_show([EYE_SHINE])
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	var portrait := _carriage.get_node("Portrait") as Portrait
	portrait.set(&"_blink_left", Portrait.BLINK_TIME)
	assert_false(_glints_seen(), "open while the eyes are shut")
	portrait.set(&"_blink_left", 0.0)
	assert_true(_glints_seen())
	_carriage.set(&"lantern_in_hand", true)
	_carriage.call(&"approach_door", true)
	_carriage.call(&"approach_door", false)
	assert_false(_glints_seen(), "shining at a lantern carried away")


# REGRESSÃO — review of #73: back at the door the lantern went up again, but the
# eyes stayed dark for the rest of the encounter.
func test_the_glints_come_back_with_the_lantern_raised_again() -> void:
	_let_the_visitor_show([EYE_SHINE])
	_carriage.set(&"lantern_in_hand", true)
	_carriage.call(&"approach_door", true)
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_carriage.call(&"approach_door", false)
	_carriage.call(&"approach_door", true)
	assert_true(_glints_seen(), "dark under a lantern raised again")


# REGRESSÃO — checklist of #73: the hands take the lantern down to hold the map,
# and the eyes went on shining at a light that was no longer there.
func test_the_glints_go_while_the_hands_hold_the_map() -> void:
	_let_the_visitor_show([EYE_SHINE])
	_carriage.set(&"lantern_in_hand", true)
	_carriage.call(&"approach_door", true)
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_carriage.set(&"hands_on_map", true)
	assert_false(_glints_seen(), "shining at a lowered lantern")
	_carriage.set(&"hands_on_map", false)
	assert_true(_glints_seen(), "dark after the map")


func test_the_blackout_puts_the_glints_out() -> void:
	_let_the_visitor_show([EYE_SHINE])
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_carriage.set(&"blackout", true)
	assert_false(_glints_seen(), "a light in the blackout")


# REGRESSÃO — review of #73: the glints are fixed to the planks, so whoever was
# turned away walked off and left their eyes shining on the door for seconds.
func test_the_glints_go_as_the_visitor_walks_away() -> void:
	_let_the_visitor_show([EYE_SHINE])
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(HoldDoor.new(TEST_VISITOR))
	var portrait := _carriage.get_node("Portrait") as Portrait
	portrait.set(&"_blink_left", 0.0)
	assert_eq(portrait.leave_offset(), Vector3.ZERO, "already walking")
	assert_true(_glints_seen(), "gone before they moved")
	var total: float = portrait.get(&"_leaving_total")
	portrait.set(&"_leaving_left", total * 0.1)
	assert_ne(portrait.leave_offset(), Vector3.ZERO, "not walking yet")
	assert_false(_glints_seen(), "eyes left behind on the door")


# The closed door muffles whoever speaks beyond it, and the gap lets the voice
# through (card #46): the Door bus's low-pass opens with the swing. Measured in
# octaves, as the ear hears it, so a few degrees open a lot.
func test_the_muffle_opens_with_the_door() -> void:
	assert_almost_eq(Carriage.muffle_cutoff(0.0), Carriage.MUFFLE_SHUT_HZ, 0.01)
	assert_almost_eq(Carriage.muffle_cutoff(Carriage.GAP_ANGLE), Carriage.MUFFLE_GAP_HZ, 0.01)
	assert_almost_eq(Carriage.muffle_cutoff(Carriage.OPEN_ANGLE), Carriage.MUFFLE_OPEN_HZ, 0.01)
	var halfway := Carriage.muffle_cutoff(Carriage.GAP_ANGLE * 0.5)
	assert_almost_eq(halfway, sqrt(Carriage.MUFFLE_SHUT_HZ * Carriage.MUFFLE_GAP_HZ), 0.01, "halfway in degrees is halfway in octaves")
	assert_almost_eq(Carriage.muffle_cutoff(-0.2), Carriage.MUFFLE_SHUT_HZ, 0.01, "a knock's shake past shut")
	assert_almost_eq(Carriage.muffle_cutoff(Carriage.OPEN_ANGLE + 0.2), Carriage.MUFFLE_OPEN_HZ, 0.01, "a shake past open")
	# The outside starts from its own cutoff and meets the voice's at the gap.
	var shut := Carriage.OUTSIDE_SHUT_HZ
	assert_almost_eq(Carriage.muffle_cutoff(0.0, shut), shut, 0.01)
	assert_almost_eq(Carriage.muffle_cutoff(Carriage.GAP_ANGLE * 0.5, shut), sqrt(shut * Carriage.MUFFLE_GAP_HZ), 0.01)
	assert_almost_eq(Carriage.muffle_cutoff(Carriage.GAP_ANGLE, shut), Carriage.MUFFLE_GAP_HZ, 0.01)


func test_the_gap_lets_the_voice_through_and_shut_muffles_it_again() -> void:
	_settle()
	assert_almost_eq(_door_cutoff(), Carriage.MUFFLE_SHUT_HZ, 1.0)
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	assert_almost_eq(_door_cutoff(), Carriage.muffle_cutoff(_door_angle()), 1.0)
	assert_gt(_door_cutoff(), Carriage.MUFFLE_GAP_HZ * 0.9, "the gap did not open the voice")
	Game.submit(HoldDoor.new(TEST_VISITOR))
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME), FRAME)
	_settle()
	assert_almost_eq(_door_cutoff(), Carriage.MUFFLE_SHUT_HZ, 1.0)


# The bus outlives the cabin: a carriage freed with the gap open must not leave
# the next voices heard as if through it.
func test_a_carriage_that_leaves_muffles_the_door_again() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	_carriage.free()
	assert_almost_eq(_door_cutoff(), Carriage.MUFFLE_SHUT_HZ, 1.0)


# REGRESSÃO — card #189: the rain and the wind sounded with the door shut as with
# it open. They come in by the same door, dulled less than the voice: the steps on
# the roof and the scream are heard with it shut.
func test_the_outside_is_muffled_until_the_door_opens() -> void:
	_settle()
	assert_almost_eq(_cutoff(&"Exterior"), Carriage.OUTSIDE_SHUT_HZ, 1.0)
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	assert_gt(_cutoff(&"Exterior"), Carriage.MUFFLE_GAP_HZ * 0.9, "the gap did not let the outside in")
	Game.submit(HoldDoor.new(TEST_VISITOR))
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME), FRAME)
	_settle()
	assert_almost_eq(_cutoff(&"Exterior"), Carriage.OUTSIDE_SHUT_HZ, 1.0)


func test_a_carriage_that_leaves_muffles_the_outside_again() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	_carriage.free()
	assert_almost_eq(_cutoff(&"Exterior"), Carriage.OUTSIDE_SHUT_HZ, 1.0)


func test_the_lantern_is_raised_toward_the_door_and_lowered_after() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_settle()
	assert_lantern_at("LanternAtDoor")
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the lantern opened the gap")
	Game.submit(IgnoreVisitor.new(TEST_VISITOR))
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME), FRAME)
	_settle()
	assert_lantern_at("LanternRest")


# Card #94: in the contest the visitor shoves the door the player holds, and
# the main scene tells the cabin when it begins and ends.
func test_the_door_rattles_while_the_visitor_pushes() -> void:
	_carriage.approach_door(true)
	_carriage.push_against_door(true)
	var moved := false
	for i: int in 30:
		simulate(_carriage, 1, FRAME)
		moved = moved or absf(_door_angle()) > 0.001
	assert_true(moved, "the door stood still under the shoves")
	_carriage.push_against_door(false)
	simulate(_carriage, SETTLE_FRAMES, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001)


func test_the_main_scene_tells_the_cabin_of_the_contest() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	var door := main.get_node("Interface/Door")
	var carriage := main.find_child("Carriage")
	assert_true(door.is_connected(&"contest_changed", Callable(carriage, &"push_against_door")))


# Card #94: the door swings open for whoever goes in; since #215 it shuts in the dark.
func test_the_door_swings_open_for_whoever_forces_it() -> void:
	Game.rules.state.visitors[TEST_VISITOR].nature = VisitorInstance.IMPOSTOR
	for i: int in 10:
		if Game.rules.visitor_at_door() != &"":
			Game.submit(Investigate.new(TEST_VISITOR, WAIT))
	assert_eq(Game.rules.encounter_end(TEST_VISITOR), FactTypes.DOOR_FORCED)
	# REGRESSÃO — review of #215: the dark took them at once, and what the last
	# action showed, paid for with the last patience (#86), was never seen.
	simulate(_carriage, floori(Portrait.READ_SECONDS / FRAME) - 1, FRAME)
	assert_almost_eq(_door_angle(), Carriage.OPEN_ANGLE, 0.02)
	assert_eq(_way_in().share(), 0.0, "dark before what they showed is seen")
	_assert_they_come_in_in_the_dark()


# REGRESSÃO — card #113 (review): the door opens as the plaque says they forced it, not while their
# last answer is still being read, or it gives the ending away.
func test_the_door_waits_for_the_answer_of_whoever_forces_it() -> void:
	var visitor := (load("res://tests/fixtures/visitor_test_knocker.tres") as VisitorDef).duplicate() as VisitorDef
	visitor.patience = 1
	var who := ContentFixture.choice(&"question.a.who", ContentFixture.line(["line.a.who"]))
	visitor.greeting = ContentFixture.line(["line.a.greeting"], [who])
	var defs: Array[Resource] = [visitor, load("res://tests/fixtures/portrait_hat_man.tres")]
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	_start_on_the_road()
	_carriage.free()
	_carriage = _new_carriage()
	Game.rules.state.visitors[TEST_VISITOR].nature = VisitorInstance.IMPOSTOR
	Game.submit(Choose.new(TEST_VISITOR, &"question.a.who"))
	assert_eq(Game.rules.encounter_end(TEST_VISITOR), FactTypes.DOOR_FORCED)
	var answer := Portrait.answer_seconds(Game.rules, TEST_VISITOR)
	assert_gt(answer, 0.0, "no answer to wait for")
	simulate(_carriage, floori(answer / FRAME) - 1, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the door opened in the middle of the answer")
	assert_eq(_way_in().share(), 0.0, "dark in the middle of the answer")
	simulate(_carriage, 2, FRAME)
	_assert_they_come_in_in_the_dark()


func test_whoever_is_let_in_crosses_the_cabin_in_the_dark() -> void:
	Game.submit(OpenDoor.new(TEST_VISITOR))
	_assert_they_come_in_in_the_dark()


# The gap and the lantern stay for a departure (#74), but not for one already in.
func test_the_gap_and_the_lantern_go_back_in_the_dark() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_settle()
	Game.submit(OpenDoor.new(TEST_VISITOR))
	_assert_they_come_in_in_the_dark()
	assert_lantern_at("LanternRest")
	assert_eq((_carriage.get_node("%LanternPick") as Area3D).collision_layer, Carriage.USABLE_LAYER, "hangs there and cannot be taken")


func test_no_dark_for_whoever_does_not_go_in() -> void:
	for command: Command in [HoldDoor.new(TEST_VISITOR), IgnoreVisitor.new(TEST_VISITOR), LetClimb.new(TEST_VISITOR)]:
		_start_on_the_road()
		Game.state_changed.emit()
		_settle()
		assert_true(Game.submit(command))
		for i: int in 40:
			simulate(_carriage, 1, FRAME)
			assert_eq(_way_in().share(), 0.0, "%s: went dark" % command.get_script().get_global_name())
		simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME) + SETTLE_FRAMES, FRAME)


# A frame longer than the whole dark would swap them in plain sight.
func test_a_slow_frame_does_not_jump_over_the_dark() -> void:
	Game.submit(OpenDoor.new(TEST_VISITOR))
	simulate(_carriage, 1, 1.5)
	assert_eq(_way_in().share(), 1.0)


# At the refuge the door stands open on the camp once nobody is at it (card #97):
# shutting it for the rest of the visit would slam it only to open it again.
func test_at_the_refuge_the_door_stays_open_after_them() -> void:
	Game.rules.state.region = &""
	Game.submit(OpenDoor.new(TEST_VISITOR))
	simulate(_carriage, ceili(WayInDark.CLOSES / FRAME) + 1, FRAME)
	assert_almost_eq(_door_angle(), Carriage.OPEN_ANGLE, 0.001)


# From the door opening to the light back: open as the dark closes, and by the
# time it lifts the doorway is empty and the door shut, with nothing left moving.
func _assert_they_come_in_in_the_dark() -> void:
	var figure := _carriage.get_node("Portrait/Figure") as MeshInstance3D
	simulate(_carriage, 3, FRAME)
	assert_gt(_door_angle(), 0.1, "the door never opened for them")
	assert_true(figure.visible, "gone in plain sight")
	assert_between(_way_in().share(), 0.1, 0.9)
	simulate(_carriage, ceili(WayInDark.CLOSES / FRAME) - 2, FRAME)
	assert_eq(_way_in().share(), 1.0, "not dark as they cross")
	assert_false(figure.visible, "still at the door")
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the door stands open")
	simulate(_carriage, ceili((WayInDark.STAYS + WayInDark.LIFTS) / FRAME) + 1, FRAME)
	assert_eq(_way_in().share(), 0.0, "the light never came back")
	assert_false(figure.visible, "back at the door")


func _way_in() -> WayInDark:
	return _carriage.get_node("WayInDark") as WayInDark


# REGRESSÃO — card #74: the portrait keeps the visitor an action sent away (the
# lightning then, waiting since #90) while they go, but the gap shut and the
# lantern went down at once, so the second strike showed through a gap a third
# open.
func test_the_gap_and_lantern_wait_for_a_visitor_the_wait_sent_away() -> void:
	# A human, who leaves with the gap open: an impostor forcing the door swings
	# it wide (card #94).
	Game.rules.state.visitors[TEST_VISITOR].nature = VisitorInstance.HUMAN
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
	_settle()
	# Patience 5: the gap and the lantern cost 1 each, asking 1 + 1 of
	# insistence, then waiting 1 + 2.
	Game.submit(Investigate.new(TEST_VISITOR, WAIT))
	assert_eq(Game.rules.visitor_at_door(), &"", "the wait sent the visitor away")
	simulate(_carriage, 9, FRAME)
	assert_almost_eq(_door_angle(), Carriage.GAP_ANGLE, 0.01, "the gap shut as they went")
	assert_lantern_at("LanternAtDoor")
	simulate(_carriage, ceili(Portrait.departure_seconds(Game.rules, TEST_VISITOR) / FRAME) + SETTLE_FRAMES, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the gap stayed open")
	assert_lantern_at("LanternRest")


# REGRESSÃO — card #86: the cabin held the door only for the lightning, so the
# gap the last patience paid for never opened: the visitor was gone before it.
# The visitor is a copy: the .tres is cached and shared with the other tests.
func test_the_gap_that_sends_the_visitor_away_opens_while_they_go() -> void:
	var visitor := (load("res://tests/fixtures/visitor_test_knocker.tres") as VisitorDef).duplicate() as VisitorDef
	visitor.patience = 1
	var defs: Array[Resource] = [visitor, load("res://tests/fixtures/portrait_hat_man.tres")]
	_add_door_content(defs)
	Game.content = ContentDB.from_defs(defs, load("res://i18n/pt_BR.po") as Translation)
	_start_on_the_road()
	_carriage.free()
	_carriage = _new_carriage()
	# A human, who leaves with the gap open: an impostor forcing the door swings
	# it wide (card #94).
	Game.rules.state.visitors[TEST_VISITOR].nature = VisitorInstance.HUMAN
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	assert_eq(Game.rules.visitor_at_door(), &"", "the gap sent the visitor away")
	var departure := Portrait.departure_seconds(Game.rules, TEST_VISITOR)
	simulate(_carriage, floori(departure * 0.8 / FRAME), FRAME)
	assert_almost_eq(_door_angle(), Carriage.GAP_ANGLE, 0.01, "the gap never opened as they went")
	simulate(_carriage, ceili(departure / FRAME) + SETTLE_FRAMES, FRAME)
	assert_almost_eq(_door_angle(), 0.0, 0.001, "the gap stayed open after they went")


func test_a_new_run_shuts_the_gap() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	_settle()
	ContentFixture.start_game_at_the_door(SEED + 1)
	_settle()
	assert_almost_eq(_door_angle(), 0.0, 0.001)


# Card #57: the flame is where the player reads the oil. The catalog here has
# no map to burn it on, so the oil of the run is set by hand.
func test_the_flame_shrinks_with_the_oil_and_goes_out() -> void:
	# The size and the wick are read here, not how the flame flickers (card #206).
	_carriage.set(&"_flicker", StillFlame.new())
	_settle()
	var flame := _carriage.find_child("LanternFlame") as MeshInstance3D
	var light := _carriage.find_child("LanternLight") as OmniLight3D
	var full_size := flame.scale.x
	var full_light := light.light_energy
	var full_base := _flame_base(flame)
	assert_true(flame.visible)
	var balance := Game.content.balance()
	_leave_oil(floori(balance.lantern_oil * (1.0 - balance.flame_low_from)))
	assert_eq(Game.rules.flame(), RunRules.FLAME_LOW)
	assert_lt(flame.scale.x, full_size * 0.9, "the flame did not shrink")
	assert_lt(light.light_energy, full_light * 0.9, "the cabin did not dim")
	# REGRESSÃO — review of #117: the flame burns on the candle's wick, and it
	# shrank round its middle, floating 1 cm off the wick with little oil.
	assert_almost_eq(_flame_base(flame), full_base, 0.001, "the flame left the wick")
	_leave_oil(0)
	assert_eq(Game.rules.flame(), RunRules.FLAME_OUT)
	assert_false(flame.visible, "the flame burns with no oil")
	assert_eq(light.light_energy, 0.0)


# Card #206: what the flicker says is what the lantern does.
func test_the_flicker_moves_and_dims_the_light_and_bends_the_flame() -> void:
	var flame := _carriage.find_child("LanternFlame") as MeshInstance3D
	var light := _carriage.find_child("LanternLight") as OmniLight3D
	var still := StillFlame.new()
	_carriage.set(&"_flicker", still)
	_carriage._process(FRAME)
	var energy := light.light_energy
	var place := light.position
	var red := light.light_color.b
	still.light = 0.7
	still.sway = Vector3(0.05, 0.0, 0.0)
	_carriage._process(FRAME)
	assert_almost_eq(light.light_energy, energy * 0.7, 0.001)
	assert_almost_eq(light.position.x, place.x + 0.05, 0.001)
	assert_lt(light.light_color.b, red, "weaker, it burns redder")
	assert_gt(flame.basis.y.normalized().x, 0.2, "it leans to where its light went")


func test_the_flame_knows_how_the_lantern_moves() -> void:
	var still := StillFlame.new()
	_carriage.set(&"_flicker", still)
	var lantern := _carriage.get_node("%Lantern") as Node3D
	lantern.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 1.0))
	_carriage.call(&"_carry_the_flame", FRAME)
	lantern.position.x = 0.05
	_carriage.call(&"_carry_the_flame", FRAME)
	assert_almost_eq(still.carried.x, 0.05 / FRAME, 0.01)
	lantern.position.x = 1.0
	_carriage.call(&"_carry_the_flame", FRAME)
	assert_eq(still.carried, Vector3.ZERO, "put elsewhere, not swung")


func test_a_knock_blows_on_the_flame() -> void:
	var still := StillFlame.new()
	_carriage.set(&"_flicker", still)
	_carriage._process(FRAME)
	assert_true(_carriage.call(&"knock_shaking"))
	assert_gt(still.blown, 0.0)


# Card #116: with the flame out the eyes get used to the dark, and with it lit
# the scene's own light is back.
func test_the_ambient_light_rises_only_while_the_flame_is_out() -> void:
	_settle()
	var lit := _ambient_of(_carriage)
	_leave_oil(1)
	assert_eq(Game.rules.flame(), RunRules.FLAME_DYING)
	assert_almost_eq(_ambient_of(_carriage), lit, 0.001, "a dying flame already raised it")
	_leave_oil(0)
	assert_almost_eq(_ambient_of(_carriage), Carriage.DARK_AMBIENT, 0.1)
	_leave_oil(Game.content.balance().lantern_oil)
	assert_almost_eq(_ambient_of(_carriage), lit, 0.001)


# REGRESSÃO — review of #116: relit, the ambient light went down as slowly as it
# had risen, and on top of the flame it showed more oil than there was.
func test_a_relit_flame_burns_alone_at_once() -> void:
	_settle()
	var lit := _ambient_of(_carriage)
	_leave_oil(0)
	Game.rules.state.oil = 1
	Game.state_changed.emit()
	simulate(_carriage, 1, FRAME)
	assert_almost_eq(_ambient_of(_carriage), lit, 0.001)


# Two cabins from the same scene shared the environment's resource, and the dark
# of one lit the other.
func test_the_dark_of_a_cabin_is_its_own() -> void:
	_settle()
	var other := _new_carriage()
	var lit := _ambient_of(other)
	_leave_oil(0)
	assert_almost_eq(_ambient_of(other), lit, 0.001)


# REGRESSÃO — review of #57: a visitor an action sent away (the lightning then)
# holds the door and the lantern while they go, but not the flame.
func test_the_flame_follows_the_oil_while_a_visitor_goes() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, DOOR_GAP))
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
	_settle()
	Game.submit(Investigate.new(TEST_VISITOR, WAIT))
	simulate(_carriage, 2, FRAME)
	Game.rules.state.oil = 0
	Game.state_changed.emit()
	simulate(_carriage, 2, FRAME)
	assert_false((_carriage.find_child("LanternFlame") as MeshInstance3D).visible, "the flame waited for the departure")


# The cabin is loaded the whole game (section 7), also before any run starts.
func test_without_a_run_the_cabin_shows_nothing_open() -> void:
	Game.rules = null
	var carriage := _new_carriage()
	simulate(carriage, SETTLE_FRAMES, FRAME)
	assert_almost_eq((carriage.find_child("DoorHinge") as Node3D).rotation.y, 0.0, 0.001)


func test_the_main_scene_shows_the_cabin_through_the_player_s_eyes() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	(main.get_node("Posts") as CabinPosts).drives_mouse = false
	var world := main.find_child("World") as SubViewport
	var carriage := main.find_child("Carriage")
	assert_not_null(carriage, "the main scene has no cabin")
	if carriage != null:
		assert_true(world.is_ancestor_of(carriage), "the cabin is outside the world's SubViewport")
	assert_eq(world.get_camera_3d(), (carriage.find_child("Walker") as CabinWalker).eyes, "the world is not seen through the player's eyes")


# Raised from the bench, the lantern filled the view at the door (seen in the
# captures of #83). Since card #88 it is raised only at the door. Raised with
# nobody carrying it (only the core raised it here), it hangs beside the door
# whether or not the player stays there; a carried one is held up there by the
# fist and goes with the player who gets up (tests/game/test_lantern_fist.gd,
# card #120).
func test_the_lantern_raised_at_the_door_hangs_beside_it() -> void:
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_carriage.call(&"approach_door", true)
	_settle()
	assert_lantern_at("LanternAtDoor")
	_carriage.call(&"approach_door", false)
	_settle()
	assert_lantern_at("LanternAtDoor")


# Card #88: the lantern is carried in the hand, and the sight cannot find it
# there, nor raised at a visitor; back on its hook it can be taken again.
func test_the_lantern_in_hand_follows_the_eyes_and_leaves_the_sight() -> void:
	var pick := _carriage.get_node("%LanternPick") as Area3D
	assert_ne(pick.collision_layer, 0, "the lantern on its hook cannot be found")
	_carriage.set(&"lantern_in_hand", true)
	_settle()
	assert_lantern_at("LanternInHand")
	assert_eq(pick.collision_layer, 0, "the sight finds the lantern in hand before what it points at")
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.angles = Vector2(0.0, PI * 0.5)
	walker.place_eyes(1.0)
	_carriage.call(&"_process", 0.0)
	assert_lantern_at("LanternInHand")
	_carriage.set(&"lantern_in_hand", false)
	_settle()
	assert_lantern_at("LanternRest")
	Game.submit(Investigate.new(TEST_VISITOR, LANTERN))
	_settle()
	assert_false(_carriage.call(&"lantern_can_be_taken"), "a raised lantern can be taken")
	assert_eq(pick.collision_layer, 0)


# REGRESSÃO — review of #88: the empty hook sat on the usable layer in the same
# place and shape as the lantern hanging on it, and the sight's ray found either
# one, so aiming at the lantern could do nothing. Through the sight, as played.
func test_the_sight_finds_the_hanging_lantern_and_then_its_empty_hook() -> void:
	var walker := _carriage.get_node("Walker") as CabinWalker
	var rest := (_carriage.get_node("%LanternRest") as Node3D).global_position
	# Clear of the bench, which would push the body out of it.
	walker.global_position = Vector3(rest.x - 0.5, 0.0, rest.z - 0.2)
	var at := rest - (walker.global_position + Vector3(0.0, CabinWalker.EYE_HEIGHT, 0.0))
	walker.angles = Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))
	walker.place_eyes(1.0)
	for frame: int in 3:
		await wait_physics_frames(1)
		assert_eq(walker.aimed(), _carriage.get_node("%LanternPick"), "the sight missed the lantern on its hook")
	_carriage.set(&"lantern_in_hand", true)
	await wait_physics_frames(2)
	assert_eq(walker.aimed(), _carriage.get_node("%LanternHook"), "the sight missed the empty hook")


# REGRESSÃO — review of #88: the cabin, parent of the walker, placed the lantern
# in hand before the walker placed the eyes, so it trailed the head a frame.
func test_the_eyes_move_before_the_lantern_in_hand_follows_them() -> void:
	var walker := _carriage.get_node("Walker") as CabinWalker
	assert_lt(walker.process_priority, _carriage.process_priority, "the lantern in hand is placed before the eyes")


# Card #88 (docs/brainstorm.md, "A batida longe da porta"): the knock shakes the
# door and shakes dust down, again while nobody comes, and stops for a player at
# the door or a door left alone.
func test_a_knock_shakes_the_door_until_someone_comes() -> void:
	var dust := _carriage.get_node("%KnockDust") as CPUParticles3D
	_carriage.call(&"_process", FRAME)
	assert_true(_carriage.call(&"knock_shaking"), "the knock did not shake the door")
	assert_true(dust.emitting, "the knock shook no dust down")
	simulate(_carriage, ceili(Carriage.KNOCK_SECONDS / FRAME) + 1, FRAME)
	assert_false(_carriage.call(&"knock_shaking"))
	var knocked := false
	for frame: int in ceili(Carriage.KNOCK_EVERY / FRAME):
		_carriage.call(&"_process", FRAME)
		knocked = knocked or _carriage.call(&"knock_shaking")
	assert_true(knocked, "nobody came and the door knocked no more")
	_carriage.call(&"approach_door", true)
	simulate(_carriage, ceili((Carriage.KNOCK_EVERY + Carriage.KNOCK_SECONDS) / FRAME) + 1, FRAME)
	assert_false(_carriage.call(&"knock_shaking"), "the door knocked at the player standing there")
	_carriage.call(&"approach_door", false)
	Game.submit(HoldDoor.new(TEST_VISITOR))
	simulate(_carriage, ceili((Carriage.KNOCK_EVERY + Carriage.KNOCK_SECONDS) / FRAME) + 1, FRAME)
	assert_false(_carriage.call(&"knock_shaking"), "the door knocked with nobody there")


# Card #91 (docs/brainstorm.md, "A paciência por tempo"): away from the door the
# time only moves the mood, and the player hears it in the knocks, which come
# sooner and shake harder the closer the visitor is to the limit.
func test_an_impatient_visitor_knocks_sooner_and_harder() -> void:
	_carriage.call(&"_process", FRAME)
	var calm_strength: float = _carriage.call(&"knock_strength")
	for i: int in 3:
		Game.submit(Investigate.new(TEST_VISITOR, &"investigation.ask"))
	assert_eq(Game.rules.visitor_mood(TEST_VISITOR), RunRules.MOOD_AT_LIMIT)
	simulate(_carriage, ceili(Carriage.KNOCK_SECONDS / FRAME) + 1, FRAME)
	var frames_to_knock := 0
	for frame: int in ceili(Carriage.KNOCK_EVERY / FRAME):
		_carriage.call(&"_process", FRAME)
		frames_to_knock += 1
		if _carriage.call(&"knock_shaking"):
			break
	assert_lt(frames_to_knock * FRAME, Carriage.KNOCK_EVERY * 0.75, "the visitor at the limit knocked as slowly as a calm one")
	assert_gt(_carriage.call(&"knock_strength"), calm_strength, "the knock at the limit shook no harder")


func test_each_post_has_a_spot_and_something_the_sight_finds() -> void:
	for post: StringName in RunState.POSTS:
		assert_not_null(_carriage.call(&"post_spot", post), "no spot for the %s" % post)
	var uses: Array[StringName] = []
	for area: Node in _carriage.find_children("*", "Area3D", true, false):
		if area.has_meta(&"use"):
			uses.append(area.get_meta(&"use"))
	for post: StringName in RunState.POSTS:
		assert_has(uses, post, "the sight finds no %s" % post)


# Card #88: the roof's lens looks down at the visitor past the door's wall. The
# first one, clipped by its near plane, showed the wall's planks over the
# visitor's chest and a black band where the cut fell; it sees the visitor and
# the night behind them only, and has the face in the picture.
func test_the_roof_periscope_sees_the_visitor_and_nothing_of_the_cabin() -> void:
	var roof := _carriage.call(&"visitor_periscope") as SeatedCamera
	roof.make_current()
	roof._process(0.0)
	var portrait := _carriage.get_node("Portrait") as Node3D
	for node: Node in _carriage.find_children("*", "VisualInstance3D", true, false):
		# Only the accent mask's camera draws a cover (card #97).
		if node.name.begins_with("AccentCover"):
			assert_eq((node as VisualInstance3D).layers & roof.cull_mask, 0)
			continue
		var seen := ((node as VisualInstance3D).layers & roof.cull_mask) != 0
		# The rain falls outside, between the lens and them (card #228).
		if node.name == &"Drops":
			assert_true(seen, "it stops raining at the lens")
			continue
		assert_eq(seen, portrait.is_ancestor_of(node), "%s seen from the roof: %s" % [node.name, seen])
	var figure := portrait.get_node("Figure") as MeshInstance3D
	var box := figure.global_transform * figure.get_aabb()
	var face := box.get_center() + Vector3(0.0, box.size.y * 0.3, 0.0)
	assert_true(roof.is_position_in_frustum(face), "the face is out of the picture")
	assert_gt(roof.global_position.y, box.end.y, "the lens is not above the visitor")


func test_the_visitor_stands_outside_the_door() -> void:
	# Card #44: the portrait is seen through the gap, so it stands past the
	# door, on the side the gap opens to, with the visitor's own portrait.
	var portrait := _carriage.get_node("Portrait") as Node3D
	var door := _carriage.get_node("%DoorHinge") as Node3D
	assert_lt(portrait.global_position.z, door.global_position.z, "the portrait is inside the cabin")
	var figure := portrait.get_node("Figure") as MeshInstance3D
	assert_true(figure.visible)
	var texture: Texture2D = (figure.material_override as ShaderMaterial).get_shader_parameter(&"portrait")
	assert_eq(texture, (Game.content.visitor(TEST_VISITOR).portrait as PortraitDef).texture)


# Card #48: the door is at the back and the carriage rides away from it
# (decided by Leonardo on 16/12), so the layers pass on its sides. From the
# aisle behind the windows (the bench stood there until card #128), a look out to each side, a little toward the door, crosses no part of
# the cabin, and the stage stands outside. Since card #117 the walls are one
# model round the whole cabin, so the look is checked against its triangles,
# not its bounding box.
func test_each_side_wall_has_a_window_onto_the_stage() -> void:
	var eye := AISLE_EYE
	for side: float in [-1.0, 1.0]:
		var outside := Vector3(side * 3.0, eye.y, eye.z - 1.3)
		for part: Node in _carriage.get_node("Cabin").find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			# The look in the mesh's own space, so its triangles are read as they are
			var to_mesh := mesh.global_transform.affine_inverse()
			var from := to_mesh * eye
			var to := to_mesh * outside
			var faces := mesh.mesh.get_faces()
			var hit: Variant = null
			for i: int in range(0, faces.size(), 3):
				hit = Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2])
				if hit != null:
					break
			assert_null(hit, "%s shuts the window on the %s" % [mesh.name, "left" if side < 0.0 else "right"])
	assert_not_null(_carriage.get_node_or_null("Stage"), "nothing stands outside")


func test_the_lightning_shadow_falls_where_the_gap_shows_it() -> void:
	# Card #77: the shadow sat to the visitor's right, behind the door's edge,
	# and at 26° the hooded woman showed 0 px of it: a human looked like a
	# creature. Since card #88 the measure is from the door's post, where the
	# player stands to look. It checks only that the shadow's middle stands
	# clear of the figure's: whether the door's edge hides it there is the gap
	# board's count (tools/art_pipeline/prancha_fresta.gd).
	var walker := _carriage.get_node("Walker") as CabinWalker
	walker.lock_to(_carriage.get_node("%DoorSpot") as Node3D)
	walker.place_eyes(1.0)
	var camera := walker.eyes
	var portrait := _carriage.get_node("Portrait") as Node3D
	var figure := camera.unproject_position((portrait.get_node("Figure") as Node3D).global_position)
	var shadow := camera.unproject_position((portrait.get_node("Shadow") as Node3D).global_position)
	# Pixels of the 480×270 screen: the shadow must stand clear of the figure
	# toward the gap, not hide behind it (6 cm to the right gave under 1 px).
	assert_gt(figure.x - shadow.x, 8.0, "the shadow hides behind the visitor or the door")


# A run already out of the refuge, where the door shuts when nobody is at it: at
# the refuge it stands open to the camp (card #97, test_camp_scene.gd).
func _start_on_the_road() -> void:
	ContentFixture.start_game_at_the_door(SEED)
	Game.rules.state.region = &"region.test"


func _new_carriage() -> Node3D:
	var carriage: Node3D = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	return carriage


func _settle() -> void:
	simulate(_carriage, SETTLE_FRAMES, FRAME)


func _leave_oil(points: int) -> void:
	Game.rules.state.oil = points
	Game.state_changed.emit()
	_settle()


func _ambient_of(carriage: Node3D) -> float:
	return (carriage.get_node("WorldEnvironment") as WorldEnvironment).environment.ambient_light_energy


# The height of the flame's bottom, in the lantern's space.
func _flame_base(flame: MeshInstance3D) -> float:
	return flame.position.y - (flame.mesh as SphereMesh).height / 2.0 * flame.scale.y


func _door_cutoff() -> float:
	return _cutoff(&"Door")


func _cutoff(bus: StringName) -> float:
	return (AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0) as AudioEffectLowPassFilter).cutoff_hz


# The visitor at the door as an impostor drawn with these tells.
func _let_the_visitor_show(tells: Array[StringName]) -> void:
	var visitor: VisitorInstance = Game.rules.state.visitors[TEST_VISITOR]
	visitor.nature = VisitorInstance.IMPOSTOR
	visitor.tells = tells


# Asked after one short frame, which is too little for the eyes to blink again.
func _glints_seen() -> bool:
	_carriage.call(&"_process", 0.001)
	return (_carriage.find_child("EyeGlints") as Node3D).is_visible_in_tree()


func _door_angle() -> float:
	return (_carriage.find_child("DoorHinge") as Node3D).rotation.y


# The door's real actions and questions, after the defs a test brings.
func _add_door_content(defs: Array[Resource]) -> void:
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))


func assert_lantern_at(marker: String) -> void:
	var lantern := _carriage.find_child("Lantern") as Node3D
	var at := _carriage.find_child(marker) as Node3D
	assert_almost_eq(lantern.global_position, at.global_position, Vector3.ONE * 0.01, "lantern not at %s" % marker)


class StillFlame:
	extends FlameFlicker

	var blown := 0.0

	func blow(force: float) -> void:
		blown = force

	func advance(_delta: float, _waver := 1.0, _riding := 0.0) -> void:
		pass
