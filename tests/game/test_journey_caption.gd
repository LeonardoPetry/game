# The caption of what is heard on the road (card #96): a scream when someone
# falls from the step, until the sound of card #38 carries it. An impostor who
# lets go makes no sound, so nothing shows: noticing the silence is the clue.
# Driven through the Game autoload, as the core tells every screen; its catalog
# and run are put back after this file.
extends GutTest

const SEED := 20261218
const A := &"visitor.a"

var _saved_content: ContentDB
var _saved_rules: RunRules
var _caption: JourneyCaption


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	_caption = JourneyCaption.new()
	# Driven by hand: the frames of the test runner would wear it on their own.
	_caption.process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(_caption)


func _quiet_road(nature: StringName) -> void:
	Game.content = ContentDB.load_dir()
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	Ride.take(Game, &"road.feira.gate_camp")
	Game.submit(PassTime.new(Game.rules.state.next_knock - Game.rules.state.time_of_day))
	var caller := Game.rules.visitor_at_door()
	Game.rules.state.visitors[caller].nature = VisitorInstance.HUMAN
	Game.submit(OpenDoor.new(caller))
	Ride.take(Game, &"road.feira.ferris_wheel_camp")
	Game.rules.state.next_knock = RunState.NO_KNOCK
	Game.rules.state.visitors[caller].nature = nature


func test_a_rider_speaks_once_then_gives_way_to_danger(nature: StringName = use_parameters([VisitorInstance.HUMAN, VisitorInstance.IMPOSTOR])) -> void:
	_quiet_road(nature)
	assert_false(_caption.visible)
	_caption.wear(JourneyCaption.BENCH_DELAY)
	assert_true(_caption.visible)
	var speaker := Game.content.visitor(Game.rules.travellers(VisitorInstance.INSIDE)[0])
	assert_string_contains(_caption.text, tr(speaker.bench_line_key))
	assert_eq(_caption._bench_voice.bus, &"Interior")
	Game.fact_recorded.emit(Fact.new(FactTypes.SIEGE_BEGAN, 1, {"stop": "stop.a"}))
	assert_eq(_caption.text, JourneyCaption.SIEGE_KEY)
	_caption.wear(10.0)
	Game.fact_recorded.emit(Fact.new(FactTypes.ROAD_TAKEN, 1, {}))
	_caption.wear(JourneyCaption.BENCH_DELAY)
	assert_false(_caption.visible)


func test_the_voice_does_not_predict_a_knock_or_cover_a_scream() -> void:
	_quiet_road(VisitorInstance.HUMAN)
	Game.rules.state.next_knock = Game.rules.state.time_of_day + 30
	_caption.wear(JourneyCaption.BENCH_DELAY)
	assert_true(_caption.visible)
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_FELL, 1, {"visitor": A}))
	assert_eq(_caption.text, JourneyCaption.SCREAM_KEY)
	_caption._bench_voice.advance(1.0)
	assert_false(_caption._bench_voice.murmuring())


func test_every_rider_has_a_translated_aside() -> void:
	var content := ContentDB.load_dir()
	var translation := load("res://i18n/pt_BR.po") as Translation
	for rider: VisitorDef in content.visitors():
		assert_ne(rider.bench_line_key, "", rider.id)
		assert_ne(String(translation.get_message(rider.bench_line_key)), "", rider.id)


func test_a_knock_cancels_a_pending_aside() -> void:
	_quiet_road(VisitorInstance.HUMAN)
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_KNOCKED, 1, {"visitor": A}))
	_caption.wear(JourneyCaption.BENCH_DELAY)
	assert_false(_caption.visible)


func test_nothing_is_heard_at_first() -> void:
	assert_false(_caption.visible)


func test_a_fall_from_the_step_is_heard() -> void:
	_lose_from_the_step(0.0)
	assert_true(_caption.visible)
	assert_eq(_caption.text, JourneyCaption.SCREAM_KEY)


func test_an_impostor_letting_go_is_not_heard() -> void:
	_lose_from_the_step(1.0)
	assert_eq(Game.rules.state.facts.count(FactTypes.VISITOR_FLED), 1)
	assert_false(_caption.visible)


func test_the_caption_fades_after_its_time() -> void:
	_lose_from_the_step(0.0)
	_caption.wear(JourneyCaption.SHOWN_SECONDS - 0.1)
	assert_true(_caption.visible)
	_caption.wear(JourneyCaption.FADE_SECONDS + 0.2)
	assert_false(_caption.visible)


# REGRESSÃO — review of #49: a fall on the road into the siege was heard and,
# in the same step, written over by the crowd's caption. The second waits for
# the first to fade.
func test_two_things_heard_at_once_are_read_one_after_the_other() -> void:
	Game.fact_recorded.emit(Fact.new(FactTypes.VISITOR_FELL, 1, {"visitor": A}))
	Game.fact_recorded.emit(Fact.new(FactTypes.SIEGE_BEGAN, 1, {"stop": "stop.a"}))
	assert_eq(_caption.text, JourneyCaption.SCREAM_KEY)
	_caption.wear(JourneyCaption.SHOWN_SECONDS + JourneyCaption.FADE_SECONDS + 0.1)
	assert_true(_caption.visible)
	assert_eq(_caption.text, JourneyCaption.SIEGE_KEY)
	_caption.wear(JourneyCaption.SHOWN_SECONDS + JourneyCaption.FADE_SECONDS + 0.1)
	assert_false(_caption.visible)


# Card #99: the noise is heard, and nothing says somebody climbed or who.
func test_a_stowaway_is_heard_and_never_named() -> void:
	Game.fact_recorded.emit(Fact.new(FactTypes.STOWAWAY_CLIMBED, 1, {"visitor": A}))
	assert_false(_caption.visible, "the climbing shows")
	for hidden: StringName in [FactTypes.VISITOR_COPIED, FactTypes.IMPOSTOR_UNAWARE]:
		Game.fact_recorded.emit(Fact.new(hidden, 1, {"visitor": A}))
		assert_false(_caption.visible, "%s shows (card #196)" % hidden)
	var read := {}
	for noise: StringName in RunState.NOISES:
		Game.fact_recorded.emit(Fact.new(FactTypes.STOWAWAY_HEARD, 1, {"visitor": A, "noise": noise}))
		assert_true(_caption.visible)
		assert_ne(tr(_caption.text), _caption.text, "%s has no text" % noise)
		read[_caption.text] = true
		_caption.wear(JourneyCaption.SHOWN_SECONDS + JourneyCaption.FADE_SECONDS + 0.1)
	assert_eq(read.size(), RunState.NOISES.size())


func _lose_from_the_step(impostor_chance: float) -> void:
	var defs := ContentFixture.region()
	defs.append(ContentFixture.visitor(A, impostor_chance))
	Game.content = ContentFixture.db(defs)
	ContentFixture.start_game_at_the_door(SEED)
	var balance := Game.content.balance()
	balance.step_loss_chance = 1.0
	balance.step_loss_most = 1.0
	assert_true(Game.submit(LetClimb.new(A)))
	assert_true(Game.submit(EnterRegion.new(ContentFixture.REGION)))
	assert_true(Ride.take(Game, ContentFixture.GATE_NEAR))
