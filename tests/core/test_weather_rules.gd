# The weather in the core (card #90; docs/brainstorm.md, "O relâmpago vira
# clima"): each day draws dry, rain or storm from the weather generator, and when
# each lightning falls. The lightning falls on its own as time passes, never
# because the player asked, and the same way for a human and an impostor. It
# shows what the player is looking at: the visitor at the door, from the gap or
# the periscope, and the tells of the weather never count for N.
extends GutTest

const SEED := 20261218
const KNOCKER := &"visitor.knocker"
const DOOR_GAP := &"investigation.door_gap"
const NO_SHADOW := &"tell.no_shadow_in_lightning"
const RAIN_DOES_NOT_WET := &"tell.rain_does_not_wet"


func test_a_new_run_draws_the_weather_of_its_first_day() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	assert_has(RunState.WEATHERS, rules.state.weather)
	assert_gt(rules.state.next_lightning, 0, "the first lightning falls after the day begins")


func test_the_same_seed_brings_the_same_weather_and_lightning() -> void:
	var first := ContentFixture.start_at_the_door(_db(), SEED)
	var second := ContentFixture.start_at_the_door(_db(), SEED)
	assert_eq(first.state.weather, second.state.weather)
	assert_eq(first.state.next_lightning, second.state.next_lightning)


# Section 6: a new draw in one system never shifts the others.
func test_the_weather_draws_from_its_own_generator() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	var fresh := RunRngs.from_seed(SEED)
	assert_ne(rules.state.rngs.to_dict()[String(RunRngs.WEATHER)], fresh.to_dict()[String(RunRngs.WEATHER)])
	for system: StringName in [RunRngs.WORLD, RunRngs.DOOR, RunRngs.HOOK]:
		assert_eq(rules.state.rngs.to_dict()[String(system)], fresh.to_dict()[String(system)], "%s moved" % system)


func test_the_chances_of_the_balance_choose_the_weather() -> void:
	assert_eq(ContentFixture.start_at_the_door(_db(1.0, 0.0), SEED).state.weather, RunState.WEATHER_DRY)
	assert_eq(ContentFixture.start_at_the_door(_db(0.0, 1.0), SEED).state.weather, RunState.WEATHER_RAIN)
	assert_eq(ContentFixture.start_at_the_door(_db(0.0, 0.0), SEED).state.weather, RunState.WEATHER_STORM)


# The rule decides nothing at the door by the nature (docs/brainstorm.md, "A
# espera"): no lightning comes sooner or later for an impostor.
func test_the_weather_and_its_lightning_are_the_same_for_a_human_and_an_impostor() -> void:
	var human := ContentFixture.start_at_the_door(_db(0.0, 0.0, 0.0), SEED)
	var impostor := ContentFixture.start_at_the_door(_db(0.0, 0.0, 1.0), SEED)
	assert_eq(human.state.visitors[KNOCKER].nature, VisitorInstance.HUMAN)
	assert_eq(impostor.state.visitors[KNOCKER].nature, VisitorInstance.IMPOSTOR)
	for rules: RunRules in [human, impostor]:
		rules.submit(PassTime.new(3000))
	assert_eq(_strikes(human).map(func(fact: Fact) -> Dictionary: return fact.to_dict()), _strikes(impostor).map(func(fact: Fact) -> Dictionary: return fact.to_dict()))
	assert_gt(_strikes(human).size(), 1)


func test_no_lightning_falls_before_its_time() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	rules.submit(PassTime.new(rules.state.next_lightning - 1))
	assert_eq(_strikes(rules).size(), 0)
	rules.submit(PassTime.new(1))
	assert_eq(_strikes(rules).size(), 1)


func test_after_a_lightning_the_next_one_is_drawn_later() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	var first := rules.state.next_lightning
	rules.submit(PassTime.new(first))
	assert_gt(rules.state.next_lightning, first)


# Each gap lies between half the weather's average and half again of it, so a
# storm flashes often and a dry day seldom.
func test_the_weather_sets_how_often_lightning_falls() -> void:
	var every := {RunState.WEATHER_DRY: 120.0, RunState.WEATHER_RAIN: 40.0, RunState.WEATHER_STORM: 15.0}
	var chances := {RunState.WEATHER_DRY: [1.0, 0.0], RunState.WEATHER_RAIN: [0.0, 1.0], RunState.WEATHER_STORM: [0.0, 0.0]}
	for weather: StringName in every:
		var rules := ContentFixture.start_at_the_door(_db(chances[weather][0], chances[weather][1]), SEED)
		var steps := float(every[weather]) * PassTime.STEPS_PER_SECOND
		var last := 0
		for i: int in 20:
			var at := rules.state.next_lightning
			assert_between(float(at - last), steps * 0.5, steps * 1.5, "%s, gap %d" % [weather, i])
			rules.submit(PassTime.new(at - rules.state.time_of_day))
			last = at


func test_a_weather_with_no_lightning_never_flashes() -> void:
	var db := _db(1.0, 0.0)
	db.balance().lightning_every_dry = 0.0
	var rules := ContentFixture.start_at_the_door(db, SEED)
	assert_eq(rules.state.next_lightning, RunState.NO_LIGHTNING)
	rules.submit(PassTime.new(100000))
	assert_eq(_strikes(rules).size(), 0)


# Steps are whole, so the same time brings the same lightning in one long step
# or in many short ones: at any frame rate.
func test_the_lightning_falls_the_same_whatever_the_frame_rate() -> void:
	var once := ContentFixture.start_at_the_door(_db(), SEED)
	var often := ContentFixture.start_at_the_door(_db(), SEED)
	once.submit(PassTime.new(4000))
	for i: int in 4000:
		often.submit(PassTime.new(1))
	assert_gt(_strikes(once).size(), 1, "a long step brings every lightning it crosses")
	assert_eq(often.state.facts.to_array(), once.state.facts.to_array())
	assert_eq(often.state.rngs.to_dict(), once.state.rngs.to_dict())
	assert_eq(often.state.next_lightning, once.state.next_lightning)


# The screens repaint on state_changed, which time does not send ten times a
# second; a lightning changes what the player perceives, so it does.
func test_a_lightning_asks_the_screens_to_repaint() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	watch_signals(rules)
	rules.submit(PassTime.new(rules.state.next_lightning - 1))
	assert_signal_not_emitted(rules, "state_changed")
	rules.submit(PassTime.new(1))
	assert_signal_emitted(rules, "state_changed")


func test_a_lightning_records_where_the_player_stood() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	rules.submit(EnterPost.new(RunState.POST_HATCH))
	_strike(rules)
	assert_eq(_strikes(rules)[0].args, {"post": RunState.POST_HATCH, "stop": &"", "visitor": &""})


func test_a_new_day_draws_its_own_weather_from_its_beginning() -> void:
	var rules := ContentFixture.start_at_the_door(_db(), SEED)
	var generator := rules.state.rngs.get_rng(RunRngs.WEATHER).state
	rules.submit(PassTime.new(500))
	rules.submit(StartNextDay.new())
	assert_ne(rules.state.rngs.get_rng(RunRngs.WEATHER).state, generator)
	assert_has(RunState.WEATHERS, rules.state.weather)
	assert_between(rules.state.next_lightning, 75, 225, "a storm, counted from the new day")


# The weather tells: an impostor that does not cast a shadow shows it to whoever
# sees it when a lightning falls.
func test_the_lightning_shows_the_missing_shadow_through_the_open_gap() -> void:
	var rules := _impostor_with_the_weather_tells()
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, DOOR_GAP))
	_strike(rules)
	assert_has(rules.seen_tells(KNOCKER), NO_SHADOW)


func test_the_lightning_shows_the_missing_shadow_from_the_periscope() -> void:
	var rules := _impostor_with_the_weather_tells()
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	_strike(rules)
	assert_has(rules.seen_tells(KNOCKER), NO_SHADOW)


# With the door shut nobody is seen, and walking the player sees no visitor.
func test_the_lightning_shows_no_shadow_to_whoever_does_not_see_the_visitor() -> void:
	for post: StringName in [RunState.POST_DOOR, RunState.WALKING, RunState.POST_HATCH, RunState.POST_WINDOW]:
		var rules := _impostor_with_the_weather_tells()
		if post != RunState.WALKING:
			rules.submit(EnterPost.new(post))
		_strike(rules)
		assert_does_not_have(rules.seen_tells(KNOCKER), NO_SHADOW, "%s" % post)
		assert_eq(_strikes(rules)[0].args["visitor"], &"", "the flash showed the visitor at %s" % post)


# REGRESSÃO — review of #90: the portrait flashed on every lightning, and drew
# a shadow behind an impostor the core had not seen in it (walking by the open
# gap, or as they went). The fact names whom the flash showed, a human too, and
# the portrait lights only them.
func test_the_lightning_names_the_visitor_it_showed() -> void:
	var rules := _impostor_with_the_weather_tells()
	rules.submit(EnterPost.new(RunState.POST_DOOR))
	rules.submit(Investigate.new(KNOCKER, DOOR_GAP))
	_strike(rules)
	assert_eq(_strikes(rules)[0].args["visitor"], KNOCKER)
	rules.submit(LeavePost.new())
	_strike(rules)
	assert_eq(_strikes(rules)[1].args["visitor"], &"", "walking by the open gap")


# The lightning is the weather, not an action: the visitor pays nothing for it.
func test_the_lightning_costs_the_visitor_no_patience() -> void:
	var rules := _impostor_with_the_weather_tells()
	rules.submit(EnterPost.new(RunState.POST_PERISCOPE))
	_strike(rules)
	assert_eq(rules.state.visitors[KNOCKER].actions_taken, 0)
	assert_eq(rules.state.visitors[KNOCKER].patience_spent, 0)
	assert_eq(rules.visitor_mood(KNOCKER), RunRules.MOOD_CALM)


func test_the_rain_that_does_not_wet_shows_only_when_it_rains() -> void:
	for weather: Array in [[RunState.WEATHER_DRY, false], [RunState.WEATHER_RAIN, true], [RunState.WEATHER_STORM, true]]:
		var rules := _impostor_with_the_weather_tells()
		rules.state.weather = weather[0]
		rules.submit(Investigate.new(KNOCKER, DOOR_GAP))
		assert_eq(rules.seen_tells(KNOCKER).has(RAIN_DOES_NOT_WET), weather[1], "%s" % weather[0])


# N counts only what the player can bring about: an impostor always draws N
# tells outside the weather, and those of the weather come on top, by luck.
func test_an_impostor_draws_n_tells_besides_those_of_the_weather() -> void:
	var defs := _weather_door()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.impostor_min_tells = 1
	var rng := RandomNumberGenerator.new()
	var weather := [NO_SHADOW, RAIN_DOES_NOT_WET]
	for i: int in 200:
		rng.seed = i
		var tells := RunRules.draw_tells(balance, rng)
		var outside := tells.filter(func(id: StringName) -> bool: return not weather.has(id))
		assert_gte(outside.size(), 1, "seed %d drew %s" % [i, tells])


# A save made before the weather (version 5) has none: the day's weather and its
# first lightning are drawn as the rules take the run, counted from where the
# day stood.
func test_a_run_without_weather_draws_it_as_the_rules_take_it() -> void:
	var state := RunState.new(SEED)
	state.time_of_day = 700
	var rules := RunRules.new(_db(), state)
	assert_has(RunState.WEATHERS, rules.state.weather)
	assert_gt(rules.state.next_lightning, 700)


func test_a_run_with_its_weather_keeps_it() -> void:
	var state := ContentFixture.start_at_the_door(_db(), SEED).state
	state.weather = RunState.WEATHER_RAIN
	state.next_lightning = 42
	var rules := RunRules.new(_db(), state)
	assert_eq(rules.state.weather, RunState.WEATHER_RAIN)
	assert_eq(rules.state.next_lightning, 42)


func _db(dry: float = 0.0, rain: float = 0.0, impostor_chance: float = 0.0) -> ContentDB:
	var defs := ContentFixture.door()
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.dry_chance = dry
	balance.rain_chance = rain
	defs.append(ContentFixture.visitor(KNOCKER, impostor_chance))
	return ContentFixture.db(defs)


# The fixture's door with the gap, the two tells of the weather (the shadow, the
# rain seen through the gap) and asking's tell, all four on every impostor.
func _weather_door() -> Array[Resource]:
	var defs := ContentFixture.door()
	var gap := ContentFixture.investigation(DOOR_GAP)
	var no_shadow := ContentFixture.tell(NO_SHADOW, [])
	no_shadow.shown_by_lightning = true
	var rain := ContentFixture.tell(RAIN_DOES_NOT_WET, [gap])
	rain.needs_rain = true
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.impostor_tells.append_array([no_shadow, rain])
	balance.impostor_min_tells = balance.impostor_tells.size() - 2
	defs.append_array([gap, no_shadow, rain])
	return defs


func _impostor_with_the_weather_tells() -> RunRules:
	var defs := _weather_door()
	defs.append(ContentFixture.visitor(KNOCKER, 1.0))
	var rules := ContentFixture.start_at_the_door(ContentFixture.db(defs), SEED)
	rules.state.visitors[KNOCKER].tells.assign([NO_SHADOW, RAIN_DOES_NOT_WET, ContentFixture.NO_BREATH])
	return rules


func _strike(rules: RunRules) -> void:
	rules.submit(PassTime.new(rules.state.next_lightning - rules.state.time_of_day))


func _strikes(rules: RunRules) -> Array[Fact]:
	var found: Array[Fact] = []
	for fact: Fact in rules.state.facts.entries():
		if fact.type == FactTypes.LIGHTNING_STRUCK:
			found.append(fact)
	return found
