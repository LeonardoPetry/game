# Patience that falls with time (card #91; docs/brainstorm.md, "A paciência por
# tempo"): the visitor at the door wears a fraction of a point for each step of
# waiting, at the pace of their temperament, and sighs now and then. Away from
# the door's post the time never takes the patience below what the actions of N
# still need, so N holds from anywhere in the cabin; at the door's post it may
# end the encounter.
# The fixture's numbers: patience 5 at 10 s a point (100 steps); the door of
# ContentFixture.door() asks for 1 and raises the lantern for 2; N is 1, and the
# balance keeps its defaults: 6 s of door a action (60 steps) and a sigh every
# quarter point (25 steps). The worst tell to show alone is the eyes, by the
# lantern: 2 points, 60 steps of door before it and 60 more to answer, so away
# from the door the time wears at most 500 - 320 - 1 = 179 steps.
extends GutTest

const SEED := 20261218
const KNOCKER := &"visitor.knocker"
const SECOND := &"visitor.second"
const ASK := ContentFixture.ASK
const LANTERN := ContentFixture.LANTERN
const EYE_SHINE := ContentFixture.EYE_SHINE
const MOST_AWAY := 179


func test_time_at_the_door_wears_the_visitor_at_its_pace() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(40))
	assert_eq(_worn(rules), 40)
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_UNEASY, "0.4 of a point is a first sign")


# Bem menos que uma ação (#85): the mood reads the time with the actions, so a
# long wait at the door makes the visitor impatient, then at the limit.
func test_the_mood_counts_the_time_with_the_actions() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(PassTime.new(100))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_IMPATIENT, "2 of 5 points")
	rules.submit(PassTime.new(175))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_AT_LIMIT, "3.75 of 5 points")


# REGRESSÃO — card #113: the warning before the last action counts the time worn
# too, as every visitor of the Feira wears it. Two questions leave 3 of 5 points
# and the next costs 2, so the point the time takes makes it the last, at 60%,
# far from the 75% of the balance.
func test_the_time_worn_brings_the_warning_before_the_last_action() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(PassTime.new(99))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_IMPATIENT, "warned with an action to spare")
	rules.submit(PassTime.new(1))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_AT_LIMIT, "no warning")
	rules.submit(Investigate.new(KNOCKER, ASK))
	assert_eq(rules.encounter_end(KNOCKER), FactTypes.VISITOR_LEFT, "the warning was false")


func test_a_human_tired_of_waiting_at_the_door_goes_away() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(499))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)
	rules.submit(PassTime.new(1))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_LEFT, {"visitor": KNOCKER}), 1)


func test_an_impostor_tired_of_waiting_at_the_door_forces_it() -> void:
	var rules := _rules(1.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(500))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.INSIDE)
	assert_eq(rules.state.facts.count(FactTypes.DOOR_FORCED, {"visitor": KNOCKER}), 1)


# The lesson "registro novo no meio de uma sequência": the screen keeps in view
# the visitor an action sent away, walking back from the leaving to the action.
# Sent away by the time, nobody was answered by an action, however recent.
func test_time_sending_a_visitor_away_is_not_blamed_on_the_last_action() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(PassTime.new(400))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.WAITED_OUT, {"visitor": KNOCKER}), 1)
	assert_eq(rules.action_that_sent_away(KNOCKER), &"")
	assert_eq(rules.choice_that_sent_away(KNOCKER), &"")


func test_away_from_the_door_the_time_leaves_what_the_actions_of_n_need() -> void:
	var rules := _rules(1.0)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)
	assert_eq(_worn(rules), MOST_AWAY)
	# The worst case, played at the door: its 6 s, then the lantern.
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(60))
	rules.submit(Investigate.new(KNOCKER, LANTERN))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE, "the reserve ran short")
	assert_has(rules.seen_tells(KNOCKER), EYE_SHINE)
	# REGRESSÃO — achado 2 da revisão do #91: o piso deixava 0,1 s depois do
	# último sinal, e o visitante saía antes de o jogador responder.
	rules.submit(PassTime.new(60))
	assert_true(rules.submit(HoldDoor.new(KNOCKER)), "no time was left to answer")


# REGRESSÃO — achado 1 da revisão do #91: a reserva cobrava as ações de N como
# as primeiras do encontro. Depois de uma pergunta, a insistência de cada ação
# (free_actions 0 aqui) passava do que o piso guardou, e o impostor forçava a
# porta ao mostrar o sinal. The lantern after a question costs 2 + 2 points.
func test_the_floor_prices_the_rest_of_n_after_the_actions_taken() -> void:
	var visitor := _visitor(KNOCKER, 1.0)
	visitor.patience = 10
	var content := ContentFixture.db([visitor])
	content.balance().free_actions = 0
	var rules := ContentFixture.start_at_the_door(content, SEED)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(LeavePost.new())
	rules.submit(PassTime.new(100000))
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(60))
	rules.submit(Investigate.new(KNOCKER, LANTERN))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE, "the lantern came as the door was forced")
	rules.submit(PassTime.new(60))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE, "no time was left to answer")


# REGRESSÃO — achado 3 da revisão do #91: quem esgotou a paciência volta (numa
# expedição seguinte, desde o #94) e espera uma resposta, como antes do #91; o tempo o mandava embora
# no primeiro passo na porta, sem ter gasto nada.
func test_a_human_who_ran_out_comes_back_and_waits_for_an_answer() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(500))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.AWAY)
	Knocks.again(rules)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(100))
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.facts.count(FactTypes.WAITED_OUT, {"visitor": KNOCKER}), 1)
	assert_true(rules.submit(OpenDoor.new(KNOCKER)))


# REGRESSÃO — achado 4 da revisão do #91: um passo de espera já deixava o
# visitante inquieto, e o tempo pesava no humor como uma ação. Calm lasts until
# the first sigh.
func test_a_visitor_stays_calm_until_the_first_sigh() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(24))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_CALM)
	rules.submit(PassTime.new(1))
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_UNEASY)


# The periscope and the lantern are fetched away from the door (#88): leaving
# the door's post in the middle of the encounter brings the floor back, counted
# from the patience the actions already took.
func test_leaving_the_door_in_the_middle_of_an_encounter_brings_the_floor_back() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, ASK))
	rules.submit(LeavePost.new())
	rules.submit(PassTime.new(100000))
	assert_eq(_worn(rules), MOST_AWAY - 100)
	assert_eq(rules.state.visitors[KNOCKER].place, VisitorInstance.OUTSIDE)


# The floor stops the time; it never gives back what the door already wore.
func test_the_floor_never_gives_patience_back() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(300))
	rules.submit(LeavePost.new())
	rules.submit(PassTime.new(100))
	assert_eq(_worn(rules), 300)


# The sore point doubles the lantern, so the reserve of the worst tell is 4
# points and 120 steps of door: of 6 points, away from the door this visitor
# bears less than one.
func test_the_floor_reserves_the_sore_point_at_its_price() -> void:
	var visitor := _visitor(KNOCKER, 0.0)
	visitor.patience = 6
	var content := ContentFixture.db([visitor])
	visitor.sore_point = content.investigation(LANTERN)
	var rules := ContentFixture.start_at_the_door(content, SEED)
	rules.submit(PassTime.new(100000))
	assert_eq(_worn(rules), 600 - 520 - 1)


# The balance's numbers, not constants: a sigh every half point, and 3 s of door
# before the action and to answer, so the floor is 500 - (200 + 30 + 30) - 1.
func test_the_sighs_and_the_floor_follow_the_balance() -> void:
	var content := ContentFixture.db([_visitor(KNOCKER, 0.0)])
	content.balance().sigh_every = 0.5
	content.balance().door_seconds_per_action = 3.0
	var rules := ContentFixture.start_at_the_door(content, SEED)
	rules.submit(PassTime.new(100000))
	assert_eq(_worn(rules), 239)
	assert_eq(rules.visitor_sighs(KNOCKER), 4)


# A catalog without a balance has no door rules (visitor_mood): the time wears
# nobody, and nothing breaks.
func test_without_a_balance_the_time_wears_nobody() -> void:
	var content := ContentFixture.db([_visitor(KNOCKER, 0.0)])
	var rules := RunRules.new(ContentDB.from_defs([_visitor(KNOCKER, 0.0)], Translation.new()), ContentFixture.start_at_the_door(content, SEED).state)
	rules.submit(PassTime.new(1000))
	assert_eq(_worn(rules), 0)


# The floor and the sighs are the same for a human and an impostor: one that
# waited differently would give its nature away.
func test_time_wears_a_human_and_an_impostor_alike() -> void:
	var human := _rules(0.0)
	var impostor := _rules(1.0)
	for rules: RunRules in [human, impostor]:
		rules.submit(PassTime.new(150))
		rules.submit(EnterPost.new(RunState.POST_DOOR))
		rules.submit(PassTime.new(130))
	assert_eq(_worn(human), _worn(impostor))
	assert_eq(human.visitor_sighs(KNOCKER), impostor.visitor_sighs(KNOCKER))


func test_a_visitor_sighs_every_quarter_of_a_point_worn() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(24))
	assert_eq(rules.visitor_sighs(KNOCKER), 0)
	rules.submit(PassTime.new(1))
	assert_eq(rules.visitor_sighs(KNOCKER), 1)
	rules.submit(PassTime.new(50))
	assert_eq(rules.visitor_sighs(KNOCKER), 3)


# Time passes ten times a second and every screen repaints on state_changed:
# only a step that brings a sigh, a new mood or a departure asks for it.
func test_the_screens_repaint_on_a_sigh_and_not_on_every_step() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	watch_signals(rules)
	rules.submit(PassTime.new(24))
	assert_signal_not_emitted(rules, "state_changed")
	rules.submit(PassTime.new(1))
	assert_signal_emitted(rules, "state_changed")


func test_only_the_visitor_at_the_door_wears() -> void:
	var rules := _two_visitors()
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(100))
	assert_eq(rules.visitor_at_door(), KNOCKER)
	assert_eq(_worn(rules, SECOND), 0)


# When the time sends one visitor away in the middle of a step, the rest of the
# step falls on whoever knocks next, so a long step wears the same as many
# short ones: at any frame rate.
func test_a_long_step_wears_the_same_as_many_short_ones() -> void:
	var long := _two_visitors()
	var short := _two_visitors()
	for rules: RunRules in [long, short]:
		rules.submit(EnterPost.new(RunState.POST_DOOR))
	long.submit(PassTime.new(730))
	for i: int in 730:
		short.submit(PassTime.new(1))
	assert_eq(long.state.to_dict(), short.state.to_dict())
	assert_eq(_worn(long, SECOND), 230)


# A visitor whose definition gives no pace (the test fixtures, a catalog from
# before #91) bears the time as before: only actions cost.
func test_a_visitor_without_a_pace_never_wears() -> void:
	var rules := ContentFixture.start_at_the_door(ContentFixture.db([ContentFixture.visitor(KNOCKER, 0.0)]), SEED)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(100000))
	assert_eq(_worn(rules), 0)
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_CALM)
	assert_eq(rules.visitor_sighs(KNOCKER), 0)


# The patience worn stays worn, like the patience spent: holding the door and
# knocking again must not buy a fresh visitor.
func test_the_time_worn_stays_worn_in_a_new_encounter() -> void:
	var rules := _rules(0.0)
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(PassTime.new(120))
	rules.submit(HoldDoor.new(KNOCKER))
	Knocks.again(rules)
	assert_eq(_worn(rules), 120)
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_UNEASY)


func _rules(impostor_chance: float) -> RunRules:
	return ContentFixture.start_at_the_door(ContentFixture.db([_visitor(KNOCKER, impostor_chance)]), SEED)


# Both knocking: since card #94 only the first knocks at the start.
func _two_visitors() -> RunRules:
	return Knocks.everyone(ContentFixture.start_at_the_door(ContentFixture.db([_visitor(KNOCKER, 0.0), _visitor(SECOND, 0.0)]), SEED))


func _visitor(id: StringName, impostor_chance: float) -> VisitorDef:
	var visitor := ContentFixture.visitor(id, impostor_chance)
	visitor.seconds_per_patience = 10.0
	return visitor


func _worn(rules: RunRules, id: StringName = KNOCKER) -> int:
	return rules.state.visitors[id].worn_steps
