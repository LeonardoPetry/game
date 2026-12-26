# When someone knocks (card #94; docs/brainstorm.md, "O lugar da porta no
# jogo"): the knocks come from the world, never one after the other. Nobody
# knocks at the refuge; the run's first road always brings someone, the
# prologue's knock (card #134), and after that each road may bring one, a few
# seconds later, drawn from the door generator, likelier the further and the
# darker the expedition. Leaving someone knocking ignores
# them, and whoever was turned away does not knock again in that expedition.
extends GutTest

const SEED := 20261218
const A := &"visitor.a"
const B := &"visitor.b"
const C := &"visitor.c"


# REGRESSÃO — card #134: the first visitor stood at the door from the start, at
# the refuge, which is a safe zone (card #97).
func test_nobody_knocks_at_the_refuge_at_the_start() -> void:
	var rules := RunRules.start(_content(1.0), SEED)
	assert_eq(rules.visitor_at_door(), &"")
	for visitor: VisitorInstance in rules.state.visitors.values():
		assert_eq(visitor.place, VisitorInstance.AWAY, visitor.visitor_id)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


# The prologue's knock (card #134): the first road brings someone whatever the
# chance says, and the next ones only by chance.
func test_the_first_road_of_the_run_always_brings_someone() -> void:
	var rules := _first_expedition()
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK, "a knock at the region's gate, before any road")
	Ride.take(rules, ContentFixture.GATE_SIDE)
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	var knocker := rules.visitor_at_door()
	assert_ne(knocker, &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": knocker}), 1)
	Ride.take(rules, ContentFixture.GATE_SIDE)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK, "the second road is sure too")


# On the road itself, and not at its end (card #181): there it is all there is to do.
func test_the_first_knock_comes_on_the_road_and_the_arrival_brings_no_other() -> void:
	var rules := _long_first_road()
	rules.submit(TravelRoad.new(ContentFixture.GATE_SIDE))
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_true(rules.on_road())
	var knocker := rules.visitor_at_door()
	assert_ne(knocker, &"")
	# Answered on the road: the stop is quiet.
	rules.submit(HoldDoor.new(knocker))
	Ride.arrive(rules)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK, "a second knock with no road between them")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 1)


func test_whoever_knocks_as_the_carriage_arrives_goes_on_knocking() -> void:
	var rules := _long_first_road()
	rules.submit(TravelRoad.new(ContentFixture.GATE_SIDE))
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	var knocker := rules.visitor_at_door()
	Ride.arrive(rules)
	assert_eq(rules.visitor_at_door(), knocker)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED), 0)


# The first knock is as sure as before for a run saved halfway through its first road when
# the arrival still drew it (card #181).
func test_a_run_saved_on_its_first_road_before_still_gets_the_first_knock() -> void:
	var rules := _long_first_road()
	rules.submit(TravelRoad.new(ContentFixture.GATE_SIDE))
	rules.state.next_knock = RunState.NO_KNOCK
	Ride.arrive(rules)
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)


# The siege holds the door: a knock on the way would leave someone at it.
func test_the_road_to_the_siege_brings_no_first_knock() -> void:
	var rules := RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	rules.submit(TravelRoad.new(&"road.feira.gate_mask_theater"))
	assert_true(rules.on_road())
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)


# On the road that leads to who brings the page, the arrival has its own knock: one on the
# way, with nothing to offer, would take its place.
func test_the_road_to_who_brings_the_page_brings_no_first_knock() -> void:
	var rules := RunRules.start(OldRing.content(), 4)
	rules.submit(EnterRegion.new(&"region.feira"))
	rules.state.regions[&"region.feira"].siege_stop = &""
	rules.submit(TravelRoad.new(&"road.feira.gate_camp"))
	assert_true(rules.on_road())
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)


# Only the first knock is answered with the carriage riding (card #181): whoever gets on
# there is not lost, nor does harm, on the end of the same road.
func test_whoever_boards_on_the_first_road_is_safe_until_the_next() -> void:
	for place: StringName in [VisitorInstance.ON_STEP, VisitorInstance.INSIDE]:
		var rules := _long_first_road()
		var balance := rules._content.balance()
		balance.step_loss_chance = 1.0
		balance.step_loss_most = 1.0
		balance.mischief_chance = 1.0
		balance.knock_chance = 0.0
		balance.knock_chance_most = 0.0
		rules.submit(TravelRoad.new(ContentFixture.GATE_SIDE))
		rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
		var guest := rules.visitor_at_door()
		rules.state.visitors[guest].nature = VisitorInstance.IMPOSTOR
		assert_true(rules.submit(LetClimb.new(guest) if place == VisitorInstance.ON_STEP else OpenDoor.new(guest)))
		var harms := func() -> int: return rules.state.facts.count(FactTypes.VISITOR_FLED) + rules.state.facts.count(FactTypes.OIL_TAKEN) + rules.state.facts.count(FactTypes.LANTERN_SNUFFED)
		Ride.arrive(rules)
		assert_eq(harms.call(), 0, "%s: harmed on the road they got on" % place)
		Ride.take(rules, ContentFixture.GATE_SIDE)
		assert_eq(harms.call(), 1, "%s: nothing to compare with" % place)


# Not always the first in id order, as at the refuge's door before #134.
func test_who_knocks_first_is_drawn_among_all() -> void:
	var knockers: Dictionary[StringName, bool] = {}
	for offset: int in 20:
		var rules := RunRules.start(_content(0.0), SEED + offset)
		rules.submit(EnterRegion.new(ContentFixture.REGION))
		Ride.take(rules, ContentFixture.GATE_SIDE)
		rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
		knockers[rules.visitor_at_door()] = true
	assert_eq(knockers.size(), 3, str(knockers.keys()))


# Driven on before the knock came, nobody has knocked yet: the next road brings it.
func test_a_first_knock_left_on_the_road_comes_on_the_next_one() -> void:
	var rules := _first_expedition()
	Ride.take(rules, ContentFixture.GATE_SIDE)
	Ride.take(rules, ContentFixture.GATE_SIDE)
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(ReturnToRefuge.new())
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_SIDE)
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)


func test_a_road_may_bring_a_knock_after_a_delay() -> void:
	var rules := _out_on_the_map(1.0)
	var balance := rules._content.balance()
	assert_eq(rules.visitor_at_door(), &"", "the knock comes later, not on arrival")
	var due := rules.state.next_knock
	var now := rules.state.time_of_day
	assert_between(due - now, roundi(balance.knock_delay_least * PassTime.STEPS_PER_SECOND), roundi(balance.knock_delay_most * PassTime.STEPS_PER_SECOND))
	rules.submit(PassTime.new(due - now - 1))
	assert_eq(rules.visitor_at_door(), &"")
	rules.submit(PassTime.new(1))
	var knocker := rules.visitor_at_door()
	assert_has([B, C], knocker)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED, {"visitor": knocker}), 1)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)


func test_no_road_no_knock() -> void:
	var rules := _out_on_the_map(0.0)
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


func test_no_two_knocks_without_a_road() -> void:
	var rules := _out_on_the_map(1.0)
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	rules.submit(OpenDoor.new(rules.visitor_at_door()))
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 1)


func test_travelling_cancels_a_pending_knock() -> void:
	var rules := _out_on_the_map(1.0)
	rules._content.balance().knock_chance = 0.0
	rules._content.balance().knock_chance_per_strain = 0.0
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


func test_returning_cancels_a_pending_knock() -> void:
	var rules := _out_on_the_map(1.0)
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_ne(rules.state.next_knock, RunState.NO_KNOCK)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.state.next_knock, RunState.NO_KNOCK)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")


# Driving off is pretending nobody knocked: the visitor is left behind.
func test_leaving_someone_knocking_ignores_them() -> void:
	var rules := ContentFixture.start_at_the_door(_content(0.0), SEED)
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_eq(rules.state.visitors[A].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": A}), 1)
	rules.state.visitors[B].knock_again()
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_eq(rules.state.visitors[B].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": B}), 1)
	rules.state.visitors[C].knock_again()
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED, {"visitor": C}), 1)


# Turned away (held, ignored or gone out of patience) in this expedition, a
# visitor knocks again only in a later one.
func test_who_was_refused_does_not_knock_again_this_expedition() -> void:
	var rules := ContentFixture.start_at_the_door(_two_visitors(), SEED)
	rules.submit(OpenDoor.new(A))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), B)
	rules.submit(IgnoreVisitor.new(B))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"", "B was turned away in this expedition")
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), B, "a later expedition brings them back")


# Sent off with oil at the door (card #89), a visitor is turned away like one
# refused: they knock again only in a later expedition.
func test_who_took_the_oil_does_not_knock_again_this_expedition() -> void:
	var gift := ContentFixture.choice(&"choice.b.oil", null, ChoiceDef.NEUTRAL, ChoiceDef.GIVE_OIL, 0)
	gift.oil = 1
	var b := ContentFixture.visitor(B, 0.0)
	b.greeting = ContentFixture.line(["line.b.greeting"], [gift])
	var defs := ContentFixture.region()
	defs.append_array([ContentFixture.visitor(A, 0.0), b])
	defs.append_array(ContentFixture.door())
	var content := ContentFixture.db(defs)
	content.balance().knock_chance = 1.0
	var rules := ContentFixture.start_at_the_door(content, SEED)
	rules.submit(OpenDoor.new(A))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), B)
	assert_true(rules.submit(Choose.new(B, &"choice.b.oil")))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"", "B came back for more oil in this expedition")


# With nobody left to knock, a due knock falls on no one.
func test_a_knock_with_nobody_to_come_brings_no_one() -> void:
	var rules := ContentFixture.start_at_the_door(_two_visitors(), SEED)
	rules.submit(OpenDoor.new(A))
	rules.state.visitors[B].place = VisitorInstance.INSIDE
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 0)


func test_strain_and_dark_raise_the_chance() -> void:
	var content := _content(0.2)
	var balance := content.balance()
	balance.knock_chance_per_strain = 0.1
	balance.knock_chance_most = 0.9
	content.region(ContentFixture.REGION).dark_knock_factor = 1.5
	var rules := ContentFixture.start_at_the_door(content, SEED)
	assert_almost_eq(rules.knock_chance(), 0.2, 0.0001)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	# One lit road of length 1 strains by strain_per_length (2).
	assert_almost_eq(rules.knock_chance(), 0.4, 0.0001)
	rules.state.oil = 0
	assert_false(rules.lantern_burns())
	assert_almost_eq(rules.knock_chance(), 0.6, 0.0001)
	balance.knock_chance = 0.85
	assert_almost_eq(rules.knock_chance(), 1.0, 0.0001, "capped at most, then the dark, never past certain")


func test_the_next_day_brings_no_knock() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	rules.submit(HoldDoor.new(A))
	rules.submit(StartNextDay.new())
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.visitors[A].place, VisitorInstance.AWAY)


func test_the_same_seed_knocks_the_same() -> void:
	var first := _out_on_the_map(0.5)
	var second := _out_on_the_map(0.5)
	assert_eq(first.state.next_knock, second.state.next_knock)
	assert_eq(first.state.rngs.to_dict(), second.state.rngs.to_dict())


# One generator per system (docs/arquitetura.md, section 6): when someone knocks
# moves only the door's.
func test_the_knock_draws_only_from_the_door_generator() -> void:
	var drawn: Array[Dictionary] = []
	for chance: float in [0.0, 1.0]:
		var rules := _out_on_the_map(chance)
		var rngs := rules.state.rngs.to_dict()
		rngs.erase(String(RunRngs.DOOR))
		drawn.append(rngs)
	assert_eq(drawn[0], drawn[1])


# REGRESSÃO — revisão do #94: a batida de uma estrada caía sobre quem já
# estava à porta (trazido pela corda, por exemplo), e dois batiam ao mesmo tempo.
func test_a_knock_finds_the_door_taken_and_brings_no_one() -> void:
	var rules := _out_on_the_map(1.0)
	rules.state.visitors[B].knock_again()
	rules.submit(PassTime.new(rules.state.next_knock - rules.state.time_of_day))
	assert_eq(rules.visitor_at_door(), B)
	assert_eq(rules.state.visitors[C].place, VisitorInstance.AWAY)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 0)


# REGRESSÃO — revisão do #94: entrar na região ignorava quem batia antes de
# gravar region_entered, então essa recusa caía fora da expedição e a pessoa
# voltava a bater na primeira estrada.
func test_whoever_the_carriage_drove_off_from_stays_away_that_expedition() -> void:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.visitor(A, 0.0))
	defs.append_array(ContentFixture.door())
	var content := ContentFixture.db(defs)
	content.balance().knock_chance = 1.0
	var rules := ContentFixture.start_at_the_door(content, SEED)
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	Ride.take(rules, ContentFixture.GATE_NEAR)
	rules.submit(PassTime.new(100000))
	assert_eq(rules.visitor_at_door(), &"")
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_KNOCKED), 0)


# REGRESSÃO — revisão do #94: voltar ao refúgio estando nele ignorava quem
# batia, embora a carruagem não fosse a lugar nenhum.
func test_returning_while_at_the_refuge_leaves_nobody_behind() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	assert_true(rules.submit(ReturnToRefuge.new()))
	assert_eq(rules.visitor_at_door(), A)
	assert_eq(rules.state.facts.count(FactTypes.VISITOR_IGNORED), 0)


# REGRESSÃO — revisão do #94: a lotação contava todo mundo que já tinha
# entrado na run, e depois de dois a porta só podia recusar. Quem volta ao
# refúgio fica nele, até a fogueira (fatia 3) escolher quem viaja.
func test_the_room_counts_only_who_boarded_since_the_refuge() -> void:
	var rules := Knocks.everyone(ContentFixture.start_at_the_door(_content(), SEED))
	rules._content.balance().inside_room = 1
	rules.submit(OpenDoor.new(A))
	assert_false(rules.has_room(VisitorInstance.INSIDE))
	assert_false(rules.submit(OpenDoor.new(B)))
	rules.submit(EnterRegion.new(ContentFixture.REGION))
	rules.submit(ReturnToRefuge.new())
	assert_true(rules.has_room(VisitorInstance.INSIDE))
	rules.state.visitors[B].knock_again()
	assert_true(rules.submit(OpenDoor.new(B)))


# REGRESSÃO — revisão do #94: o dia novo deixou de começar um encontro novo
# para quem continuava batendo, e a insistência e a fresta de ontem valiam hoje.
# Quem estava longe segue longe: o dia não traz ninguém.
func test_a_new_day_starts_a_new_encounter_for_whoever_still_knocks() -> void:
	var rules := ContentFixture.start_at_the_door(_content(), SEED)
	rules.submit(Investigate.new(A, ContentFixture.ASK))
	assert_eq(rules.state.visitors[A].actions_taken, 1)
	rules.state.visitors[C].knock_again()
	rules.submit(LetClimb.new(C))
	rules.submit(StartNextDay.new())
	assert_eq(rules.state.visitors[A].place, VisitorInstance.OUTSIDE)
	assert_eq(rules.state.visitors[A].actions_taken, 0)
	assert_eq(rules.state.visitors[B].place, VisitorInstance.AWAY)
	assert_eq(rules.state.visitors[C].place, VisitorInstance.ON_STEP, "whoever climbed knocked again")


# In the region with nobody met yet, and no chance of a knock.
func _first_expedition() -> RunRules:
	var rules := RunRules.start(_content(0.0), SEED)
	rules._content.balance().knock_chance_per_strain = 0.0
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	return rules


# Out on the map after one road, with A let in at the door before it.
func _out_on_the_map(chance: float) -> RunRules:
	var rules := ContentFixture.start_at_the_door(_content(chance), SEED)
	rules.submit(OpenDoor.new(A))
	assert_true(rules.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(rules, ContentFixture.GATE_NEAR))
	return rules


func _content(chance: float = 0.4) -> ContentDB:
	var defs := ContentFixture.region()
	defs.append_array([ContentFixture.visitor(A, 0.0), ContentFixture.visitor(B, 0.0), ContentFixture.visitor(C, 0.0)])
	defs.append_array(ContentFixture.door())
	var content := ContentFixture.db(defs)
	content.balance().knock_chance = chance
	content.balance().knock_chance_per_strain = 0.0 if chance in [0.0, 1.0] else content.balance().knock_chance_per_strain
	return content


func _two_visitors() -> ContentDB:
	var defs := ContentFixture.region()
	defs.append_array([ContentFixture.visitor(A, 0.0), ContentFixture.visitor(B, 0.0)])
	defs.append_array(ContentFixture.door())
	var content := ContentFixture.db(defs)
	content.balance().knock_chance = 1.0
	return content


# What the carriage creaks before (card #203).
func test_it_tells_how_long_until_someone_knocks() -> void:
	var rules := RunRules.start(ContentDB.load_dir(), 7)
	assert_true(rules.submit(EnterRegion.new(&"region.feira")))
	var state := rules.state
	state.next_knock = RunState.NO_KNOCK
	assert_eq(rules.seconds_to_knock(), INF)
	state.next_knock = state.time_of_day + 5 * PassTime.STEPS_PER_SECOND
	assert_almost_eq(rules.seconds_to_knock(), 5.0, 0.01)
	state.time_of_day = state.next_knock + 3
	assert_eq(rules.seconds_to_knock(), 0.0)
	state.visitors.values()[0].place = VisitorInstance.OUTSIDE
	assert_eq(rules.seconds_to_knock(), INF, "someone is there already")
	for visitor: VisitorInstance in state.visitors.values():
		visitor.place = VisitorInstance.LOST
	assert_eq(rules.seconds_to_knock(), INF, "nobody is left to come")


func test_one_ignored_who_waits_is_on_the_way_too() -> void:
	var rules := RunRules.start(ContentDB.load_dir(), 7)
	assert_true(rules.submit(EnterRegion.new(&"region.feira")))
	var state := rules.state
	state.next_knock = RunState.NO_KNOCK
	state.ignored = state.visitors.keys()[0]
	state.ignored_due = state.time_of_day + 4 * PassTime.STEPS_PER_SECOND
	state.ignored_plan = RunState.IGNORED_WINDOW
	assert_eq(rules.seconds_to_knock(), INF, "a face at the window is no knock")
	state.ignored_plan = RunState.IGNORED_WAIT
	assert_almost_eq(rules.seconds_to_knock(), 4.0, 0.01)
	state.visitors[state.ignored].place = VisitorInstance.LOST
	assert_eq(rules.seconds_to_knock(), INF)


# At the gate with nobody come yet, and a road longer than any knock takes.
func _long_first_road() -> RunRules:
	var rules := _first_expedition()
	rules._content.road(ContentFixture.GATE_SIDE).seconds = 60
	# A knock drawn at the arrival too would always come.
	rules._content.balance().knock_chance = 1.0
	rules._content.balance().knock_chance_most = 1.0
	return rules
