# The first expedition from the refuge to the second setting out (card #181; docs/run.md,
# section 6; PR 11 of docs/roteiro-claude.md), on the game's own map and by the commands the
# player sends: by both ways, with a passenger and without one, and saved and loaded at the
# places where the roteiro asks. What it holds is the lesson: the knock comes, neither way
# punishes, the page can be had, he follows and takes nobody, and the carriage eats.
# Left out on purpose: the light and the help (tests/game/test_stuck_help.gd), and whether
# a new player understands it, which only a person tells.
extends GutTest

const FEIRA := &"region.feira"
const WAYS: Array[Array] = [
	[&"road.feira.to_wreck", &"road.feira.wreck_camp"],
	[&"road.feira.to_people", &"road.feira.people_camp"],
]
const PAGE := &"find.page"
const SEEDS: Array[int] = [3, 11, 20261226]


func test_the_first_expedition_teaches_and_takes_nobody() -> void:
	for run_seed: int in SEEDS:
		for way: Array in WAYS:
			for with_passenger: bool in [true, false]:
				_play(run_seed, way, with_passenger)


func _play(run_seed: int, way: Array, with_passenger: bool) -> void:
	var told := "%d, %s, passenger %s" % [run_seed, way[0], with_passenger]
	var rules := RunRules.start(ContentDB.load_dir(), run_seed)
	assert_true(rules.submit(EnterRegion.new(FEIRA)))
	# Saved on the road, before anyone knocks: the first knock is still to come.
	assert_true(rules.submit(TravelRoad.new(way[0])))
	rules = _reloaded(rules)
	assert_true(rules.on_road(), told)
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_true(rules.on_road(), "%s: the first knock waits for the stop" % told)
	var first := rules.visitor_at_door()
	assert_ne(first, &"", "%s: nobody knocks on the first road" % told)
	# Left knocking until the stop, they are still there, the same one and alone.
	Ride.arrive(rules)
	assert_eq(rules.visitor_at_door(), first, "%s: the arrival wiped the visit" % told)
	assert_eq(rules.visitor_beside(), &"", told)
	assert_true(rules.submit(IgnoreVisitor.new(first)))

	assert_true(Ride.take(rules, way[1]))
	while rules.visitor_at_door() == &"" and rules.state.next_knock != RunState.NO_KNOCK:
		rules.submit(PassTime.new(maxi(1, rules.state.next_knock - rules.state.time_of_day)))
	var bearer := rules.visitor_at_door()
	assert_ne(bearer, &"", "%s: nobody brings the page" % told)
	assert_not_null(rules.offered_prop(bearer), told)
	# Saved with the offer open.
	rules = _reloaded(rules)
	assert_not_null(rules.offered_prop(bearer), "%s: the offer is lost in the save" % told)
	if with_passenger:
		assert_true(rules.submit(OpenDoor.new(bearer)))
	else:
		assert_true(rules.submit(IgnoreVisitor.new(bearer)))
		assert_true(rules.submit(PullHook.new(PAGE, 1.0)), "%s: the page turned away is out of reach" % told)
		if rules.held_by() != &"":
			assert_true(rules.submit(WindIn.new()))
	assert_true(rules.has_show_piece(&"page"), told)

	assert_true(rules.submit(TravelRoad.new(rules.way_by(true))))
	# As long at the gate as he would take to get there twice over.
	Ride.arrive(rules)
	rules.submit(PassTime.new(roundi(rules._content.balance().pursuit_start_seconds * 4.0) * PassTime.STEPS_PER_SECOND))
	assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_APPEARED), 1, "%s: he is not seen on the way back" % told)
	assert_eq(rules.state.facts.count(FactTypes.RINGMASTER_REACHED), 0, "%s: he reached the carriage in the first lesson" % told)
	for lost: StringName in [FactTypes.RINGMASTER_TOOK, FactTypes.SIEGE_BEGAN, FactTypes.RUN_ENDED]:
		assert_eq(rules.state.facts.count(lost), 0, "%s: %s" % [told, lost])

	assert_true(rules.submit(ReturnToRefuge.new()), told)
	assert_not_null(rules.hunger, "%s: the carriage asks for nothing" % told)
	assert_true(rules.submit(FeedCarriage.new("1", "keepsake")), told)
	# Saved after the meal: it is not asked again, and the page is on the playbill.
	rules = _reloaded(rules)
	assert_null(rules.hunger, "%s: the meal is asked twice" % told)
	assert_eq(rules.state.facts.count(FactTypes.CARRIAGE_ATE), 1, told)
	assert_true(rules.has_show_piece(&"page"), "%s: the page is gone" % told)
	assert_true(rules.can_set_out(), told)
	assert_true(rules.submit(EnterRegion.new(FEIRA)), "%s: no second setting out" % told)


func _reloaded(rules: RunRules) -> RunRules:
	return RunRules.new(ContentDB.load_dir(), RunSave.from_text(RunSave.to_text(rules.state)))
