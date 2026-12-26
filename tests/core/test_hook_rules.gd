# The hook in the core (card #56; docs/brainstorm.md, "Paradas"): what can be
# hooked, what is on the rope, and what winding it in, letting it go and having it
# pulled back bring (card #214). Each test sets the chances to 0 or 1, so no seed decides what it
# checks, except the ones about the draws themselves.
# Left out on purpose: how the aim and the winding are measured, which the screen
# does (tests/game/), and where the find goes (the hold, #58).
extends GutTest

const SEED := 20261217
const STOP := ContentFixture.STOP
const LANTERN := ContentFixture.LANTERN
const PERISCOPE := ContentFixture.PERISCOPE
const PLAIN := ContentFixture.FIND_PLAIN
const DARK := ContentFixture.FIND_DARK
const TOLD := ContentFixture.FIND_TOLD
const FLASH := ContentFixture.FIND_FLASH
const KNOCKER := &"visitor.knocker"
const GOOD := 1.0
const BAD := 0.0


func test_only_what_a_search_of_this_visit_showed_can_be_hooked() -> void:
	var rules := _at_stop({})
	assert_false(rules.can_throw_hook(), "nothing was searched yet")
	assert_false(rules.submit(PullHook.new(PLAIN, GOOD)), "hooked before any search")
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.finds_to_hook(), _ids([DARK, PLAIN, TOLD]))
	assert_false(rules.submit(PullHook.new(FLASH, GOOD)), "hooked what only the lightning shows")
	assert_false(rules.submit(PullHook.new(ContentFixture.FIND_ABSENT, GOOD)), "hooked what is not there")
	assert_true(rules.submit(PullHook.new(DARK, GOOD)))
	_leave_and_come_back(rules)
	assert_false(rules.can_throw_hook(), "the last visit's search still counted")


# The lightning's find is hooked after the flash, in the dark and from memory
# (docs/brainstorm.md, "Paradas"), and what lies in plain sight comes with the
# flash too (card #90: the flash is no longer a search).
func test_what_the_lightning_showed_can_be_hooked_after_the_flash() -> void:
	var rules := _at_stop({})
	rules.submit(EnterPost.new(RunState.POST_WINDOW))
	rules.submit(PassTime.new(rules.state.next_lightning - rules.state.time_of_day))
	rules.submit(PassTime.new(1))
	assert_eq(rules.finds_to_hook(), _ids([FLASH, PLAIN]))
	assert_true(rules.submit(PullHook.new(FLASH, GOOD)))
	_leave_and_come_back(rules)
	assert_false(rules.can_throw_hook(), "the last visit's flash still counted")


# REGRESSÃO — review of #56: a perfect throw at a find the player could see came
# back empty, because only the periscope made it count.
func test_a_find_in_plain_sight_can_be_hooked_after_any_search() -> void:
	var rules := _at_stop({})
	assert_false(rules.submit(PullHook.new(PLAIN, GOOD)), "hooked before any search")
	rules.submit(SearchStop.new(LANTERN))
	assert_true(rules.submit(PullHook.new(PLAIN, GOOD)))
	rules.submit(WindIn.new())
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED, {"find": PLAIN}), 1)


func test_a_find_brought_in_is_gone_from_the_stop() -> void:
	var rules := _searched({})
	rules.submit(PullHook.new(DARK, GOOD))
	rules.submit(WindIn.new())
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED, {"stop": STOP, "find": DARK}), 1)
	assert_eq(rules.finds_shown_by(LANTERN), _ids([TOLD]))
	assert_false(rules.submit(PullHook.new(DARK, GOOD)), "hooked twice")
	_leave_and_come_back(rules)
	rules.submit(SearchStop.new(LANTERN))
	assert_eq(rules.finds_shown_by(LANTERN), _ids([TOLD]), "it came back")


func test_a_find_in_plain_sight_brought_in_leaves_the_painting() -> void:
	var rules := _at_stop({})
	rules.submit(SearchStop.new(PERISCOPE))
	rules.submit(PullHook.new(PLAIN, GOOD))
	rules.submit(WindIn.new())
	assert_eq(rules.finds_in_plain_sight(), _ids([]))


func test_a_missed_throw_costs_no_find() -> void:
	var rules := _searched({"hook_hold_chance": 1.0})
	assert_true(rules.submit(PullHook.new(DARK, 0.39)))
	assert_eq(_count(rules, FactTypes.HOOK_THROWN), 1)
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED) + _count(rules, FactTypes.HOOK_HELD), 0)
	assert_has(rules.finds_to_hook(), DARK)
	rules.submit(PullHook.new(DARK, 0.4))
	assert_eq(_count(rules, FactTypes.HOOK_HELD), 1, "the threshold itself catches")


# Every throw stirs the place, the missed ones too: that is what makes one more
# throw a decision.
func test_each_throw_at_a_stop_makes_something_alive_likelier() -> void:
	var rules := _searched({"hook_hold_chance": 0.0, "hook_hold_step": 0.5})
	assert_eq(rules.hold_chance(), 0.0)
	rules.submit(PullHook.new(DARK, BAD))
	assert_eq(rules.hold_chance(), 0.5)
	_leave_and_come_back(rules)
	assert_eq(rules.hold_chance(), 0.5, "leaving made the place calm again")
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(PullHook.new(DARK, BAD))
	assert_eq(rules.hold_chance(), 1.0)
	rules.submit(PullHook.new(DARK, GOOD))
	assert_eq(rules.held_by(), RunRules.ALIVE)


func test_every_catch_has_its_rope_and_what_is_on_it() -> void:
	for alive: float in [0.0, 1.0]:
		var rules := _held({"hook_hold_chance": alive})
		var by := RunRules.ALIVE if alive == 1.0 else RunRules.SNAG
		assert_eq(rules.held_by(), by)
		assert_eq(_count(rules, FactTypes.HOOK_HELD, {"stop": STOP, "find": DARK, "by": by}), 1)
		assert_eq(_count(rules, FactTypes.FIND_COLLECTED), 0, "it came in with the rope still out")


func test_with_the_rope_out_there_is_only_winding_and_letting_go() -> void:
	var rules := _held({})
	assert_false(rules.can_search_stop())
	assert_false(rules.submit(SearchStop.new(PERISCOPE)))
	assert_false(rules.submit(PullHook.new(TOLD, GOOD)))
	assert_true(rules.submit(ReleaseHook.new()))
	assert_true(rules.can_search_stop())


# Card #214: the find stays, so the rope is let go to keep the noise down and thrown
# again, and the next throw is likelier to find something alive.
func test_letting_go_leaves_the_find_in_its_place() -> void:
	var rules := _held({"hook_follow_share": 1.0})
	rules.submit(ReleaseHook.new())
	assert_eq(_count(rules, FactTypes.HOOK_RELEASED, {"stop": STOP, "find": DARK}), 1)
	assert_eq(_count(rules, FactTypes.FIND_LOST), 0)
	assert_eq(_harm(rules), 0)
	assert_eq(rules.held_by(), &"")
	assert_has(rules.finds_to_hook(), DARK)
	assert_true(rules.submit(PullHook.new(DARK, GOOD)))


func test_the_winch_needs_something_on_the_rope() -> void:
	var rules := _searched({})
	for command: Command in [WindIn.new(), YankRope.new(), RattleWinch.new(5), ReleaseHook.new()]:
		assert_false(rules.submit(command))
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED) + _count(rules, FactTypes.HOOK_YANKED), 0)


func test_winding_it_all_in_brings_the_find() -> void:
	for alive: float in [0.0, 1.0]:
		var rules := _held({"hook_hold_chance": alive})
		assert_true(rules.submit(WindIn.new()))
		assert_eq(_count(rules, FactTypes.FIND_COLLECTED, {"stop": STOP, "find": DARK}), 1)
		assert_eq(_harm(rules), 0, "winding it in with care cost something")
		assert_eq(rules.held_by(), &"")
		assert_false(rules.submit(WindIn.new()))


func test_debris_pulls_the_rope_back_and_takes_nothing_else() -> void:
	var rules := _held({"hook_hold_chance": 0.0, "hook_follow_share": 1.0})
	assert_true(rules.submit(YankRope.new()))
	assert_eq(_count(rules, FactTypes.HOOK_YANKED, {"stop": STOP, "find": DARK}), 1)
	assert_eq(_harm(rules), 0)
	assert_eq(rules.held_find(), DARK, "the find left the hook")


func test_something_alive_hurts_the_hand_by_default() -> void:
	var rules := _held({"hook_follow_share": 0.0, "hook_lost_share": 0.0})
	rules.submit(YankRope.new())
	assert_true(rules.hand_is_hurt())
	assert_eq(rules.held_find(), DARK, "the find left the hook")
	assert_true(rules.submit(WindIn.new()))


# REGRESSÃO — review of #56: with the hand already hurt, losing to something alive
# cost nothing more, so insisting was free.
func test_pulled_back_with_the_hand_already_hurt_the_hook_goes() -> void:
	var rules := _held({"hook_follow_share": 0.0, "hook_lost_share": 0.0})
	rules.submit(YankRope.new())
	rules.submit(YankRope.new())
	assert_false(rules.has_hook())
	assert_eq(_count(rules, FactTypes.HAND_HURT), 1)
	assert_eq(rules.held_by(), &"", "a hook that is gone holds a find")
	assert_false(rules.submit(WindIn.new()))
	assert_eq(_count(rules, FactTypes.FIND_LOST), 0)


func test_the_noise_and_the_yank_bring_him_nearer() -> void:
	var rules := _held({"hook_hold_chance": 0.0, "winch_haste": 0.4, "winch_yank_seconds": 7.0})
	rules.state.pursuit.come(500)
	assert_true(rules.submit(RattleWinch.new(5)))
	assert_eq(rules.state.pursuit.distance, 498)
	rules.submit(YankRope.new())
	assert_eq(rules.state.pursuit.distance, 428)
	for nothing: int in [0, -5]:
		assert_false(rules.submit(RattleWinch.new(nothing)))
	assert_eq(rules.state.pursuit.distance, 428)


# He arrives with the time alone, never in the middle of an answer of the rope.
func test_the_noise_alone_never_brings_him_to_the_door() -> void:
	var rules := _held({"hook_hold_chance": 0.0, "winch_yank_seconds": 60.0})
	# From the second expedition on, he may reach the carriage.
	rules.state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": ContentFixture.REGION})
	rules.state.pursuit.come(30)
	rules.submit(YankRope.new())
	assert_gt(rules.state.pursuit.distance, 0)
	assert_false(rules.ringmaster_waits())


func test_he_hears_nothing_while_he_bows_or_rests() -> void:
	var rules := _held({"hook_hold_chance": 0.0})
	for still: Callable in [func() -> void: rules.state.pursuit.bow(50), func() -> void: rules.state.pursuit.rest(50, 500)]:
		rules.state.pursuit.come(500)
		still.call()
		rules.submit(RattleWinch.new(50))
		rules.submit(YankRope.new())
		assert_eq(rules.state.pursuit.distance, 500)


# Ten times a second at most, and nothing on the screen reads it: as PassTime.
func test_the_noise_does_not_repaint_the_screens() -> void:
	var rules := _held({})
	watch_signals(rules)
	assert_true(rules.submit(RattleWinch.new(5)))
	assert_signal_not_emitted(rules, "state_changed")


func test_the_hurt_and_the_lost_hook_last_until_the_refuge() -> void:
	var hurt := _held({"hook_follow_share": 0.0, "hook_lost_share": 0.0})
	hurt.submit(YankRope.new())
	var torn := _held({"hook_follow_share": 0.0, "hook_lost_share": 1.0})
	torn.submit(YankRope.new())
	assert_false(torn.has_hook())
	assert_false(torn.hand_is_hurt(), "two punishments for one mistake")
	assert_false(torn.can_throw_hook())
	assert_false(torn.submit(PullHook.new(TOLD, GOOD)))
	for rules: RunRules in [hurt, torn]:
		Ride.take(rules, ContentFixture.GATE_NEAR)
		assert_true(rules.hand_is_hurt() or not rules.has_hook(), "the road healed it")
		rules.submit(ReturnToRefuge.new())
		assert_false(rules.hand_is_hurt())
		assert_true(rules.has_hook())


# The rare one: whoever was left outside followed the rope, and the door
# interrupts the stop like any knock.
func test_someone_left_outside_may_follow_the_rope_to_the_door() -> void:
	var rules := _held_with_visitor(HoldDoor.new(KNOCKER))
	rules.submit(YankRope.new())
	assert_eq(_count(rules, FactTypes.ROPE_FOLLOWED, {"stop": STOP, "visitor": KNOCKER}), 1)
	assert_eq(rules.visitor_at_door(), KNOCKER)
	assert_false(rules.can_search_stop())
	assert_false(rules.can_throw_hook())
	assert_false(rules.hand_is_hurt())


func test_with_nobody_left_outside_the_hand_is_hurt_instead() -> void:
	var rules := _held_with_visitor(OpenDoor.new(KNOCKER))
	rules.submit(YankRope.new())
	assert_eq(_count(rules, FactTypes.ROPE_FOLLOWED), 0)
	assert_eq(rules.visitor_at_door(), &"")
	assert_true(rules.hand_is_hurt())


# REGRESSÃO — revisão do #94: desde que só o primeiro bate no começo, todos os
# outros começam longe, e a corda puxava quem nunca bateu. Segue a corda só
# alguém deixado de fora (Decidido em 17/12), e não nesta mesma expedição.
func test_only_someone_turned_away_before_follows_the_rope() -> void:
	var never_knocked := _held_with_visitors([], [OpenDoor.new(KNOCKER)])
	never_knocked.submit(YankRope.new())
	assert_eq(_count(never_knocked, FactTypes.ROPE_FOLLOWED), 0, "a stranger followed")
	assert_true(never_knocked.hand_is_hurt())
	var this_expedition := _held_with_visitors([], [])
	assert_eq(_count(this_expedition, FactTypes.VISITOR_IGNORED, {"visitor": KNOCKER}), 1, "left knocking as the carriage went")
	this_expedition.submit(YankRope.new())
	assert_eq(_count(this_expedition, FactTypes.ROPE_FOLLOWED), 0, "turned away this expedition and followed")


# REGRESSÃO — revisão do #89: quem foi embora satisfeito com o óleo não foi
# recusado, e a corda o trazia como a quem ficou de fora.
func test_who_went_off_with_oil_does_not_follow_the_rope() -> void:
	var defs := _defs({"hook_hold_chance": 1.0, "hook_follow_share": 1.0})
	var knocker := ContentFixture.visitor(KNOCKER)
	var gift := ContentFixture.choice(&"choice.knocker.oil", null, ChoiceDef.NEUTRAL, ChoiceDef.GIVE_OIL, 0)
	gift.oil = 1
	knocker.greeting = ContentFixture.line(["line.knocker.greeting"], [gift])
	defs.append(knocker)
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	assert_true(rules.submit(Choose.new(KNOCKER, &"choice.knocker.oil")))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(PullHook.new(DARK, GOOD))
	assert_eq(rules.held_by(), RunRules.ALIVE)
	rules.submit(YankRope.new())
	assert_eq(_count(rules, FactTypes.ROPE_FOLLOWED), 0, "the rope brought who left satisfied")
	assert_true(rules.hand_is_hurt())


# REGRESSÃO — revisão do #94: com alguém já batendo, a corda trazia um segundo.
func test_nobody_follows_the_rope_to_a_door_already_taken() -> void:
	var rules := _held_with_visitors([HoldDoor.new(KNOCKER)], [])
	rules.state.visitors[&"visitor.other"].knock_again()
	rules.submit(YankRope.new())
	assert_eq(_count(rules, FactTypes.ROPE_FOLLOWED), 0)
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)


# REGRESSÃO — checklist do #94: a corda trazia alguém e a batida que a estrada
# já tinha sorteado vinha depois, duas batidas sem estrada no meio.
func test_whoever_the_rope_brings_takes_the_place_of_the_road_knock() -> void:
	var rules := _held_with_visitors([HoldDoor.new(KNOCKER)], [], {"knock_chance": 1.0, "knock_chance_per_strain": 0.0})
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK, "the road drew no knock")
	rules.submit(YankRope.new())
	assert_eq(rules.visitor_at_door(), KNOCKER)
	rules.submit(OpenDoor.new(KNOCKER))
	rules.submit(PassTime.new(100000))
	assert_eq(_count(rules, FactTypes.VISITOR_KNOCKED), 0)
	assert_eq(rules.visitor_at_door(), &"")


# The carriage cannot go with something on the rope, so going lets it go; a run
# can never leave the hold behind and find it at another stop.
func test_leaving_lets_go() -> void:
	var rules := _held({})
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(_count(rules, FactTypes.HOOK_RELEASED, {"stop": STOP, "find": DARK}), 1)
	assert_eq(rules.held_by(), &"")


func test_a_new_day_lets_go() -> void:
	var rules := _held({})
	rules.submit(StartNextDay.new())
	assert_eq(_count(rules, FactTypes.HOOK_RELEASED), 1)
	assert_eq(rules.held_by(), &"")


func test_a_run_saved_with_something_on_the_rope_goes_on() -> void:
	var rules := _held({})
	var state := RunSave.from_text(RunSave.to_text(rules.state))
	assert_not_null(state)
	var again := RunRules.new(_db({}), state)
	assert_eq(again.held_by(), RunRules.ALIVE)
	assert_true(again.submit(ReleaseHook.new()))


# REGRESSÃO — review of #56: the screen asks the painting where the held find
# hangs, and one gone from the catalog since the save is nowhere in it.
func test_a_hold_on_a_find_gone_from_the_catalog_holds_nothing() -> void:
	var rules := _held({})
	var state := RunSave.from_text(RunSave.to_text(rules.state))
	var defs := _defs({})
	var stop := ContentFixture.find(defs, STOP) as StopDef
	for entry: StopFindDef in stop.finds.duplicate():
		if entry.find.id == DARK:
			stop.finds.erase(entry)
	defs.erase(ContentFixture.find(defs, DARK))
	var again := RunRules.new(ContentFixture.db(defs), state)
	assert_eq(again.held_by(), &"")
	assert_eq(again.held_find(), &"")
	assert_true(again.can_throw_hook())
	assert_false(again.submit(ReleaseHook.new()))


func test_a_quality_that_is_no_number_is_a_miss() -> void:
	var rules := _searched({})
	rules.submit(PullHook.new(DARK, NAN))
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED), 0)


func test_the_same_seed_gives_the_same_rope_and_other_systems_do_not_move() -> void:
	var different := {}
	for run_seed: int in 30:
		var first := _story(run_seed)
		assert_eq(_story(run_seed), first)
		different[first] = true
	assert_gt(different.size(), 3, "every seed tells the same story")
	var rules := _searched({})
	var before := rules.state.rngs.to_dict()
	rules.submit(PullHook.new(DARK, GOOD))
	var after := rules.state.rngs.to_dict()
	for system: String in before:
		assert_eq(after[system] != before[system], system == "hook", "generator %s" % system)


func _story(run_seed: int) -> String:
	var rules := _searched({"hook_hold_chance": 0.5}, run_seed)
	rules.submit(PullHook.new(DARK, GOOD))
	rules.submit(YankRope.new())
	rules.submit(WindIn.new())
	rules.submit(PullHook.new(TOLD, GOOD))
	rules.submit(WindIn.new())
	var story := ""
	for fact: Fact in rules.state.facts.entries():
		story += "%s %s;" % [fact.type, fact.args.get("by", "")]
	return story


func _defs(numbers: Dictionary) -> Array[Resource]:
	var defs := ContentFixture.region_with_stop()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.hook_hold_chance = 0.0
	balance.hook_hold_step = 0.0
	for number: String in numbers:
		balance.set(number, numbers[number])
	return defs


func test_full_hold_survives_reload_and_settles_once(slot: int = use_parameters([-1, 0])) -> void:
	var db := _db({"hook_hold_chance": 0.0})
	db.balance().hold_capacity = 1
	db.find(DARK).cargo_name_key = "cargo.food"
	var rules := ContentFixture.start_at_the_door(db, SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	rules.state.cargo.append({"find": String(PLAIN), "stop": String(STOP), "owner": ""})
	assert_true(rules.submit(PullHook.new(DARK, GOOD)))
	assert_true(rules.submit(WindIn.new()))
	assert_false(rules.submit(PassTime.new(1)))
	rules = RunRules.new(db, RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(rules.state.incoming.get("find"), String(DARK))
	assert_true(rules.submit(DropCargo.new(slot)))
	assert_false(rules.submit(DropCargo.new(slot)))
	assert_false(rules.submit(PullHook.new(DARK, GOOD)))
	assert_eq(rules.state.cargo.size(), 1)
	assert_eq(rules.state.cargo[0]["find"], String(PLAIN if slot == -1 else DARK))


func test_cargo_enters_only_once_wound_in(wound: bool = use_parameters([true, false])) -> void:
	var rules := _held({"hook_hold_chance": 0.0})
	rules._content.find(DARK).cargo_name_key = "cargo.food"
	assert_true(rules.submit(WindIn.new() if wound else ReleaseHook.new()))
	assert_eq(rules.state.cargo.size(), 1 if wound else 0)


# A run saved by the old tug (#56) comes back with its rope on the winch, and what
# that tug lost stays lost.
func test_a_run_saved_in_the_old_tug_goes_on() -> void:
	var rules := _searched({})
	rules.state.facts.record(FactTypes.HOOK_HELD, 1, {"stop": STOP, "find": TOLD, "by": RunRules.ALIVE})
	rules.state.facts.record(FactTypes.FIND_LOST, 1, {"stop": STOP, "find": TOLD})
	rules.state.facts.record(FactTypes.HOOK_HELD, 1, {"stop": STOP, "find": DARK, "by": RunRules.SNAG})
	var again := RunRules.new(_db({}), RunSave.from_text(RunSave.to_text(rules.state)))
	assert_eq(again.held_find(), DARK)
	assert_true(again.submit(WindIn.new()))
	assert_does_not_have(again.finds_to_hook(), TOLD)


# A piece of the show lost in the old tug stays at the stop, but its rope is in.
func test_the_rope_of_a_piece_lost_in_the_old_tug_is_in() -> void:
	var rules := _searched({})
	rules._content.find(TOLD).show_piece = &"page"
	rules.state.facts.record(FactTypes.HOOK_HELD, 1, {"stop": STOP, "find": TOLD, "by": RunRules.ALIVE})
	assert_eq(rules.held_find(), TOLD)
	rules.state.facts.record(FactTypes.FIND_LOST, 1, {"stop": STOP, "find": TOLD})
	assert_eq(rules.held_by(), &"")
	assert_has(rules.finds_to_hook(), TOLD)


# The review of #214: a knock leaves the rope out, and what the player got at the
# door let go of it, with no fact to say so.
func test_what_comes_in_at_the_door_leaves_the_rope_out() -> void:
	var rules := _held({})
	rules.state.facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": STOP, "find": TOLD})
	assert_eq(rules.held_find(), DARK)
	assert_eq(rules.held_by(), RunRules.ALIVE)
	assert_true(rules.submit(WindIn.new()))
	assert_eq(rules.held_by(), &"")
	assert_eq(_count(rules, FactTypes.FIND_COLLECTED, {"find": DARK}), 1)


func _db(numbers: Dictionary) -> ContentDB:
	return ContentFixture.db(_defs(numbers))


func _at_stop(numbers: Dictionary, run_seed: int = SEED) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_db(numbers), run_seed)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	return rules


func _searched(numbers: Dictionary, run_seed: int = SEED) -> RunRules:
	var rules := _at_stop(numbers, run_seed)
	rules.submit(SearchStop.new(LANTERN))
	return rules


# The hook caught the dark find, with something alive on the rope unless told.
func _held(numbers: Dictionary) -> RunRules:
	var rules := _searched(numbers.merged({"hook_hold_chance": 1.0}))
	rules.submit(PullHook.new(DARK, GOOD))
	assert_ne(rules.held_by(), &"", "no rope is out")
	return rules


# The same, after a visitor was answered, and losing always sends someone.
func _held_with_visitor(answer: Command) -> RunRules:
	var defs := _defs({"hook_hold_chance": 1.0, "hook_follow_share": 1.0})
	defs.append(ContentFixture.visitor(KNOCKER))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.submit(answer)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(PullHook.new(DARK, GOOD))
	assert_eq(rules.held_by(), RunRules.ALIVE)
	return rules


func _leave_and_come_back(rules: RunRules) -> void:
	Ride.take(rules, ContentFixture.GATE_NEAR)
	Ride.take(rules, ContentFixture.GATE_NEAR)


func _harm(rules: RunRules) -> int:
	return (
		_count(rules, FactTypes.HOOK_LOST) + _count(rules, FactTypes.HAND_HURT)
		+ _count(rules, FactTypes.ROPE_FOLLOWED)
	)


# Two visitors, the knocker answered at the refuge with `before` (nothing:
# left knocking as the carriage goes) and the other one, who never knocked,
# answered with `other_answers` if the door brings them; then something alive
# is on the rope and being pulled back always sends someone.
func _held_with_visitors(before: Array, other_answers: Array, numbers: Dictionary = {}) -> RunRules:
	var defs := _defs(numbers.merged({"hook_hold_chance": 1.0, "hook_follow_share": 1.0}))
	defs.append(ContentFixture.visitor(KNOCKER))
	defs.append(ContentFixture.visitor(&"visitor.other"))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	for answer: Command in before + other_answers:
		rules.submit(answer)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(SearchStop.new(LANTERN))
	rules.submit(PullHook.new(DARK, GOOD))
	assert_eq(rules.held_by(), RunRules.ALIVE)
	return rules


func _count(rules: RunRules, type: StringName, filter: Dictionary = {}) -> int:
	return rules.state.facts.count(type, filter)


func _ids(ids: Array) -> Array[StringName]:
	var typed: Array[StringName] = []
	typed.assign(ids)
	return typed
