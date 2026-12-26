# The hook on the screen (card #56): stopping at the hatch takes it out (card
# #88), the lens aims, the throw goes to the core with how well it was aimed,
# and a rope that is out leaves only winding and letting go, until the
# door, the road or the map take the player away.
# The catalog is the small region of ContentFixture with its stop; the chances
# are 0 or 1, so no seed decides what a test checks. The Game autoload is shared
# by every test file, so its catalog and run are put back.
# Left out on purpose: the measure of the winding (test_winch.gd), what the core
# decides (tests/core/test_hook_rules.gd) and how it looks, checked by eye.
extends GutTest

const MAIN_SCENE := "res://game/main.tscn"
const SEED := 20261217
const FRAME := 1.0 / 30.0
const Stage := preload("res://game/stage/stage.gd")
const KNOCKER := &"visitor.knocker"
const Portrait := preload("res://game/door/portrait.gd")
const Carriage := preload("res://game/carriage/carriage.gd")
const LANTERN := ContentFixture.LANTERN
const DARK := ContentFixture.FIND_DARK
const PULL := &"hook_pull"

var _window: SubViewport
var _main: Node
var _stage: Node3D
var _view: StopView
var _hook: HookView
var _stop: Control
var _saved_content: ContentDB
var _saved_rules: RunRules


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func after_each() -> void:
	InputPrompts.device = InputPrompts.Device.KEYBOARD
	Input.action_release(PULL)
	for action: StringName in HookView.AIM_ACTIONS:
		Input.action_release(action)


func test_a_glove_before_the_road_reaches_the_reserve_at_the_wheel() -> void:
	Game.content = OldRing.content()
	Game.start_run(4)
	# Somebody already came to the door: no road owes the first knock.
	Game.rules.state.facts.record(FactTypes.VISITOR_KNOCKED, 1, {"visitor": &"visitor.mother"})
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.submit(ReturnToRefuge.new())
	Game.submit(FeedCarriage.new("1", "keepsake"))
	_open()
	(_main.get_node("Interface/Departure") as Departure).ask()
	var offer := _main.get_node("Interface/Hunger") as HungerScreen
	assert_true(offer.visible)
	offer.set(&"_opened_at", -1000)
	(offer._rows.get_child(2) as Button).pressed.emit()
	assert_eq(Game.rules.graft, ChooseGraft.GLOVE)
	assert_eq(Game.rules.current_region(), &"region.feira", "the choice was the last thing before the road")
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	_ride_out()
	Ride.take(Game, &"road.feira.gate_camp")
	_ride_out()
	Ride.take(Game, &"road.feira.ferris_wheel_camp")
	_ride_out()
	assert_true(Game.submit(SearchStop.new(&"investigation.periscope")))
	_step(FRAME)
	_aim_at(&"find.reserve")
	_throw()
	assert_eq(_hook._target, &"find.reserve")
	assert_eq(_hook.phase, HookView.Phase.HELD)
	_step(FRAME)
	# The arm comes from under the picture, not out of the winch in it.
	var rope := _hook.get_node("Rope") as MeshInstance3D
	var from := _lens().global_transform * HookView.SHOULDER
	var nearest := INF
	for surface: int in rope.mesh.get_surface_count():
		for vertex: Vector3 in rope.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			nearest = minf(nearest, (rope.global_transform * vertex).distance_to(from))
	assert_lt(nearest, 0.05)
	assert_true(_wind_in())
	assert_eq(Game.rules.state.facts.count(FactTypes.ARM_KEPT), 1)


func test_the_hook_is_offered_once_a_search_showed_something() -> void:
	_at_stop({}, false)
	assert_false(_posts().usable(RunState.POST_HATCH))
	Game.submit(SearchStop.new(LANTERN))
	_step(FRAME)
	assert_true(_posts().usable(RunState.POST_HATCH))
	_enter_hatch()
	_step(FRAME)
	assert_true(_lens().current)
	assert_true(_plaque().visible)
	# Card #103: the hatch says how to aim, throw and get up, which puts it away.
	assert_true(_prompt("Aim").visible, "nothing says how to aim")
	assert_eq(_prompt("Pull").verb_key, "ui.stop.hook")
	assert_eq(_prompt("Leave").verb_key, "ui.prompt.stand_up")
	assert_false((_stop.get_node("%Searches") as Control).visible, "searches while the hook is out")
	assert_true(_posts().leave())
	assert_true(_seat().current)
	assert_eq(_count(FactTypes.HOOK_THROWN), 0, "putting it away threw it")


# REGRESSÃO — review of card #189: at the hatch the head is over the roof, so the
# shut door muffles nothing there, or the catch and the snap sink under the rain.
func test_at_the_hatch_the_outside_is_heard_as_with_the_door_open() -> void:
	_at_stop({})
	assert_almost_eq(_outside_cutoff(), Carriage.OUTSIDE_SHUT_HZ, 1.0)
	_enter_hatch()
	assert_gt(_outside_cutoff(), Carriage.MUFFLE_OPEN_HZ * 0.95)
	assert_true(_posts().leave())
	assert_almost_eq(_outside_cutoff(), Carriage.OUTSIDE_SHUT_HZ, 1.0)


# Card #88: getting up from the hatch puts the hook away, but not while it flies
# or comes back. Since card #103 (decided by Leonardo on 19/12) leave_post lets
# go of a rope something holds, and the player stays at the hatch: getting out
# of what the player does is the same key at every post, and the corner says it.
func test_leave_post_lets_go_of_the_rope_and_gets_up_only_while_aiming() -> void:
	_held({})
	assert_eq(_prompt("Leave").verb_key, "ui.stop.let_go", "the corner does not say leave_post lets go")
	assert_eq(_prompt("Pull").verb_key, "ui.prompt.wind")
	assert_false(_prompt("Aim").visible, "aiming with something on the rope")
	assert_true(_posts().leave(), "leave_post did not let go of the rope")
	assert_eq(_count(FactTypes.HOOK_RELEASED), 1)
	assert_eq(_hook.phase, HookView.Phase.BACK)
	assert_eq(Game.rules.state.post, RunState.POST_HATCH, "letting go got the player up")
	assert_false(_posts().leave(), "got up while the hook comes back")
	_step(FRAME)
	assert_false(_prompt("Leave").visible, "the corner offers to get up while the hook comes back")
	_step_for(HookView.BACK_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.AIM)
	assert_eq(_prompt("Leave").verb_key, "ui.prompt.stand_up")
	assert_true(_posts().leave())
	assert_false(_hook.is_out())
	assert_true(_seat().current)


func test_aiming_at_a_find_brings_it_in() -> void:
	_at_stop({})
	_aim_at(DARK)
	assert_almost_eq(_view.aimed_at(_lens()), _view.find_spot(DARK), Vector3.ONE * 0.01)
	_throw()
	assert_eq(_count(FactTypes.FIND_COLLECTED), 0, "it came in by itself")
	assert_true(_wind_in())
	assert_eq(_count(FactTypes.FIND_COLLECTED), 1)
	assert_eq(_hook.phase, HookView.Phase.HAUL)
	assert_null(_panel(), "it is still in the painting")
	_step_for(HookView.HAUL_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.AIM, "another find is left to throw at")


func test_full_hold_covers_the_hook_until_a_replacement_is_chosen() -> void:
	_at_stop({})
	Game.content.balance().hold_capacity = 1
	Game.content.find(DARK).cargo_name_key = "cargo.food"
	Game.rules.state.cargo.append({"find": "find.old", "stop": "stop.old", "owner": ""})
	_aim_at(DARK)
	_throw()
	assert_true(_wind_in())
	await get_tree().process_frame
	var hold := _main.get_node("Interface/Cargo") as Control
	assert_true(hold.visible)
	assert_false(_stop.visible)
	var buttons := hold.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 2)
	if buttons.size() == 2:
		(buttons[1] as Button).pressed.emit()
	await get_tree().process_frame
	assert_false(hold.visible)
	assert_true(_stop.visible)
	assert_eq(Game.rules.state.cargo[0]["find"], String(DARK))


func test_missing_leaves_the_find_and_aims_again() -> void:
	_at_stop({})
	_aim_at(DARK, Vector2(0.15, 0.0))
	_throw()
	assert_eq(_count(FactTypes.HOOK_THROWN), 1)
	assert_eq(_count(FactTypes.FIND_COLLECTED), 0)
	assert_not_null(_panel())
	_step_for(HookView.BACK_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.AIM)


func test_the_aim_is_worth_less_the_farther_it_lands() -> void:
	assert_eq(HookView.aim_quality(0.0, 0.5), 1.0)
	assert_almost_eq(HookView.aim_quality(0.5, 0.5), 0.5, 0.0001)
	assert_eq(HookView.aim_quality(1.0, 0.5), 0.0)
	assert_eq(HookView.aim_quality(9.0, 0.5), 0.0)


func test_a_hurt_hand_sways_more() -> void:
	var widest := {false: 0.0, true: 0.0}
	for hurt: bool in widest:
		for frame: int in 600:
			widest[hurt] = maxf(widest[hurt], HookView.sway_at(frame * FRAME, hurt).length())
	assert_gt(widest[true], widest[false] * 3.0)
	# REGRESSÃO — review of #175: the wider reach of the aim took the hurt hand's price
	# away. Aimed at the middle, a sound hand always catches and a hurt one may miss.
	var content := OldRing.content()
	var depth := content.stop(&"stop.feira.camp").layers[0].distance
	for hurt: bool in widest:
		var quality := HookView.aim_quality(depth * tan(widest[hurt]), content.find(&"find.medicine").height)
		assert_eq(quality < content.balance().hook_catch_from, hurt, "hurt: %s, worth %.2f" % [hurt, quality])


# The left click is also interact, so only the hook may hear it here.
func test_the_click_on_the_view_throws_and_does_nothing_else() -> void:
	_at_stop({})
	_aim_at(DARK)
	await wait_process_frames(2)
	var facts := Game.rules.state.facts.size()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = Vector2(_window.size) * 0.5
		click.global_position = click.position
		_window.push_input(click, true)
	assert_eq(_hook.phase, HookView.Phase.FLY)
	assert_eq(Game.rules.state.facts.size(), facts)


# A trigger held through the throw keeps reporting itself pressed: it must not
# throw again nor begin to wind by itself.
func test_a_trigger_still_held_does_not_pull_again() -> void:
	_at_stop({"hook_hold_chance": 1.0})
	_aim_at(DARK)
	Input.action_press(PULL)
	_hook.pull()
	_step_for(HookView.FLY_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.HELD)
	_hook.pull()
	_step_for(2.0)
	assert_eq(_hook._winch.progress, 0.0, "the held trigger wound")
	Input.action_release(PULL)
	_step(FRAME)
	Input.action_press(PULL)
	_hook.pull()
	_step_for(1.0)
	assert_gt(_hook._winch.progress, 0.0)


func test_something_on_the_rope_waits_for_the_player() -> void:
	_held({})
	_step_for(20.0)
	assert_eq(_hook.phase, HookView.Phase.HELD)
	assert_eq(_prompt("Leave").verb_key, "ui.stop.let_go")
	assert_true(_posts().leave())
	assert_eq(_count(FactTypes.HOOK_RELEASED), 1)
	_step_for(HookView.BACK_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.AIM)


# The one on the hook is a copy that moves, so the painting's must not show.
func test_a_find_on_the_hook_is_not_also_in_the_painting() -> void:
	_held({})
	_step(FRAME)
	assert_false((_panel() as Node3D).visible)
	assert_eq(_shown_copies(), 1)
	assert_true(_posts().leave())
	assert_eq(_shown_copies(), 0)


# REGRESSÃO — review of #56: the lens went on turning with something on the rope,
# and the rope the player has to read left the screen.
func test_the_lens_turns_only_while_aiming() -> void:
	_at_stop({"hook_hold_chance": 1.0})
	_aim_at(DARK)
	Input.action_press(&"hook_aim_left")
	var before := _lens().angles
	_lens()._process(0.1)
	assert_ne(_lens().angles, before, "it does not aim")
	_aim_at(DARK)
	before = _lens().angles
	_hook.pull()
	_lens()._process(0.5)
	assert_eq(_lens().angles, before, "it turned while the hook flew")
	_step_for(HookView.FLY_SECONDS)
	assert_eq(_hook.phase, HookView.Phase.HELD)
	_lens()._process(0.5)
	Input.action_release(&"hook_aim_left")
	assert_eq(_lens().angles, before, "it turned away from the rope")


# Card #214: held down, the rope strains to the end and is pulled back, find and all.
func test_only_holding_the_button_has_the_rope_pulled_back() -> void:
	_held({"hook_hold_chance": 0.0})
	Game.rules.state.pursuit.come(900)
	_wind_badly()
	assert_eq(_count(FactTypes.HOOK_YANKED), 1)
	assert_eq(_count(FactTypes.FIND_COLLECTED), 0)
	assert_eq(_hook.phase, HookView.Phase.HELD, "the rope left the player's hands")
	assert_lt(Game.rules.state.pursuit.distance, 900 - 40, "he heard the pull and not the crank")
	# The button is still down in the player's hand: it winds again only pressed anew.
	var left := _hook._winch.progress
	Input.action_press(PULL)
	_step_for(1.0)
	assert_eq(_hook._winch.progress, left)


func test_winding_in_bursts_brings_the_find_in_unheard() -> void:
	_held({})
	Game.rules.state.pursuit.come(900)
	assert_true(_wind_in())
	assert_eq(_count(FactTypes.HOOK_YANKED) + _count(FactTypes.HAND_HURT), 0)
	assert_eq(Game.rules.state.pursuit.distance, 900, "quiet bursts were heard")


# What something alive does to the rope is seen before the player winds.
# The review of #214: drawn before the lens turned, the hook and the rope trailed the
# winch, which goes with the lens.
func test_the_hook_is_drawn_where_the_lens_looks_this_frame() -> void:
	_at_stop({})
	_enter_hatch()
	for turn: float in [0.05, -0.05]:
		await get_tree().process_frame
		_lens().angles.y += turn
		await get_tree().process_frame
		assert_almost_eq(_hook._point, _lens().global_transform * Vector3(0.0, 0.0, -HookView.HANG), Vector3.ONE * 0.001)


func test_the_crank_clicks_while_it_turns_and_only_then() -> void:
	_held({"hook_hold_chance": 0.0})
	watch_signals(_hook)
	_step_for(0.5)
	assert_signal_not_emitted(_hook, "clicked")
	_wind_for(0.5)
	assert_signal_emitted(_hook, "clicked")


# The checklist of #214: a red of the stop showed through the iron before it.
func test_the_iron_hides_the_marked_red_behind_it() -> void:
	_held({})
	var parts := _hook.find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: MeshInstance3D) -> bool:
			return mesh.material_override is ShaderMaterial and mesh.material_override.shader == HookModel.ModelShader
	)
	assert_gt(parts.size(), 2)
	for mesh: MeshInstance3D in parts:
		assert_not_null(mesh.get_node_or_null("AccentCover"), "%s lets the red through" % mesh.name)


# As the glove's (#120): the editor would compress them the first time in 3D.
func test_the_iron_s_textures_keep_their_tones_exact_on_screen() -> void:
	for image: String in ["hook", "winch"]:
		var settings := ConfigFile.new()
		assert_eq(settings.load("res://assets/graphics/hook/%s_albedo.png.import" % image), OK)
		assert_eq(settings.get_value("params", "detect_3d/compress_to"), 0, image)
		assert_eq(settings.get_value("params", "compress/mode"), 0, image)
		assert_false(settings.get_value("params", "mipmaps/generate"), image)


func test_only_something_alive_tugs_at_the_rope() -> void:
	for alive: bool in [true, false]:
		_held({"hook_hold_chance": 1.0 if alive else 0.0})
		var tugs := 0
		for frame: int in roundi(HookView.TUG_EVERY * 3.0 / FRAME):
			_step(FRAME)
			tugs += 1 if _hook.tugged() else 0
		assert_eq(tugs > 0, alive)


# The ratchet keeps what was won: a knock takes the player from the rope, and back
# at it the rope is as far in as it was.
func test_a_knock_does_not_let_the_rope_out() -> void:
	_held({}, IgnoreVisitor.new(KNOCKER))
	_wind_for(0.6)
	var wound := _hook._winch.progress
	assert_gt(wound, 0.0)
	Knocks.everyone(Game.rules)
	Game.state_changed.emit()
	assert_false(_hook.is_out())
	Game.submit(HoldDoor.new(Game.rules.visitor_at_door()))
	Game.state_changed.emit()
	assert_eq(_hook.phase, HookView.Phase.HELD)
	assert_almost_eq(_hook._winch.progress, wound, 0.0001)


# A lost hook leaves the hatch with no use, so the player is stood up and reads
# it at the window (card #88).
func test_the_lost_hook_and_the_hurt_hand_are_told_on_the_plaque() -> void:
	for lost: bool in [true, false]:
		_held({"hook_follow_share": 0.0, "hook_lost_share": 1.0 if lost else 0.0})
		assert_false(_note().visible)
		_wind_badly()
		_step_for(HookView.BACK_SECONDS)
		assert_eq(_hook.is_out(), not lost)
		assert_eq(Game.rules.state.post, RunState.POST_HATCH if not lost else RunState.WALKING)
		if lost:
			assert_false(_posts().usable(RunState.POST_HATCH))
			assert_true(_posts().enter(RunState.POST_WINDOW))
			_step(FRAME)
		assert_true(_note().is_visible_in_tree())
		assert_eq(_note().text, "ui.stop.hook_lost" if lost else "ui.stop.hand_hurt")


func test_whoever_follows_the_rope_takes_the_screen_to_the_door() -> void:
	_held({"hook_follow_share": 1.0, "hook_lost_share": 0.0})
	_wind_badly()
	assert_eq(Game.rules.visitor_at_door(), KNOCKER)
	assert_false(_hook.is_out())
	assert_true(_seat().current)
	_step(FRAME)
	assert_false(_plaque().visible)
	# Since card #83 it knocks like anyone else: the door is ready for the
	# player, and its plaques come up once they go there.
	var door := _main.get_node("Interface/Door")
	assert_true(door.call(&"shows_visitor"))
	door.call(&"go_to_door")
	assert_true((door.get_node("Plaque") as Control).visible)


func test_the_map_pauses_the_rope_and_gives_it_back() -> void:
	_held({})
	_step(FRAME)
	Input.action_press(PULL)
	_hook.pull()
	_step(FRAME)
	var map := _main.get_node("Interface/Map") as Control
	map.show()
	assert_true(_seat().current)
	_step_for(8.0)
	assert_eq(_hook.phase, HookView.Phase.HELD)
	map.hide()
	assert_true(_lens().current)
	assert_eq(_count(FactTypes.HOOK_RELEASED), 0)


func test_the_road_puts_the_hook_away() -> void:
	for held: bool in [false, true]:
		if held:
			_held({})
		else:
			_at_stop({})
			_enter_hatch()
		Ride.take(Game, ContentFixture.GATE_NEAR)
		assert_false(_hook.is_out(), "held: %s" % held)
		assert_true(_seat().current)
		_ride_out()


# A catalog with nobody to knock, so the new run puts the hook away by taking the
# carriage off the stop, and not by a knock at the door.
func test_a_new_run_puts_the_hook_away() -> void:
	for held: bool in [false, true]:
		if held:
			_held({})
		else:
			_at_stop({})
			_enter_hatch()
		var defs := ContentFixture.region_with_stop()
		Game.content = ContentFixture.db(defs)
		ContentFixture.start_game_at_the_door(SEED + 1)
		assert_eq(Game.rules.visitor_at_door(), &"")
		_step(FRAME)
		assert_false(_hook.is_out(), "held: %s" % held)
		assert_true(_seat().current)


func test_a_run_with_something_on_the_rope_opens_on_it() -> void:
	_held({})
	_window.free()
	_open()
	_step(FRAME)
	_lens()._process(0.0)
	assert_eq(_hook.phase, HookView.Phase.HELD)
	assert_true(_lens().current)
	assert_almost_eq(_view.aimed_at(_lens()), _view.find_spot(DARK), Vector3.ONE * 0.01)
	# Card #103: the corner of a loaded run says how to let go, as in play.
	assert_eq(_prompt("Leave").verb_key, "ui.stop.let_go")
	assert_eq(_prompt("Pull").verb_key, "ui.prompt.wind")


# REGRESSÃO — review of #56: Esc and B, reached for by reflex, let the rope go and
# lost the find for the run. Esc never lets go; since card #103 leave_post does
# (B among its keys, decided by Leonardo on 19/12), and the corner says so.
func test_cancel_puts_the_hook_away_but_never_lets_the_rope_go() -> void:
	_held({})
	_stop._unhandled_input(_cancel())
	assert_eq(_hook.phase, HookView.Phase.HELD)
	assert_eq(_count(FactTypes.HOOK_RELEASED), 0)
	_at_stop({})
	_enter_hatch()
	_stop._unhandled_input(_cancel())
	assert_false(_hook.is_out())


# REGRESSÃO — review of #56: the hook the rope tore away came back whole for half
# a second, before the plaque said it was gone.
func test_a_torn_hook_does_not_come_back_on_the_rope() -> void:
	for lost: bool in [true, false]:
		_held({"hook_follow_share": 0.0, "hook_lost_share": 1.0 if lost else 0.0})
		_wind_badly()
		assert_eq(_hook.phase, HookView.Phase.BACK if lost else HookView.Phase.HELD)
		_step(FRAME)
		var rope := (_hook.get_node("Rope") as MeshInstance3D).mesh
		assert_eq(rope.get_surface_count(), 1)
		assert_eq((_hook._model.get(&"_hook") as Node3D).visible, not lost)


# REGRESSÃO — review of #56: when the core let go by itself (a day that turns),
# the screen stayed on a rope that held nothing. The knocker is let in, so the
# new day brings no knock to put the hook away instead.
func test_a_rope_the_core_let_go_is_put_away() -> void:
	_held({}, OpenDoor.new(KNOCKER))
	Game.submit(StartNextDay.new())
	assert_eq(Game.rules.visitor_at_door(), &"")
	assert_false(_hook.is_out())
	assert_eq(_count(FactTypes.HOOK_RELEASED), 1)
	# Card #103: nothing on the rope, nothing to let go of.
	_step(FRAME)
	assert_ne(_prompt("Leave").verb_key, "ui.stop.let_go", "the corner offers to let go of a rope the core let go")


# REGRESSÃO — review of #56: a run with something on the rope that came in while
# the carriage rode to the stop never took the rope up, and the plaque hid.
func test_a_held_run_swapped_in_on_the_road_takes_the_rope_up_on_arrival() -> void:
	_held({})
	var state := RunSave.from_text(RunSave.to_text(Game.rules.state))
	ContentFixture.start_game_at_the_door(SEED + 1)
	Game.submit(HoldDoor.new(KNOCKER))
	# The door holds whoever it answered for a while (card #94), and _step does
	# not run it.
	(_main.get_node("Interface/Door") as Control)._process(Portrait.departure_seconds(Game.rules, KNOCKER))
	_ride_out()
	Game.rules.fact_recorded.disconnect(Game.fact_recorded.emit)
	Game.rules.state_changed.disconnect(Game.state_changed.emit)
	Game.rules = RunRules.new(Game.content, state)
	Game.rules.fact_recorded.connect(Game.fact_recorded.emit)
	Game.rules.state_changed.connect(Game.state_changed.emit)
	Game.state_changed.emit()
	assert_false(_view.halted(), "the carriage was already at the stop")
	assert_false(_hook.is_out())
	_ride_out()
	assert_eq(_hook.phase, HookView.Phase.HELD)
	assert_true(_plaque().visible)


# REGRESSÃO — review of #56: every catch left its material in the painting, lit
# and placed every frame long after the copy was gone.
func test_the_copies_on_the_hook_leave_no_material_behind() -> void:
	_held({})
	var painting: Object = _view.get(&"_here")
	var materials: int = painting.get(&"_materials").size()
	assert_true(_posts().leave())
	_step_for(HookView.BACK_SECONDS)
	assert_eq(painting.get(&"_materials").size(), materials - 1, "the copy stayed")


# Card #103: R (leave_post) lets go of the rope, as the corner says, pushed
# through the window as a player presses it: the posts hear it before the stop.
func test_r_lets_go_of_the_rope_and_keeps_the_player_at_the_hatch() -> void:
	_held({})
	_push_key(KEY_R)
	assert_eq(_count(FactTypes.HOOK_RELEASED), 1, "R did not let go of the rope")
	assert_eq(Game.rules.state.post, RunState.POST_HATCH)


# Card #103 (docs/hud.md, section 5): RT lets someone climb at the door and pulls
# the hook at the hatch. A knock puts the hook away and stands the player up
# (HookView._refresh), and RT then, walking, must answer nothing; RT at the
# hatch only throws.
func test_rt_at_the_hatch_never_lets_anyone_climb() -> void:
	_at_stop({}, true, IgnoreVisitor.new(KNOCKER))
	_aim_at(DARK)
	_push_trigger()
	assert_eq(_hook.phase, HookView.Phase.FLY, "RT at the hatch did not throw")
	_step_for(HookView.FLY_SECONDS + HookView.BACK_SECONDS)
	Knocks.everyone(Game.rules)
	Game.state_changed.emit()
	_step(FRAME)
	assert_ne(Game.rules.visitor_at_door(), &"", "nobody knocks")
	assert_eq(Game.rules.state.post, RunState.WALKING, "the knock left the player at the hatch")
	_push_trigger()
	assert_eq(_count(FactTypes.VISITOR_CLIMBED), 0, "RT away from the door let the visitor climb")


func _push_trigger() -> void:
	for value: float in [0.6, 1.0, 0.0]:
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = JOY_AXIS_TRIGGER_RIGHT
		trigger.axis_value = value
		_window.push_input(trigger, true)


# REGRESSÃO — review of #103: with the plaque's button gone, Esc put the aim
# away and left the player at the hatch with nothing to take the hook out
# again. hook_pull takes it out, and the hatch says so.
func test_after_putting_the_aim_away_a_click_takes_the_hook_out_again() -> void:
	_at_stop({})
	_enter_hatch()
	_push_key(KEY_ESCAPE)
	assert_false(_hook.is_out())
	assert_eq(Game.rules.state.post, RunState.POST_HATCH)
	assert_false(get_tree().paused, "Esc paused instead of putting the aim away")
	_step(FRAME)
	assert_true(_prompt("Pull").visible, "nothing says how to take the hook out")
	assert_eq(_prompt("Pull").verb_key, "ui.prompt.take_hook")
	var facts := Game.rules.state.facts.size()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = Vector2(_window.size) * 0.5
		click.global_position = click.position
		_window.push_input(click, true)
	assert_eq(_hook.phase, HookView.Phase.AIM, "the click did not take the hook out")
	assert_eq(Game.rules.state.facts.size(), facts, "taking it out threw it")


func _push_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = pressed
		_window.push_input(key, true)


func _cancel() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	return event


# The knocker is held outside unless answer says otherwise.
func _at_stop(numbers: Dictionary, searched: bool = true, answer: Command = null) -> void:
	if is_instance_valid(_window):
		_window.free()
	var defs := ContentFixture.region_with_stop()
	defs.append(ContentFixture.visitor(KNOCKER))
	# One of the two the lantern shows, away from the other.
	for entry: StopFindDef in (ContentFixture.find(defs, ContentFixture.STOP) as StopDef).finds:
		if entry.find.id == DARK:
			entry.at = Vector2i(200, 200)
	var balance := ContentFixture.find(defs, &"balance.door") as BalanceDef
	balance.hook_hold_chance = 0.0
	balance.hook_hold_step = 0.0
	for number: String in numbers:
		balance.set(number, numbers[number])
	Game.content = ContentFixture.db(defs)
	assert_eq(Game.content.errors, PackedStringArray())
	ContentFixture.start_game_at_the_door(SEED)
	Game.submit(answer if answer != null else HoldDoor.new(KNOCKER))
	_open()
	Game.submit(EnterRegion.new(ContentFixture.REGION))
	_ride_out()
	Ride.take(Game, ContentFixture.GATE_NEAR)
	_ride_out()
	if searched:
		Game.submit(SearchStop.new(LANTERN))
		_step(FRAME)


func _open() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	_window = SubViewport.new()
	_window.size = WorldView.WORLD_SIZE
	_window.add_child(_main)
	add_child_autofree(_window)
	_stage = _main.get_node("WorldView/World/Carriage/Stage")
	_view = _main.get_node("WorldView/World/Carriage/StopView")
	_hook = _view.hook()
	_stop = _main.get_node("Interface/Stop")
	_posts().drives_mouse = false


func _held(numbers: Dictionary, answer: Command = null) -> void:
	_at_stop(numbers.merged({"hook_hold_chance": 1.0}), true, answer)
	_aim_at(DARK)
	_throw()
	assert_eq(_hook.phase, HookView.Phase.HELD)


# Points the lens at the middle of a find, with the sway taken out.
func _aim_at(id: StringName, off: Vector2 = Vector2.ZERO) -> void:
	if not _hook.is_out():
		_enter_hatch()
	_lens().sway = Vector2.ZERO
	_lens().angles = _view.angles_to(_view.find_spot(id)) + off
	_lens()._process(0.0)


func _throw() -> void:
	_hook.pull()
	_step_for(HookView.FLY_SECONDS)


# Holds the button until the rope is pulled back.
func _wind_badly() -> void:
	_step(FRAME)
	Input.action_press(PULL)
	_hook.pull()
	for frame: int in roundi(8.0 / FRAME):
		if _count(FactTypes.HOOK_YANKED) > 0:
			break
		_step(FRAME)
	Input.action_release(PULL)


func _wind_for(seconds: float) -> void:
	Input.action_release(PULL)
	_step(FRAME)
	Input.action_press(PULL)
	_hook.pull()
	_step_for(seconds)
	Input.action_release(PULL)


# In bursts too short to be heard. Answers whether it all came in.
func _wind_in() -> bool:
	for burst: int in 100:
		if _hook.phase != HookView.Phase.HELD:
			break
		_wind_for(0.4)
		if _hook.phase == HookView.Phase.HELD:
			_step_for(0.2)
	return _hook.phase != HookView.Phase.HELD and Game.rules.held_by() == &""


func _ride_out() -> void:
	_step_for(Stage.SET_OUT_SECONDS + 1.0)


func _step_for(seconds: float) -> void:
	for frame: int in ceili(seconds / FRAME) + 1:
		_step(FRAME)


func _step(delta: float) -> void:
	_stage._process(delta)
	_view._process(delta)
	_hook._process(delta)
	_stop._process(delta)
	_posts()._process(delta)


func _count(type: StringName) -> int:
	return Game.rules.state.facts.count(type)


func _panel() -> Node:
	for child: Node in _view.get_children():
		if child.name.begins_with("Painting"):
			for panel: Node in child.get_children():
				if panel.name == String(DARK).replace(".", "_") and not panel.is_queued_for_deletion():
					return panel
	return null


# The panels of the stop drawn with the image of the dark find.
func _shown_copies() -> int:
	var image := Game.content.find(DARK).texture
	var shown := 0
	for node: Node in _view.find_children("*", "MeshInstance3D", true, false):
		var material := (node as MeshInstance3D).material_override as ShaderMaterial
		if material != null and material.get_shader_parameter(&"image") == image:
			shown += 1 if (node as Node3D).visible and not node.is_queued_for_deletion() else 0
	return shown


func _plaque() -> Control:
	return _stop.get_node("%Plaque") as Control


func _prompt(name: String) -> KeyPrompt:
	return _stop.get_node("%" + name) as KeyPrompt


func _note() -> Label:
	return _stop.get_node("%Note") as Label


func _seat() -> Camera3D:
	return (_main.get_node("WorldView/World/Carriage/Walker") as CabinWalker).eyes


func _posts() -> CabinPosts:
	return _main.get_node("Posts") as CabinPosts


# Once the carriage, which _step leaves alone, has settled.
func _outside_cutoff() -> float:
	simulate(_main.find_child("Carriage", true, false), 60, FRAME)
	return (AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Exterior"), 0) as AudioEffectLowPassFilter).cutoff_hz


func _enter_hatch() -> void:
	assert_true(_posts().enter(RunState.POST_HATCH), "could not stop at the hatch")


func _lens() -> SeatedCamera:
	return _hook.get_node("Lens") as SeatedCamera
