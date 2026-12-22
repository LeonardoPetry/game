# The fogueira between expeditions (card #97; docs/brainstorm.md, "O refúgio:
# a fogueira" and "Dentro e fora"): whoever went in at the door sits at the
# fire, and before each expedition the player chooses who goes and where each
# one rides, inside or on the step, or leaves them at the refuge. Only who was
# chosen (or boarded at the door) since the last return travels. A run has
# BalanceDef.expeditions expeditions; past the last one the carriage does not
# set out again.
extends GutTest

const SEED := 20261221
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"


func test_nobody_sits_at_the_fire_before_anyone_went_in() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	assert_eq(rules.at_fire(), [])


func test_whoever_came_back_sits_at_the_fire_and_stays_until_chosen() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_eq(rules.at_fire(), [A])
	assert_eq(rules.travel_place(A), ChooseTraveller.STAYS)
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [])


func test_choosing_one_to_ride_inside_makes_them_travel() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_eq(rules.travel_place(A), VisitorInstance.INSIDE)
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [A])
	assert_eq(rules.state.facts.count(FactTypes.TRAVELLER_CHOSEN, {"visitor": A, "place": VisitorInstance.INSIDE}), 1)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [A], "still travelling once the carriage sets out")


# One who rode inside may go on the step next time: the place is the fire's to
# choose, not the door's.
func test_one_who_rode_inside_may_be_sent_on_the_step() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.ON_STEP)))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.ON_STEP)
	assert_eq(rules.travellers(VisitorInstance.ON_STEP), [A])
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [])


func test_one_on_the_step_risks_the_road_and_one_who_stays_does_not() -> void:
	var rules := _back_with(VisitorInstance.ON_STEP)
	rules._content.balance().step_loss_chance = 1.0
	rules._content.balance().step_loss_most = 1.0
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.ON_STEP)))
	assert_true(rules.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.ON_STEP, "the last choice holds: A stayed")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_FELL), 0)
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)), "back to the entry, the way home")
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.ON_STEP)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.LOST)


func test_a_place_holds_only_its_room() -> void:
	var rules := _back_with_both()
	rules._content.balance().inside_room = 1
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_false(rules.can_choose_traveller(B, VisitorInstance.INSIDE))
	assert_false(rules.submit(ChooseTraveller.new(B, VisitorInstance.INSIDE)))
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [A])
	assert_true(rules.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)))
	assert_true(rules.submit(ChooseTraveller.new(B, VisitorInstance.INSIDE)), "the place A left is free")
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [B])


func test_a_choice_that_changes_nothing_is_refused() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_false(rules.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)), "A stays already")
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_false(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_eq(rules.state.facts.count(FactTypes.TRAVELLER_CHOSEN), 1)


func test_only_the_refuge_chooses() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_false(rules.can_choose_traveller(A, VisitorInstance.INSIDE))
	assert_false(rules.submit(ChooseTraveller.new(A, VisitorInstance.INSIDE)))
	assert_eq(rules.at_fire(), [], "the fire is the refuge's")


func test_only_who_went_in_can_be_chosen() -> void:
	var rules := _back_with(VisitorInstance.INSIDE)
	assert_false(rules.submit(ChooseTraveller.new(B, VisitorInstance.INSIDE)), "B never went in")
	assert_false(rules.submit(ChooseTraveller.new(&"visitor.nobody", VisitorInstance.INSIDE)))
	assert_false(rules.submit(ChooseTraveller.new(A, VisitorInstance.AWAY)), "no such place to ride")


func test_whoever_was_lost_leaves_the_fire() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	assert_true(rules.submit(LetClimb.new(A)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules._content.balance().step_loss_chance = 1.0
	rules._content.balance().step_loss_most = 1.0
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_true(rules.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.at_fire(), [])
	assert_false(rules.submit(ChooseTraveller.new(A, VisitorInstance.ON_STEP)))


# The prologue's knock comes at the refuge, before the first expedition: who is
# let in there sits at the fire already, riding where the door put them, and
# the fire may change it.
func test_the_one_let_in_at_the_refuge_may_be_left_there() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	assert_true(rules.submit(OpenDoor.new(A)))
	assert_eq(rules.at_fire(), [A])
	assert_eq(rules.travel_place(A), VisitorInstance.INSIDE)
	assert_true(rules.submit(ChooseTraveller.new(A, ChooseTraveller.STAYS)))
	assert_eq(rules.travellers(VisitorInstance.INSIDE), [])


func test_the_run_sets_out_only_its_expeditions() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	rules._content.balance().expeditions = 2
	assert_eq(rules.expeditions_left(), 2)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(rules.expeditions_left(), 1)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.expeditions_left(), 0)
	assert_false(rules.submit(EnterRegion.new(ContentFixture.REGION)), "the last expedition is over")
	assert_eq(rules.current_region(), &"")


func test_the_choices_survive_a_save() -> void:
	var rules := _back_with_both()
	assert_true(rules.submit(ChooseTraveller.new(A, VisitorInstance.ON_STEP)))
	assert_true(rules.submit(ChooseTraveller.new(B, VisitorInstance.INSIDE)))
	var loaded := RunRules.new(rules._content, RunState.from_dict(rules.state.to_dict()))
	assert_eq(loaded.travellers(VisitorInstance.ON_STEP), [A])
	assert_eq(loaded.travellers(VisitorInstance.INSIDE), [B])


# A back from an expedition in `place`, where the door put them.
func _back_with(place: StringName) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	var command: Command = LetClimb.new(A) if place == VisitorInstance.ON_STEP else OpenDoor.new(A)
	assert_true(rules.submit(command))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	return rules


# A and B both back inside: A from the prologue's knock, B from a road's.
func _back_with_both() -> RunRules:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	assert_true(rules.submit(OpenDoor.new(A)))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	rules.state.visitors[B].knock_again()
	assert_true(rules.submit(OpenDoor.new(B)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.at_fire(), [A, B])
	return rules


func _content() -> ContentDB:
	var defs := ContentFixture.region()
	defs.append_array([ContentFixture.visitor(A, 0.0), ContentFixture.visitor(B, 0.0), ContentFixture.visitor(C, 0.0)])
	defs.append_array(ContentFixture.door())
	return ContentFixture.db(defs)
