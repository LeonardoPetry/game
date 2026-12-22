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
	assert_true(Game.submit(TravelRoad.new(ContentFixture.GATE_NEAR)))
