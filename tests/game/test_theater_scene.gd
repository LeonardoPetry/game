# The end of the show on the screen (cards #179 and #180): the pieces leave the playbill
# one by one, the hatch opens on the curtain's rope, the winch lowers it and keeps what it
# won, and what is seen after it falls comes before the page.
# The rules are in tests/core/test_theater_rules.gd; how it looks is checked by eye
# (tools/captura/teatro.gd). The Game autoload is shared, so its run is put back.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const PULL := &"hook_pull"
const FRAME := 1.0 / 30.0
const HUMAN := VisitorInstance.HUMAN
const IMPOSTOR := VisitorInstance.IMPOSTOR
const BRIDE := &"visitor.bride"
const LOST := &"visitor.mother"

var _main: Node
var _posts: CabinPosts
var _view: StopView
var _curtain: CurtainView
var _call: CurtainCall
var _morning: MorningScreen
var _content: ContentDB
var _rules: RunRules


func before_all() -> void:
	_content = Game.content
	_rules = Game.rules


func after_each() -> void:
	Input.action_release(PULL)
	get_tree().paused = false


func after_all() -> void:
	Game.content = _content
	Game.rules = _rules
	if _rules != null and not _rules.state_changed.is_connected(Game.state_changed.emit):
		_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_rules.state_changed.connect(Game.state_changed.emit)


func test_the_playbill_gives_its_pieces_in_the_order_of_the_act() -> void:
	_open({})
	var bill := _pick()
	for step: Array in [[&"mask", "ui.use.wear_mask"], [&"page", "ui.use.read_page"], [&"rope", "ui.use.tie_rope"]]:
		assert_true(_posts.can_use(bill), "%s" % step[0])
		assert_eq(_posts.verb_of(bill), step[1])
		assert_ne(tr(step[1]), step[1], "it has words")
		assert_true(_posts.use(bill))
		assert_true(Game.rules.is_piece_set(step[0]))
	assert_false(_posts.can_use(bill), "nothing left on it")


func test_the_playbill_is_only_paper_away_from_the_theater() -> void:
	_open({}, &"map_node.feira.carousel")
	assert_false(_posts.can_use(_pick()))


func test_the_mask_comes_over_the_sight_and_leaves_it() -> void:
	_open({})
	var mask := _main.get_node("Interface/WornMask") as WornMask
	mask.wear(1.0)
	assert_eq(mask.on(), 0.0)
	Game.submit(SetPiece.new(&"mask"))
	mask.wear(1.0)
	assert_eq(mask.on(), 1.0)
	mask.wear(WornMask.PUT_ON_SECONDS)
	mask.wear(1.0)
	assert_false(mask.visible)


func test_the_last_line_is_read_out() -> void:
	_open({})
	Game.submit(SetPiece.new(&"mask"))
	Game.submit(SetPiece.new(&"page"))
	var caption := _main.get_node("Interface/JourneyCaption") as JourneyCaption
	assert_true(caption.visible)
	assert_eq(caption.text, JourneyCaption.LAST_LINE_KEY)


func test_the_pieces_and_whoever_was_lost_show_on_the_stage() -> void:
	_open({})
	var stage := _view.show_stage()
	assert_not_null(stage)
	assert_eq(stage.audience(), [] as Array[StringName], "an empty theater")
	assert_false((stage.get_node("Page") as Node3D).visible)
	_set_pieces()
	assert_eq(stage.audience(), [LOST] as Array[StringName])
	assert_true((stage.get_node("Page") as Node3D).visible)
	assert_true((stage.get_node("Rope") as Node3D).visible)


func test_the_side_ropes_say_that_the_show_holds_the_carriage() -> void:
	_open({})
	watch_signals(_posts)
	assert_true(_posts._rope_answers())
	_posts._pull_rope(true)
	assert_signal_emitted(_posts, "held_by_the_show")
	assert_signal_not_emitted(_posts, "held_by_the_piece")
	assert_eq((_main.get_node("Interface/JourneyCaption") as JourneyCaption).text, JourneyCaption.SHOW_HOLDS_KEY)


func test_the_hatch_opens_on_the_curtain_and_the_winch_lowers_it() -> void:
	_at_the_winch({})
	assert_true(_curtain.is_out())
	assert_false(_view.hook().is_out(), "not the hook")
	var actions := _main.find_child("Aim", true, false).get_parent() as Control
	var said := actions.get_children().filter(func(prompt: Node) -> bool: return prompt is KeyPrompt and (prompt as KeyPrompt).visible)
	assert_eq(said.map(func(prompt: KeyPrompt) -> String: return prompt.verb_key), ["ui.prompt.look", "ui.prompt.lower_curtain"], "docs/hud.md, section 3")
	assert_eq((said[0] as KeyPrompt).action, &"look")
	assert_true((_curtain.get_node("Lens") as Camera3D).current)
	_wind(3.0)
	var won := Game.rules.state.curtain
	assert_gt(won, 5)
	Input.action_release(PULL)
	for frame: int in 60:
		_curtain._process(FRAME)
	var kept := Game.rules.state.curtain
	assert_true(_posts.leave())
	assert_false(_curtain.is_out())
	assert_eq(_posts.post(), RunState.WALKING, "free to look behind")
	assert_true(_posts.enter(RunState.POST_HATCH))
	assert_almost_eq(_curtain._winch.progress, Game.rules.curtain_share(), 0.001)
	assert_eq(Game.rules.state.curtain, kept, "it goes on from there")


# At full speed it would be 24 s; the rope only stands bursts.
func test_the_whole_curtain_takes_as_long_as_its_teeth_say() -> void:
	_at_the_winch({})
	Game.rules.state.pursuit.distance = 100000
	var seconds := 0.0
	var held := true
	while not Game.rules.run_ended() and seconds < 200.0:
		# In bursts, as whoever knows the rope does.
		held = _curtain._winch.strain < CurtainSimulator.LET_GO_AT if held else _curtain._winch.strain <= 0.05
		if held and not Input.is_action_pressed(PULL):
			Input.action_press(PULL)
			_curtain._let_up = true
			_curtain.pull()
		elif not held:
			Input.action_release(PULL)
		_curtain._process(FRAME)
		seconds += FRAME
	gut.p("o pano inteiro, em puxadas: %.0f s" % seconds)
	assert_between(seconds, 30.0, 50.0)
	assert_eq(Game.rules.ending(), FactTypes.CURTAIN)


func test_pulled_too_hard_the_rope_gives_some_back() -> void:
	_at_the_winch({})
	Game.submit(LowerCurtain.new(100))
	_curtain.stop()
	_curtain.take_out()
	_wind(20.0, true)
	assert_gt(Game.rules.state.facts.count(FactTypes.CURTAIN_YANKED), 0)
	assert_almost_eq(_curtain._winch.progress, Game.rules.curtain_share(), 0.001)


# By the map itself, and not by the flag it raises.
func test_under_the_map_nothing_winds() -> void:
	_at_the_winch({})
	(_main.get_node("Interface/Map") as Control).show()
	assert_true(_curtain.covered)
	_wind(2.0)
	assert_eq(Game.rules.state.curtain, 0)
	assert_false((_curtain.get_node("Lens") as Camera3D).current)


func test_he_arrives_and_the_player_leaves_the_winch_to_point() -> void:
	_at_the_winch({BRIDE: HUMAN})
	Game.submit(LowerCurtain.new(80))
	Game.rules.state.pursuit.come(3)
	Game.submit(PassTime.new(3))
	assert_true(Game.rules.ringmaster_waits())
	(_main.get_node("Interface/PointOut") as PointOutScreen)._process(FRAME)
	assert_false(_curtain.is_out())
	assert_eq(Game.rules.state.curtain, 80)


func test_the_last_bow_comes_before_the_page() -> void:
	_at_the_winch({BRIDE: HUMAN})
	Game.submit(LowerCurtain.new(1000))
	assert_true(_call.playing())
	assert_false(_morning.visible)
	assert_false(get_tree().paused)
	assert_true((_curtain.get_node("Lens") as Camera3D).current, "the player still sees the stage")
	assert_true((_curtain.get_node("Lens") as SeatedCamera).still, "and no longer turns it")
	_play(CurtainCall.HE_COMES + 1.4)
	assert_true(_call._him.visible, "he comes out")
	_play(CurtainCall.THEY_GO - CurtainCall.HE_COMES)
	assert_eq(_view.show_stage().audience(), [] as Array[StringName], "it is over for them too")
	_play(CurtainCall.SHOW_OVER)
	assert_false(_call.playing())
	assert_true(_morning.visible)
	assert_eq((_morning.get_node("%Title") as Label).text, "ui.ending.curtain")
	assert_eq((_morning.get_node("%Rows") as Control).get_child_count(), 2)


func test_replaced_somebody_stands_before_the_player_with_the_mask_on() -> void:
	_at_the_winch({BRIDE: IMPOSTOR})
	Game.submit(LowerCurtain.new(1000))
	assert_eq(Game.rules.ending(), FactTypes.REPLACED)
	_play(CurtainCall.FLAME_BACK + 0.2)
	assert_false(_curtain.is_out())
	assert_not_null(_call._other)
	assert_gt(_call._other.find_children("*", "BoneAttachment3D", true, false).size(), 0)
	_play(CurtainCall.TAKES_OVER - CurtainCall.FLAME_BACK)
	assert_false(_call._other.visible, "the dark takes them")
	_play(CurtainCall.REPLACED - CurtainCall.TAKES_OVER)
	assert_true(_morning.visible)
	assert_eq((_morning.get_node("%Title") as Label).text, "ui.ending.replaced")
	assert_eq((_morning.get_node("%Rows") as Control).get_child_count(), 1, "nobody's fate is told")


# REGRESSÃO — review of #180: with the lantern already out nobody was seen in the mask.
func test_replaced_with_the_lantern_out_the_flame_still_comes_back() -> void:
	_at_the_winch({BRIDE: IMPOSTOR})
	Game.submit(PutOutLantern.new())
	assert_false(Game.rules.lantern_burns())
	Game.submit(LowerCurtain.new(1000))
	var carriage := _main.get_node("WorldView").find_child("Carriage", true, false)
	_play(CurtainCall.LETS_GO - 0.5)
	carriage._process(0.0)
	assert_false(carriage._lantern_flame.visible)
	_play(CurtainCall.FLAME_BACK - CurtainCall.LETS_GO + 0.8)
	carriage._process(0.0)
	assert_true(carriage._lantern_flame.visible)
	assert_gt(carriage._lantern_light.light_energy, 0.0)


# REGRESSÃO — review of #180: the cursor stood in the middle of both scenes, the crank
# shook with nobody at it and the candle outlived its own sound.
func test_the_end_is_watched_with_nothing_of_the_play_left(case: Array = use_parameters([[{}], [{BRIDE: IMPOSTOR}]])) -> void:
	_at_the_winch(case[0])
	_wind(1.2)
	assert_gt(_curtain._winch.speed, 0.0)
	Game.rules.submit(LowerCurtain.new(1000))
	_curtain._process(FRAME)
	assert_eq(_curtain._winch.strain, 0.0)
	assert_eq(_curtain._winch.speed, 0.0)
	assert_true(_call.playing())
	assert_eq(_posts.mouse_mode_wanted(), Input.MOUSE_MODE_CAPTURED)
	if case[0].is_empty():
		var flames: Array[MeshInstance3D] = _view._here.model._flames
		assert_gt(flames.size(), 0)
		_play(CurtainCall.CANDLE_OUT + 0.6)
		_view._here.model._process(FRAME)
		for flame: MeshInstance3D in flames:
			assert_false(flame.visible, "it burns on in the dark")
	_play(CurtainCall.SHOW_OVER)
	# The page stops the tree, posts and all, and lets the cursor go by itself.
	assert_false(_posts.watching_scene)
	assert_true(_morning.visible)


# REGRESSÃO — review of #180: the page told of the refuge's fire, which nobody saw.
func test_the_page_after_the_curtain_says_nothing_of_the_refuge() -> void:
	_at_the_winch({BRIDE: HUMAN, &"visitor.gravedigger": IMPOSTOR})
	Game.submit(LowerCurtain.new(1000))
	_play(CurtainCall.SHOW_OVER + 0.2)
	assert_true(_morning.visible)
	var said := _morning.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
	assert_has(said, "ui.morning.impostor")
	assert_does_not_have(said, "line.gravedigger.morning")


# Saved at the winch and opened again: the player is still there, with what was won, and
# the button has to be let go before it winds.
func test_a_run_loaded_at_the_winch_goes_on_from_there() -> void:
	_at_the_winch({BRIDE: HUMAN})
	Game.submit(LowerCurtain.new(100))
	var saved := RunSave.from_text(RunSave.to_text(Game.rules.state))
	_main.free()
	Game.rules = RunRules.new(Game.content, saved)
	_open_scene()
	# The cabin finds the post it was left at on its first frame.
	await wait_process_frames(2)
	assert_eq(_posts.post(), RunState.POST_HATCH)
	assert_true(_curtain.is_out())
	Input.action_press(PULL)
	_curtain.pull()
	for frame: int in 45:
		_curtain._process(FRAME)
	assert_gt(Game.rules.state.curtain, 100)
	_curtain._on_yanked()
	var left := Game.rules.state.curtain
	_curtain.pull()
	for frame: int in 45:
		_curtain._process(FRAME)
	# The crank, which was turning, runs out by a tooth.
	assert_between(Game.rules.state.curtain, left, left + 2, "still held from before the yank")
	left = Game.rules.state.curtain
	Input.action_release(PULL)
	_curtain._process(FRAME)
	Input.action_press(PULL)
	_curtain.pull()
	for frame: int in 45:
		_curtain._process(FRAME)
	assert_gt(Game.rules.state.curtain, left)


func test_the_show_is_heard_until_the_curtain_cuts_it() -> void:
	_open({})
	var sounds := _main.get_node("WorldView/World/Carriage/Sounds") as GameSounds
	var heard: Array[StringName] = []
	sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	_set_pieces()
	assert_eq(heard, [GameSounds.CLOTH, GameSounds.PIECE_PLACED, GameSounds.PIECE_PLACED] as Array[StringName])
	assert_true(_posts.enter(RunState.POST_HATCH))
	_wind(2.0)
	sounds.advance(FRAME)
	for loop: StringName in [GameSounds.ROPE_RUNS, GameSounds.CURTAIN_FALLS, GameSounds.APPLAUSE_FEW]:
		assert_true(sounds._held[loop].playing, loop)
	Game.submit(LowerCurtain.new(100))
	_curtain.stop()
	sounds.advance(FRAME)
	assert_false(sounds._held[GameSounds.ROPE_RUNS].playing, "nobody winds")
	assert_true(sounds._held[GameSounds.APPLAUSE_MANY].playing, "the house goes on")
	heard.clear()
	Game.submit(LowerCurtain.new(1000))
	sounds.advance(FRAME)
	assert_has(heard, GameSounds.CURTAIN_LANDS)
	assert_has(heard, GameSounds.APPLAUSE_STOPS)
	for loop: StringName in sounds._held:
		assert_false(sounds._held[loop].playing, loop)


func test_a_run_loaded_after_its_end_opens_on_the_page() -> void:
	_at_the_winch({BRIDE: HUMAN})
	Game.submit(LowerCurtain.new(1000))
	var over := RunSave.from_text(RunSave.to_text(Game.rules.state))
	_main.free()
	get_tree().paused = false
	Game.rules = RunRules.new(Game.content, over)
	_open_scene()
	assert_false(_call.playing())
	assert_true(_morning.visible)


func test_another_run_in_the_middle_of_the_scene_puts_it_away(case: Array = use_parameters([[{}], [{BRIDE: IMPOSTOR}]])) -> void:
	_at_the_winch(case[0])
	Game.submit(LowerCurtain.new(1000))
	_play(CurtainCall.TAKES_OVER + 0.2)
	var carriage := _main.get_node("WorldView/World/Carriage")
	Game.start_run(9)
	assert_null(_call._him)
	assert_null(_call._other)
	assert_false(carriage.get(&"blackout"))
	assert_false(carriage.get(&"staged_flame"))
	assert_true((carriage.get_node("Walker") as CabinWalker).walking)
	assert_false((_curtain.get_node("Lens") as SeatedCamera).still)
	assert_false((_curtain.get_node("Lens") as Camera3D).current)
	assert_false(_call.playing())
	assert_false(_morning.visible)


func test_he_claps_no_more_after_the_curtain() -> void:
	_at_the_winch({})
	Game.rules.state.pursuit.come(300)
	assert_gt(Game.rules.ringmaster_proximity(), -1.0)
	Game.submit(LowerCurtain.new(1000))
	assert_eq(Game.rules.ringmaster_proximity(), -1.0)
	assert_eq(Game.rules.ringmaster_seconds(), -1.0)


func _pick() -> Area3D:
	return _main.get_node("WorldView/World/Carriage/Cabin/Playbill/Pick") as Area3D


func _play(seconds: float) -> void:
	for frame: int in ceili(seconds * 30.0):
		_call.advance(FRAME)


# Holds the button for this long; with `anew` it is pressed again whenever it was lost.
func _wind(seconds: float, anew := false) -> void:
	Input.action_press(PULL)
	_curtain._let_up = true
	_curtain.pull()
	for frame: int in ceili(seconds * 30.0):
		if anew and not _curtain._pulling:
			_curtain._let_up = true
			_curtain.pull()
		_curtain._process(FRAME)


func _set_pieces() -> void:
	for piece: StringName in RunRules.STAGE_ORDER:
		assert_true(Game.submit(SetPiece.new(piece)))


func _at_the_winch(aboard: Dictionary) -> void:
	_open(aboard)
	_set_pieces()
	assert_true(_posts.enter(RunState.POST_HATCH))


# At the theater with the three pieces, these aboard and one already lost to him.
func _open(aboard: Dictionary, at := &"map_node.feira.mask_theater") -> void:
	Game.content = ContentDB.load_dir()
	Game.start_run(5)
	var state := Game.rules.state
	for trip: int in 2:
		state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": &"region.feira"})
		state.facts.record(FactTypes.REFUGE_RETURNED, 1)
	for piece: StringName in RunRules.STAGE_ORDER:
		state.facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": "stop.test", "find": "find.%s" % piece})
	state.visitors[LOST].place = VisitorInstance.LOST
	state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": LOST, "place": VisitorInstance.INSIDE})
	Game.submit(EnterRegion.new(&"region.feira"))
	for id: StringName in aboard:
		state.visitors[id].place = VisitorInstance.INSIDE
		state.visitors[id].nature = aboard[id]
		state.facts.record(FactTypes.DOOR_OPENED, 1, {"visitor": id})
	state.facts.record(FactTypes.ROAD_TAKEN, 1, {"road": "road.feira.to_wreck", "from": state.map_node, "lit": FactTypes.LIT})
	state.map_node = at
	state.next_knock = RunState.NO_KNOCK
	_open_scene()


func _open_scene() -> void:
	var window := SubViewport.new()
	window.size = Vector2i(480, 270)
	add_child_autofree(window)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	window.add_child(_main)
	# The scene's own clock would let him come in the middle of a test.
	(_main.get_node("WorldView/World/Carriage") as Node).set_process(false)
	for clock: Node in _main.find_children("*", "GameClock", true, false):
		clock.set_process(false)
	_posts = _main.get_node("Posts") as CabinPosts
	_posts.drives_mouse = false
	_view = _main.get_node("WorldView/World/Carriage/StopView") as StopView
	_curtain = _view.curtain()
	_call = _main.get_node("CurtainCall") as CurtainCall
	_morning = _main.get_node("Morning") as MorningScreen
