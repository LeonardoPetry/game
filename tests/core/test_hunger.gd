extends GutTest

const REGION := &"region.feira"
const MOTHER := &"visitor.mother"
const FOOD := {"find": "find.food", "stop": "stop.feira.camp", "owner": "visitor.bride"}

var db: ContentDB


func before_each() -> void:
	db = ContentDB.load_dir()
	assert_eq(db.errors, PackedStringArray())


func _first() -> RunRules:
	var rules := RunRules.start(db, 4)
	assert_true(rules.submit(EnterRegion.new(REGION)))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(FeedCarriage.new("1", "keepsake")))
	return rules


func _reload(rules: RunRules) -> RunRules:
	return RunRules.new(db, RunSave.from_text(RunSave.to_text(rules.state)))


func test_first_return_costs_no_room_no_passenger_and_no_hook() -> void:
	var rules := RunRules.start(db, 4)
	rules.submit(ReturnToRefuge.new())
	assert_null(rules.hunger)
	rules.submit(EnterRegion.new(REGION))
	rules.state.visitors[MOTHER].place = VisitorInstance.INSIDE
	rules.state.facts.record(FactTypes.HOOK_LOST, 1, {"stop": "stop.feira.camp"})
	for i: int in db.balance().hold_capacity:
		rules.state.cargo.append(FOOD.duplicate())
	rules.submit(ReturnToRefuge.new())
	rules.submit(ReturnToRefuge.new())
	rules = _reload(rules)
	assert_eq(rules.state.facts.count(FactTypes.HUNGER_DUE), 1)
	assert_eq(rules.meals(), ["keepsake"])
	assert_false(rules.submit(EnterRegion.new(REGION)))
	assert_false(rules.submit(FeedCarriage.new("1", "visitor:visitor.mother")))
	assert_true(rules.submit(FeedCarriage.new("1", "keepsake")))
	assert_false(rules.submit(FeedCarriage.new("1", "keepsake")))
	rules = _reload(rules)
	rules.submit(ReturnToRefuge.new())
	assert_null(rules.hunger)
	assert_true(rules.can_set_out())
	assert_has(rules.at_fire(), MOTHER)
	assert_eq(rules.state.cargo.size(), db.balance().hold_capacity)


func test_second_meal_checks_the_confirmation_and_removes_one_item() -> void:
	var rules := _first()
	rules.submit(EnterRegion.new(REGION))
	rules.state.cargo.append(FOOD.duplicate())
	rules.state.visitors[MOTHER].place = VisitorInstance.ON_STEP
	rules.submit(ReturnToRefuge.new())
	rules = _reload(rules)
	assert_false(rules.submit(FeedCarriage.new("1", "cargo:0")))
	assert_false(rules.submit(FeedCarriage.new("2", "visitor:visitor.mother", true)))
	assert_true(rules.submit(FeedCarriage.new("2", "cargo:0", true)))
	assert_true(rules.state.cargo.is_empty())
	assert_has(rules.at_fire(), MOTHER)
	assert_eq(rules.state.facts.last().args["owner"], FOOD.owner)
	assert_null(_reload(rules).hunger)


func test_an_absence_survives_the_fire_and_the_last_night() -> void:
	var rules := _first()
	rules.submit(EnterRegion.new(REGION))
	rules.state.visitors[MOTHER].place = VisitorInstance.INSIDE
	rules.submit(ReturnToRefuge.new())
	assert_true(rules.submit(FeedCarriage.new("2", "visitor:visitor.mother")))
	rules = _reload(rules)
	assert_does_not_have(rules.at_fire(), MOTHER)
	assert_false(rules.can_choose_traveller(MOTHER, VisitorInstance.ON_STEP))
	rules.submit(EnterRegion.new(REGION))
	rules.state.cargo.append(FOOD.duplicate())
	rules.submit(ReturnToRefuge.new())
	assert_false(rules.submit(SpendLastNight.new()))
	assert_false(rules.submit(FeedCarriage.new("3", "visitor:visitor.mother")))
	assert_true(rules.submit(FeedCarriage.new("3", "cargo:0")))
	assert_true(rules.submit(SpendLastNight.new()))
	assert_has(rules.morning(), [MOTHER, FactTypes.CARRIAGE_ATE])


func test_a_duplicate_or_mismatched_meal_cannot_be_loaded() -> void:
	var rules := _first()
	var data: Dictionary = str_to_var(RunSave.to_text(rules.state))
	var facts: Array = data["run"]["facts"]
	facts.append(facts[-1].duplicate(true))
	assert_null(RunSave.from_text(var_to_str(data)))
	facts.pop_back()
	facts[-1]["args"]["expedition"] = "2"
	assert_null(RunSave.from_text(var_to_str(data)))


func test_no_offer_needs_a_warning_before_the_end() -> void:
	var rules := _first()
	rules.submit(EnterRegion.new(REGION))
	rules.submit(ReturnToRefuge.new())
	assert_true(rules.meals().is_empty())
	assert_false(rules.submit(FeedCarriage.new("2", "")))
	assert_false(rules.run_ended())
	assert_true(rules.submit(FeedCarriage.new("2", "", true)))
	rules = _reload(rules)
	assert_eq(rules.ending(), FactTypes.STARVED)
	assert_false(rules.can_set_out())
	assert_null(rules.hunger)


func test_an_actual_capture_protects_the_next_meal(full: bool = use_parameters([false, true])) -> void:
	var rules := _first()
	rules.state.visitors[MOTHER].place = VisitorInstance.INSIDE
	assert_true(rules.submit(ChooseTraveller.new(MOTHER, VisitorInstance.ON_STEP)))
	assert_true(rules.submit(EnterRegion.new(REGION)))
	rules.state.pursuit.come(1)
	rules.submit(PassTime.new(1))
	assert_true(rules.submit(PointOut.new(MOTHER)))
	if full:
		for i: int in db.balance().hold_capacity:
			rules.state.cargo.append(FOOD.duplicate())
	assert_true(rules.submit(ReturnToRefuge.new()))
	rules = _reload(rules)
	assert_eq(rules.hunger.args["owner"], String(MOTHER))
	assert_does_not_have(rules.at_fire(), MOTHER)
	assert_true(rules.submit(FeedCarriage.new("2", "keepsake", true)))
	assert_eq(rules.state.cargo.size(), db.balance().hold_capacity if full else 0)
	rules.submit(EnterRegion.new(REGION))
	rules.submit(ReturnToRefuge.new())
	assert_does_not_have(rules.meals(), "keepsake")
