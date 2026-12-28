# The theater, where the show ends (card #179; docs/run.md, section 6), and the endings the
# curtain brings (card #180, section 7): the pieces in their order, the rope that keeps
# what was won, the Apresentador who comes meanwhile, and who is aboard as it falls.
extends GutTest

const FEIRA := &"region.feira"
const THEATER := &"map_node.feira.mask_theater"
const PIECES: Array[StringName] = [&"page", &"rope", &"mask"]
const HUMAN := VisitorInstance.HUMAN
const IMPOSTOR := VisitorInstance.IMPOSTOR
const A := &"visitor.bride"
const B := &"visitor.courier"
const C := &"visitor.mother"


func test_the_pieces_go_to_the_stage_one_by_one_in_their_order() -> void:
	var rules := _at_theater()
	assert_eq(rules.piece_to_set(), &"mask")
	for wrong: StringName in [&"page", &"rope", &"", &"other"]:
		assert_false(rules.submit(SetPiece.new(wrong)), "%s before the mask" % wrong)
	for piece: StringName in RunRules.STAGE_ORDER:
		assert_false(rules.can_lower_curtain(), "before the %s" % piece)
		assert_false(rules.submit(LowerCurtain.new(1)))
		assert_eq(rules.piece_to_set(), piece)
		assert_true(rules.submit(SetPiece.new(piece)))
		assert_false(rules.submit(SetPiece.new(piece)), "%s twice" % piece)
		assert_true(rules.has_show_piece(piece), "the run still remembers getting it")
	assert_eq(rules.piece_to_set(), &"")
	assert_true(rules.can_lower_curtain())


func test_the_show_does_not_begin_without_a_piece() -> void:
	for missing: StringName in PIECES:
		var rules := _at_theater([missing])
		assert_eq(rules.piece_to_set(), &"", "without the %s" % missing)
		assert_false(rules.submit(SetPiece.new(&"mask")))
		assert_false(rules.show_holds_the_carriage())
		assert_true(rules.submit(TravelRoad.new(&"road.feira.theater_gate")), "a run without it still has a way home")


func test_nor_anywhere_else() -> void:
	var rules := _at_theater()
	rules.state.map_node = &"map_node.feira.carousel"
	assert_eq(rules.piece_to_set(), &"")
	assert_false(rules.submit(SetPiece.new(&"mask")))


func test_with_the_three_the_carriage_goes_no_farther() -> void:
	var rules := _at_theater()
	assert_true(rules.show_holds_the_carriage())
	assert_eq([rules.way_by(true), rules.way_by(false)], [&"", &""])
	assert_false(rules.submit(TravelRoad.new(&"road.feira.theater_gate")))
	assert_false(rules.submit(ReturnToRefuge.new()))


# A run saved on the ring of before card #167 may have the siege here, which goes only as
# the carriage leaves.
func test_a_siege_does_not_lock_the_run_at_the_theater() -> void:
	var rules := _at_theater()
	rules.state.regions[FEIRA].siege_stop = &"stop.feira.mask_theater"
	rules.state.facts.record(FactTypes.SIEGE_BEGAN, 1, {"stop": "stop.feira.mask_theater"})
	assert_true(rules.siege_active())
	assert_true(rules.submit(TravelRoad.new(&"road.feira.theater_gate")))


func test_whoever_is_at_the_door_comes_first_and_nobody_after_the_mask() -> void:
	var rules := _at_theater()
	rules.state.visitors[A].place = VisitorInstance.OUTSIDE
	assert_eq(rules.piece_to_set(), &"", "somebody knocks")
	assert_false(rules.submit(SetPiece.new(&"mask")))
	rules.state.visitors[A].place = VisitorInstance.AWAY
	rules.state.next_knock = rules.state.time_of_day + 5
	assert_true(rules.submit(SetPiece.new(&"mask")))
	assert_true(rules.submit(PassTime.new(200)))
	assert_eq(rules.visitor_at_door(), &"")


func test_the_curtain_keeps_what_was_won_and_a_yank_takes_some_back() -> void:
	var rules := _with_the_rope()
	var whole := rules._content.balance().curtain_teeth
	assert_true(rules.submit(LowerCurtain.new(100)))
	assert_almost_eq(rules.curtain_share(), 100.0 / whole, 0.0001)
	rules.submit(PassTime.new(50))
	assert_eq(rules.state.curtain, 100, "let go, it stays")
	var behind := rules.state.pursuit.distance
	assert_true(rules.submit(YankRope.new()))
	assert_eq(rules.state.curtain, 100 - rules._content.balance().curtain_yank_teeth)
	assert_eq(rules.state.facts.count(FactTypes.CURTAIN_YANKED), 1)
	assert_lt(rules.state.pursuit.distance, behind, "he hears it")
	rules.state.curtain = 3
	assert_true(rules.submit(YankRope.new()))
	assert_eq(rules.state.curtain, 0, "never above the top")
	for wrong: int in [0, -4]:
		assert_false(rules.submit(LowerCurtain.new(wrong)))


func test_the_winch_is_heard_as_with_the_hook() -> void:
	var rules := _with_the_rope()
	var behind := rules.state.pursuit.distance
	assert_true(rules.submit(RattleWinch.new(10)))
	assert_eq(behind - rules.state.pursuit.distance, roundi(10 * rules._content.balance().winch_haste))


func test_a_tooth_does_not_repaint_every_screen() -> void:
	var rules := _with_the_rope()
	watch_signals(rules)
	rules.submit(LowerCurtain.new(1))
	assert_signal_not_emitted(rules, "state_changed")
	_drop(rules)
	assert_signal_emitted(rules, "state_changed", "the last one ends the run")


# He takes someone, and the rope is where it was.
func test_he_takes_one_and_the_player_goes_on() -> void:
	var rules := _with_the_rope({A: HUMAN})
	rules.submit(LowerCurtain.new(90))
	_he_arrives(rules)
	assert_true(rules.ringmaster_waits())
	assert_false(rules.submit(LowerCurtain.new(1000)), "not while he waits")
	assert_true(rules.submit(PointOut.new(A)))
	assert_eq(rules.state.curtain, 90)
	assert_eq(rules.audience(), [A] as Array[StringName])
	_drop(rules)
	assert_eq(rules.ending(), FactTypes.CURTAIN)


func test_with_nobody_to_give_he_takes_the_player() -> void:
	var rules := _with_the_rope()
	_he_arrives(rules)
	assert_eq(rules.ending(), FactTypes.PLAYER_TAKEN)
	assert_false(rules.submit(LowerCurtain.new(1000)))
	assert_eq(rules.state.facts.count(FactTypes.RUN_ENDED), 1)


# The precedence of a tie: the winch's last command, then the time that would bring him.
func test_the_last_tooth_wins_if_it_comes_before_the_time() -> void:
	var rules := _with_the_rope()
	rules.state.pursuit.come(1)
	_drop(rules)
	assert_eq(rules.ending(), FactTypes.CURTAIN)
	assert_false(rules.submit(PassTime.new(100)))
	assert_eq(rules.ending(), FactTypes.CURTAIN)


func test_who_is_aboard_says_how_it_ends(case: Array = use_parameters([
	[{}, FactTypes.CURTAIN, 0, 0],
	[{A: HUMAN}, FactTypes.CURTAIN, 0, 0],
	[{A: HUMAN, B: IMPOSTOR}, FactTypes.CURTAIN, 1, 1],
	[{A: HUMAN, B: IMPOSTOR, C: IMPOSTOR}, FactTypes.CURTAIN, 2, 1],
	[{A: IMPOSTOR}, FactTypes.REPLACED, 1, 0],
	[{A: IMPOSTOR, B: IMPOSTOR}, FactTypes.REPLACED, 2, 0],
])) -> void:
	var rules := _with_the_rope(case[0])
	_drop(rules)
	assert_eq(rules.ending(), case[1], "%s" % case[0])
	var facts := rules.state.facts
	assert_eq(facts.count(FactTypes.CURTAIN_FELL), 1)
	assert_eq(facts.count(FactTypes.RUN_ENDED), 1)
	assert_eq(facts.count(FactTypes.IMPOSTOR_REVEALED), case[2])
	assert_eq(facts.count(FactTypes.VISITOR_TAKEN), case[3])
	for command: Command in [LowerCurtain.new(5), PassTime.new(10), SpendLastNight.new(), ReturnToRefuge.new(), YankRope.new()]:
		assert_false(rules.submit(command), "the run is over")
	assert_eq(facts.last().type, FactTypes.RUN_ENDED)


# An impostor who stayed by the fire was not there: nobody learns of them.
func test_whoever_stayed_at_the_refuge_does_not_weigh() -> void:
	var rules := _with_the_rope({A: HUMAN})
	rules.state.visitors[B].place = VisitorInstance.INSIDE
	rules.state.visitors[B].nature = IMPOSTOR
	_drop(rules)
	assert_eq(rules.ending(), FactTypes.CURTAIN)
	assert_eq(rules.state.facts.count(FactTypes.IMPOSTOR_REVEALED), 0)
	assert_eq(rules.morning(), [[A, &""], [B, FactTypes.TRAVELLER_CHOSEN]])


func test_the_page_after_the_curtain_tells_who_was_aboard_and_who_was_lost() -> void:
	var rules := _with_the_rope({A: HUMAN, B: IMPOSTOR})
	rules.state.visitors[C].place = VisitorInstance.LOST
	rules.state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": C, "place": VisitorInstance.INSIDE})
	_drop(rules)
	assert_eq(rules.morning(), [[B, FactTypes.IMPOSTOR_REVEALED], [A, FactTypes.VISITOR_TAKEN], [C, FactTypes.RINGMASTER_TOOK]])


func test_the_audience_is_whoever_was_lost_with_no_nature() -> void:
	var rules := _at_theater()
	assert_eq(rules.audience(), [] as Array[StringName])
	var facts := rules.state.facts
	facts.record(FactTypes.VISITOR_FELL, 1, {"visitor": A})
	facts.record(FactTypes.VISITOR_FLED, 1, {"visitor": B})
	facts.record(FactTypes.CARRIAGE_ATE, 1, {"expedition": "1", "item": "find.food", "visitor": "", "origin": "x", "owner": ""})
	facts.record(FactTypes.CARRIAGE_ATE, 1, {"expedition": "2", "item": "", "visitor": C, "origin": "x", "owner": ""})
	facts.record(FactTypes.VISITOR_LEFT, 1, {"visitor": &"visitor.lamplighter"})
	assert_eq(rules.audience(), [A, B, C] as Array[StringName])


func test_the_show_comes_back_from_the_save_at_every_step() -> void:
	var rules := _at_theater([], {A: HUMAN})
	var steps: Array[Command] = [SetPiece.new(&"mask"), SetPiece.new(&"page"), SetPiece.new(&"rope"), EnterPost.new(RunState.POST_HATCH), LowerCurtain.new(70), YankRope.new()]
	for step: Command in steps:
		assert_true(rules.submit(step))
		var state := RunSave.from_text(RunSave.to_text(rules.state))
		assert_not_null(state)
		rules = RunRules.new(ContentDB.load_dir(), state)
	assert_eq(rules.state.curtain, 70 - rules._content.balance().curtain_yank_teeth)
	assert_true(rules.can_lower_curtain())
	_drop(rules)
	var over := RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(over.ending(), FactTypes.CURTAIN)
	assert_eq(over.morning(), rules.morning())
	assert_false(over.submit(LowerCurtain.new(1)))


func test_a_run_saved_before_the_curtain_opens_with_it_up() -> void:
	var data: Dictionary = str_to_var(RunSave.to_text(_at_theater().state))
	data["save_version"] = 25
	data["run"].erase("curtain")
	var back := RunSave.from_text(var_to_str(data))
	assert_not_null(back)
	if back != null:
		assert_eq(back.curtain, 0)
		assert_eq(RunRules.new(ContentDB.load_dir(), back).piece_to_set(), &"mask")


func test_a_curtain_that_cannot_be_is_refused() -> void:
	var up: Dictionary = str_to_var(RunSave.to_text(_at_theater().state))
	var pulling := _with_the_rope()
	pulling.submit(LowerCurtain.new(9))
	var down := RunSave.to_text(pulling.state)
	_drop(pulling)
	var over := RunSave.to_text(pulling.state)
	for wrong: Variant in [-1, "3", 5]:
		var broken := up.duplicate(true)
		broken["run"]["curtain"] = wrong
		assert_null(RunSave.from_text(var_to_str(broken)), "%s with no rope" % [wrong])
	var swapped: Dictionary = str_to_var(down)
	for fact: Dictionary in swapped["run"]["facts"]:
		if fact["type"] == String(FactTypes.PIECE_SET) and String(fact["args"]["piece"]) == "mask":
			fact["args"]["piece"] = "rope"
	assert_null(RunSave.from_text(var_to_str(swapped)), "out of order")
	for ending: StringName in [FactTypes.LAST_NIGHT, FactTypes.PLAYER_TAKEN]:
		var other: Dictionary = str_to_var(over)
		other["run"]["facts"][-1]["args"]["ending"] = String(ending)
		assert_null(RunSave.from_text(var_to_str(other)), "the curtain fell and it ended by %s" % ending)
	var open_: Dictionary = str_to_var(over)
	open_["run"]["facts"].pop_back()
	assert_null(RunSave.from_text(var_to_str(open_)), "the curtain fell and the run goes on")


# The rope is worked at the hatch and nowhere else, or the player would wind it and hold the
# Apresentador with a look at once.
func test_the_rope_is_worked_only_at_the_hatch() -> void:
	var rules := _with_the_rope()
	rules.submit(LowerCurtain.new(40))
	rules.submit(LeavePost.new())
	for post: StringName in [RunState.WALKING, RunState.POST_DOOR, RunState.POST_PERISCOPE]:
		if post != RunState.WALKING:
			assert_true(rules.submit(EnterPost.new(post)))
		assert_true(rules.can_lower_curtain(), "it is still there to be taken")
		for command: Command in [LowerCurtain.new(5), YankRope.new(), RattleWinch.new(5)]:
			assert_false(rules.submit(command), "%s" % post)
		rules.submit(LeavePost.new())
	assert_eq(rules.state.curtain, 40)


# Whoever kept watch goes with the rest, and the run still opens afterwards.
func test_the_end_saves_and_opens_whoever_kept_watch(natures: Array = use_parameters([[IMPOSTOR, HUMAN], [HUMAN, IMPOSTOR], [IMPOSTOR, IMPOSTOR], [HUMAN, HUMAN]])) -> void:
	var rules := _with_the_rope({A: natures[0], B: natures[1]})
	rules.state.lookout.post(A, 50)
	assert_not_null(RunSave.from_text(RunSave.to_text(rules.state)))
	_drop(rules)
	var back := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(back, "%s" % [natures])
	if back != null:
		assert_eq(RunRules.new(ContentDB.load_dir(), back).ending(), rules.ending())


func test_with_the_mask_on_nobody_is_called_down_from_the_roof() -> void:
	var rules := _at_theater()
	rules.state.visitors[A].place = VisitorInstance.ON_ROOF
	assert_eq(rules.stowaway(), A)
	assert_true(rules.submit(EnterPost.new(RunState.POST_PERISCOPE)))
	assert_true(rules.can_call_stowaway())
	assert_true(rules.submit(SetPiece.new(&"mask")))
	assert_false(rules.can_call_stowaway())
	assert_false(rules.submit(CallStowaway.new(A)))
	assert_true(rules.can_see_stowaway(), "still up there, and still heard")


# REGRESSÃO — review of #179: something alive on the hook could bring one back to the door
# with the mask already on.
func test_with_the_mask_on_the_hook_stays_in() -> void:
	var rules := _at_theater()
	assert_true(rules.submit(EnterPost.new(RunState.POST_PERISCOPE)))
	assert_true(rules.submit(SearchStop.new(&"investigation.periscope")))
	assert_true(rules.submit(LeavePost.new()))
	assert_true(rules.submit(EnterPost.new(RunState.POST_HATCH)))
	assert_true(rules.can_throw_hook())
	# With the rope out, whatever is on it comes first.
	var balance := rules._content.balance()
	var chance := balance.hook_hold_chance
	balance.hook_hold_chance = 1.0
	assert_true(rules.submit(PullHook.new(rules.finds_to_hook()[0], 1.0)))
	balance.hook_hold_chance = chance
	assert_ne(rules.held_by(), &"")
	assert_false(rules.submit(SetPiece.new(&"mask")))
	assert_true(rules.submit(WindIn.new()))
	if not rules.state.incoming.is_empty():
		assert_true(rules.submit(DropCargo.new(-1)))
	assert_true(rules.submit(SetPiece.new(&"mask")))
	assert_false(rules.can_throw_hook())


# With fewer teeth than when it was saved, one is always left to win.
func test_a_curtain_saved_with_more_teeth_can_still_come_down() -> void:
	var rules := _with_the_rope()
	rules.submit(LowerCurtain.new(9))
	rules.state.curtain = rules._content.balance().curtain_teeth + 40
	var back := RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_lt(back.curtain_share(), 1.0)
	assert_true(back.submit(LowerCurtain.new(1)))
	assert_eq(back.ending(), FactTypes.CURTAIN)


# At the theater in the third expedition, but without these pieces and with these aboard.
func _at_theater(missing: Array = [], aboard := {}) -> RunRules:
	var rules := RunRules.start(ContentDB.load_dir(), 4)
	var facts := rules.state.facts
	for trip: int in 2:
		facts.record(FactTypes.REGION_ENTERED, 1, {"region": FEIRA})
		facts.record(FactTypes.REFUGE_RETURNED, 1)
	for piece: StringName in PIECES:
		if not missing.has(piece):
			facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": "stop.test", "find": "find.%s" % piece})
	assert_true(rules.submit(EnterRegion.new(FEIRA)))
	for id: StringName in aboard:
		rules.state.visitors[id].place = VisitorInstance.INSIDE
		rules.state.visitors[id].nature = aboard[id]
		facts.record(FactTypes.DOOR_OPENED, 1, {"visitor": id})
	facts.record(FactTypes.ROAD_TAKEN, 1, {"road": "road.feira.to_wreck", "from": rules.state.map_node, "lit": FactTypes.LIT})
	rules.state.map_node = THEATER
	rules.state.next_knock = RunState.NO_KNOCK
	assert_eq(rules.current_stop(), &"stop.feira.mask_theater")
	return rules


func _with_the_rope(aboard := {}) -> RunRules:
	var rules := _at_theater([], aboard)
	for piece: StringName in RunRules.STAGE_ORDER:
		assert_true(rules.submit(SetPiece.new(piece)))
	assert_true(rules.submit(EnterPost.new(RunState.POST_HATCH)))
	return rules


func _drop(rules: RunRules) -> void:
	assert_true(rules.submit(LowerCurtain.new(rules._content.balance().curtain_teeth)))


func _he_arrives(rules: RunRules) -> void:
	rules.state.pursuit.come(3)
	rules.submit(PassTime.new(3))
