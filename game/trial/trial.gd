# The trial stretch with the Apresentador (card #153): a long road, the carousel, a
# knock, and him behind the whole time. Is it frightening? Leonardo and
# Matheus answer that by playing it (card #155) before anything else of the run's
# reform is built.
#   "$G" --path . res://game/trial/trial.tscn
# A throwaway prototype on a branch that does not reach main. It plays the real
# game (game/main.tscn, brought in as a child) and breaks the contracts on purpose where a
# proper version would take weeks: the pursuit is not in the core nor in the
# save, and the run's state is set by hand here. None of it is to be merged.
# What the player has: the door opens with nobody there, to watch the road.
# A line at the top says what there is to do now, since nothing else teaches it.
# He stops while he is seen, for less at each look (game/trial/pursuer.gd). His applause tells how
# far he is and the door's dust falls with it. When he arrives he takes whoever is
# nearest his hand: who knocks, then who rides on the step, then who sits on the
# bench (card #150's scene), and with nobody left, the player.
# The mask of the carousel goes round only in the dark (StopFindDef.turns_in_the_dark).
# The stretch ends with the road that leaves the carousel, by whichever way.
# Someone spies on the player at the windows, and once at the periscope
# (game/trial/scares.gd, card #199).
# Someone walks on the roof and tries the hatch (game/trial/roof_walker.gd, card #200).
# The passenger changes unseen (restless.gd, #202) and talks when all is calm (#205); the
# carriage creaks before what comes (omen.gd, #203); whoever was left out calls (left_out.gd, #204).
# All of these only with `-- --com-sustos`.
# F3 shows the numbers to whoever tunes them (game/trial/pursuit_tuning.tres), and
# what happened, with the time of each thing, goes to user://trecho_153.log.
extends Node

enum Part { ROAD_IN, STOP, ROAD_OUT, TAKEN, OVER }

const Stage := preload("res://game/stage/stage.gd")
const Voice := preload("res://game/door/visitor_voice.gd")
const Portrait := preload("res://game/door/portrait.gd")
const MAIN := preload("res://game/main.tscn")
const LOG_FILE := "user://trecho_153.log"
const REGION := &"region.feira"
const ROAD_THERE := &"road.feira.gate_mask_theater"
const ROAD_IN := &"road.feira.mask_theater_carousel"
const CAROUSEL := &"stop.feira.carousel"
const MASK := &"find.mask"
## The middle of the carousel, in pixels of its painting.
const MASK_AT := Vector2i(315, 146)
const PASSENGER := &"visitor.lamplighter"
const KNOCKER := &"visitor.bride"
## Who spies (card #199): this one, until the player leaves someone at the door; then
## the one who was left.
const SPY := &"visitor.masked_boy"
## How nervous seeing them leaves the player at once (Scares.STARTLED_FOR): racing heart,
## short breath and a tremble.
const STARTLED := 0.92
## What the passenger says when all is calm: from so long into each part, with the
## Apresentador at least this far, in seconds, and so long after the last fright.
const TALKS: Dictionary[Part, Array] = {
	Part.ROAD_IN: [2.5, "ui.trial.talks_road"],
	Part.STOP: [6.0, "ui.trial.talks_stop"],
	Part.ROAD_OUT: [9.0, "ui.trial.talks_out"],
}
const CALM_FROM := 30.0
const CALM_AFTER := 6.0
## Seconds on each road before someone comes to a window: on the first, only after the
## player has looked back once and knows that much.
const SPY_AFTER_LOOK := Vector2(4.0, 8.0)
## Without a look back, the first road's one is called for by then all the same.
const SPY_WITHOUT_LOOK := 26.0
const SPY_ON_ROAD_OUT := Vector2(8.0, 16.0)
## Seconds on the road that leaves the stop before someone walks on the roof.
const ROOF_AFTER := Vector2(3.0, 6.0)
## Seconds the door takes to open enough for the road to be seen.
const LOOK_AFTER := 0.35
## Seconds after the first clap in which the passenger speaks of it, and tells the
## player to look, if they have not.
const HEARS_AFTER := 3.0
const INSISTS_AFTER := 15.0
## Where the eyes go to watch the road, in the open doorway, and how narrow they see.
const PEEK_FROM := Vector3(0.0, 1.45, -0.55)
const PEEK_FOV := 50.0
## Nearer than this (from 0, far, to 1, at the door), his claps bring dust down.
const DUST_FROM := 0.65
## When he takes someone unseen: how long the light is low, and how long the words
## that say who it was stay.
const DIM := 1.4
## Whoever is at the door goes in a blink of black: in the gloom alone they would
## vanish before the eyes of a player at the gap, at the periscope or just facing the
## door left ajar. Too short to be read as the player's own end.
const BLINK := 0.25
## Clicks of the ratchet in all of the rope, and how strained it is when the words
## at the top say to let go.
const TEETH := 80.0
const LET_GO_FROM := 0.35
const TOLD := 6.0
## The same after the bench's scene, which already showed it.
const TOLD_AFTER_SCENE := 3.0
## Seconds the stretch waits for a moment in which the scene can play (the player
## on the way to a seat, a rider not yet on theirs) before taking them unseen.
const PATIENCE := 4.0
## How long the player's own end takes: the door opens, the dark, the words.
const TAKEN_DARK := 2.6
const TAKEN_END := 4.2

@export var tuning: PursuitTuning

var part := Part.ROAD_IN
var pursuer: Pursuer
var peeking := false

var _peeked := 0.0
var _until_clap := 1.0
var _time := 0.0
var _at_stop := 0.0
var _knocked := false
# When the mask was taken, in seconds at the stop.
var _mask_at := INF
var _waited := 0.0
var _taken_time := 0.0
var _was_flame := true
var _taking := false
# The chance and the step of something holding the rope, to give back.
var _hold_was := Vector2.ZERO
var _dim_left := 0.0
var _told_left := 0.0
var _taken_name := ""
var _goal := Label.new()
# Only for the name of its key, which the goal says.
var _lantern_key := KeyPrompt.make(&"lantern", "")
var _peek_spot := Marker3D.new()
var _figure := PursuerFigure.new()
var _roadside := TrialRoadside.new()
var _numbers := Label.new()
var _voice: Voice = Voice.new()
var _said: Dictionary[String, bool] = {}
var _silence := 0.0
var _music := ChaseMusic.new()
var _nerves := Nerves.new()
var _spy := SPY
# Seconds to the next one at a window: INF while nothing has called for it.
var _until_spy := INF
var _spied: Array[Part] = []
# The same for the steps on the roof.
var _until_roof := INF
var _roofed := false
# Whom the player left at the door, and how long this part and the calm have lasted.
var _left_out := &""
var _part_was := Part.ROAD_IN
var _in_part := 0.0
var _calm := CALM_AFTER
var _knock_warned := false
# Straight to the chase (-- --perto): he starts near and is heard at once.
var _near_from := 45.0 if "--perto" in OS.get_cmdline_user_args() else 0.0
var _until_click := 0.0
var _wound_for := 0.0
var _corner := KeyPrompt.make(&"leave_post", "ui.trial.stop_peeking")
var _set_off := KeyPrompt.make(&"map_toggle", "ui.trial.set_off")

# First of all of them: the others are found inside it.
@onready var _main: Node = _open_the_game()
@onready var _winch := Winch.new(tuning)
@onready var _heard := PursuerSounds.new(tuning)
@onready var _carriage: Node3D = $Main/WorldView/World/Carriage
@onready var _stage: Stage = $Main/WorldView/World/Carriage/Stage
@onready var _view: StopView = $Main/WorldView/World/Carriage/StopView
@onready var _taken_scene: TakenScene = $Main/WorldView/World/Carriage/TakenScene
@onready var _riders: BenchRiders = $Main/WorldView/World/Carriage/BenchRiders
@onready var _sounds: GameSounds = $Main/WorldView/World/Carriage/Sounds
@onready var _walker: CabinWalker = $Main/WorldView/World/Carriage/Walker
@onready var _posts: CabinPosts = $Main/Posts
@onready var _interface: CanvasLayer = $Main/Interface
@onready var _scares := Scares.new(_walker, _view, _sounds, _carriage.get_node("Cabin/Lantern") as Node3D)
@onready var _roof := RoofWalker.new(_walker, _sounds)
@onready var _omen := Omen.new(_carriage, _sounds)
@onready var _restless := Restless.new(_riders, _walker)
@onready var _calls := LeftOut.new()
@onready var _map: Control = $Main/Interface/Map
@onready var _end: Control = $Curtain/End
@onready var _end_text: Label = $Curtain/End/Lines/Text
@onready var _again: KeyPrompt = $Curtain/End/Lines/Again


# The game's scenes come in only now, to a run already on its way with the passenger
# on the bench. Not in _enter_tree: opened straight from the command line, this
# scene enters the tree before the Game autoload has its catalog.
func _open_the_game() -> Node:
	Stage.ride_seconds = tuning.road_seconds
	_lay_the_run()
	var main := MAIN.instantiate()
	add_child(main)
	move_child(main, 0)
	return main


func _exit_tree() -> void:
	Stage.ride_seconds = Stage.RIDE_SECONDS
	var stop := Game.content.stop(CAROUSEL)
	if stop != null:
		stop.finds = stop.finds.filter(func(entry: StopFindDef) -> bool: return not entry.turns_in_the_dark)
	Game.content.balance().hook_hold_chance = _hold_was.x
	Game.content.balance().hook_hold_step = _hold_was.y
	_mute(false)


func _ready() -> void:
	# After the posts, which write the sight's words every frame.
	process_priority = 10
	pursuer = Pursuer.new(tuning)
	if _near_from > 0.0:
		tuning = tuning.duplicate()
		tuning.claps_after = 1.0
		pursuer.distance = _near_from
	add_child(_music)
	add_child(_nerves)
	_carriage.add_child(_scares)
	_scares.noted.connect(_note)
	_scares.found_the_light.connect(_put_the_light_out)
	_carriage.add_child(_roof)
	_roof.build(_carriage.get_node("Cabin/Hatch") as Node3D, _carriage.get(&"_dust") as CPUParticles3D)
	_roof.noted.connect(_note)
	_roof.broke_in.connect(_on_broken_in)
	_carriage.add_child(_restless)
	_restless.noted.connect(_note)
	_carriage.add_child(_calls)
	_calls.called.connect(_on_called)
	_view.periscope_moved.connect(_on_periscope_moved)
	_view.turn_seconds = tuning.turn_seconds
	_view.hook().give_winch(_winch)
	_winch.yanked.connect(_on_yanked)
	_peek_spot.position = PEEK_FROM
	_peek_spot.set_meta(&"fov", PEEK_FOV)
	_carriage.add_child(_peek_spot)
	_carriage.add_child(_figure)
	_carriage.add_child(_roadside)
	_roadside.build(Game.content.region(REGION).stage)
	_figure.add_child(_heard)
	_figure.stamped.connect(_heard.stamp)
	_figure.dragged.connect(_heard.drag)
	_figure.cracked.connect(_heard.crack)
	_figure.dropped.connect(_on_dropped)
	add_child(_voice)
	_numbers.position = Vector2(8.0, 8.0)
	_numbers.visible = false
	$Curtain.add_child(_numbers)
	$Curtain.move_child(_numbers, 0)
	for prompt: KeyPrompt in [_corner, _set_off]:
		prompt.theme = _again.theme
		prompt.visible = false
		_interface.add_child(prompt)
	_goal.theme = _again.theme
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_goal.add_theme_constant_override(&"outline_size", 4)
	_interface.add_child(_goal)
	_lantern_key.modulate.a = 0.0
	_interface.add_child(_lantern_key)
	# Hung, it had to be found and picked up before its key did anything, which
	# nothing on the screen said.
	_posts.call(&"_set_lantern_in_hand", true)
	# The corner says it at the stop; the game's own hint would say it on the road,
	# where the map does nothing here.
	_interface.get_node("MapHint").process_mode = Node.PROCESS_MODE_DISABLED
	_taken_scene.ended.connect(_on_scene_ended)
	Game.fact_recorded.connect(_on_fact)
	Game.submit(TravelRoad.new(ROAD_IN))
	_hold_back_the_road()
	_note("começo")


func _process(delta: float) -> void:
	_time += delta
	if part == Part.OVER:
		return
	_be_warned(delta)
	_be_walked_over(delta)
	_be_spied_on(delta)
	_be_with_the_passenger(delta)
	_be_called(delta)
	_be_nervous(delta)
	if part == Part.TAKEN:
		_end_the_player(delta)
		return
	_watch_the_road()
	if part == Part.OVER:
		return
	_bring_the_light_back(delta)
	if peeking:
		_peeked += delta
		if Game.rules.visitor_at_door() != &"" or _map.visible:
			stop_peeking()
	if not _taking:
		var dark := not Game.rules.lantern_burns()
		pursuer.noise = _winch.noise()
		pursuer.advance(delta, looking(), dark)
		_figure.haste = pursuer.haste(dark)
		_applaud(delta)
		_passenger_speaks(dark)
		if part == Part.STOP:
			_be_at_the_stop(delta)
		if pursuer.arrived():
			_take_someone(delta)
			if part == Part.TAKEN:
				return
	_figure.visible = not _taking
	_heard.seconds = pursuer.distance
	_heard.hushed = _taking or _silence > 0.0 or _scares.hush > 0.0 or _time < tuning.claps_after
	_music.follow(pursuer.nearness(), pursuer.bowing(), _heard.hushed or pursuer.distance < 0.5, delta)
	_figure.eyes = PEEK_FROM
	_figure.watched = looking()
	if peeking:
		_peek_spot.rotation.x = lerpf(_peek_spot.rotation.x, _figure.below(), 1.0 - exp(-3.0 * delta))
		_walker.set(&"_spot", _peek_spot.global_transform)
	_figure.ground_speed = _stage.pace() * Stage.TOP_SPEED
	_roadside.visible = peeking
	_roadside.slide(_stage.traveled)
	_figure.show_at(pursuer.distance, pursuer.bowing(), delta)
	_show_words()
	_watch_the_lantern()
	_click(delta)


# Never with someone at the door: it would pass for a clue about them.
func _be_spied_on(delta: float) -> void:
	_scares.allowed = part != Part.TAKEN and not _taking and _dim_left <= 0.0 and _waited <= 0.0 and not _map.visible and _nobody_at_door() and not _roof.busy()
	if not _scares.allowed:
		_scares.call_off()
	if not _spied.has(part):
		if part == Part.ROAD_IN and not peeking and (pursuer.bows_given > 0 or _time >= SPY_WITHOUT_LOOK):
			_spied.append(part)
			_until_spy = randf_range(SPY_AFTER_LOOK.x, SPY_AFTER_LOOK.y)
		elif part == Part.ROAD_OUT:
			_spied.append(part)
			_until_spy = randf_range(SPY_ON_ROAD_OUT.x, SPY_ON_ROAD_OUT.y)
	_until_spy -= delta
	if _until_spy <= 0.0 and _scares.allowed and _scares.rest <= 0.0:
		_until_spy = INF
		_warn(func() -> void: _scares.send(_spy))
	_scares.advance(delta)


# One at a time with whoever spies, and never at a stop: the hatch is the hook's there.
func _be_walked_over(delta: float) -> void:
	if part == Part.TAKEN or part == Part.STOP or _taking or _waited > 0.0:
		if _roof.busy():
			_roof.call_off()
		return
	if part == Part.ROAD_OUT and not _roofed and _scares.on:
		_roofed = true
		_until_roof = randf_range(ROOF_AFTER.x, ROOF_AFTER.y)
	_until_roof -= delta
	if _until_roof <= 0.0 and _scares.rest <= 0.0:
		_until_roof = INF
		_warn(func() -> void: _roof.come(_spy))
	_roof.held = can_hold_the_hatch() and Input.is_action_pressed(&"interact")
	_roof.advance(delta)


# What comes, after the carriage has felt it; with the scares off, at once.
func _warn(what: Callable) -> void:
	if not _scares.on:
		what.call()
		return
	_omen.of(what)
	_note("a carruagem avisa")


func _be_warned(delta: float) -> void:
	if part == Part.TAKEN or _taking:
		_omen.call_off()
	_omen.advance(delta)


func _be_with_the_passenger(delta: float) -> void:
	if part != _part_was:
		_part_was = part
		_in_part = 0.0
	_in_part += delta
	var quiet := _nobody_at_door() and not _omen.busy() and not _roof.busy() and _scares.window == Scares.AtWindow.NOBODY and _scares.startled <= 0.0 and not _taking
	_calm = _calm + delta if quiet else 0.0
	if _taking or part == Part.TAKEN or not _scares.on:
		_restless.undo()
		return
	_restless.allowed = quiet and _waited <= 0.0
	_restless.advance(delta)
	if not TALKS.has(part) or _calm < CALM_AFTER or _in_part < TALKS[part][0] or pursuer.distance < CALM_FROM or peeking or _map.visible or _view.hook().phase == HookView.Phase.WIND:
		return
	# The first is for before the claps.
	if part == Part.ROAD_IN and _time >= tuning.claps_after or (_interface.get_node("JourneyCaption") as Control).visible:
		return
	_say(TALKS[part][1])
	var rider := _riders.rider_of(PASSENGER)
	if rider != null:
		rider.look_for(4.0)


func _be_called(delta: float) -> void:
	if part != Part.ROAD_OUT or _left_out == &"" or not _scares.on:
		if _calls.playing:
			_calls.stop()
		return
	var there := Game.rules.state.visitors[_left_out].place != VisitorInstance.LOST
	_calls.advance(delta, Game.content.visitor(_left_out).voice, there and not _taking and not _roof.busy() and _nobody_at_door() and _scares.window == Scares.AtWindow.NOBODY)


func _on_called() -> void:
	_note("quem ficou de fora chamou")
	_interface.get_node("JourneyCaption").call(&"_show", "ui.trial.calls")


## Whether the sight is on the hatch while someone shoves it.
func can_hold_the_hatch() -> bool:
	if not _roof.wants_hands() or peeking or _map.visible or _posts.post() != RunState.WALKING or not _walker.settled() or _walker.seated:
		return false
	var aimed := _walker.aimed()
	return aimed != null and aimed.get_meta(&"use", &"") == RunState.POST_HATCH


func _on_broken_in() -> void:
	_scares.frighten()
	_put_the_light_out()
	_carriage.call(&"tremble", 1.0, false)


func _put_the_light_out() -> void:
	if Game.rules.lantern_burns():
		Game.submit(PutOutLantern.new())


func _on_periscope_moved() -> void:
	if part == Part.STOP and _nobody_at_door():
		_scares.meet_at_the_lens(_spy)


# Before he is first heard the player knows of nothing to fear.
func _be_nervous(delta: float) -> void:
	var fear := 0.0
	if _time >= tuning.claps_after:
		var strain := _winch.strain if _view.hook().phase == HookView.Phase.WIND else 0.0
		fear = Nerves.wanted(pursuer.nearness(), pursuer.bowing(), not Game.rules.lantern_burns(), strain, _taking or _dim_left > 0.0 or part == Part.TAKEN)
	if _scares.startled > 0.0:
		fear = maxf(fear, STARTLED)
		_nerves.level = maxf(_nerves.level, STARTLED)
	# The breath under the gasp is held in: two at once would be two people.
	_nerves.follow(fear, not _nobody_at_door() or _scares.hush > 0.0, delta)
	_nerves.shake(_walker.eyes)


# Before the game hears it: the posts would use the door the sight is on.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F3:
		_numbers.visible = not _numbers.visible
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F4:
		_nerves.on = not _nerves.on
		_note("nervosismo %s" % ("ligado" if _nerves.on else "desligado"))
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F5:
		_until_spy = 0.0
		_scares.rest = 0.0
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F6:
		_until_roof = 0.0
		_scares.rest = 0.0
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_F7:
		_restless.hurry()
	elif part == Part.OVER:
		if event.is_action_pressed(&"interact"):
			get_viewport().set_input_as_handled()
			_play_again()
		elif not event.is_action_pressed(&"pause") and not event is InputEventMouse:
			get_viewport().set_input_as_handled()
	elif _taking or part == Part.TAKEN:
		if event.is_action_pressed(&"map_toggle") or event.is_action_pressed(&"lantern"):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"map_toggle") and part != Part.STOP and not _map.visible:
		get_viewport().set_input_as_handled()
	elif peeking and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"leave_post")):
		get_viewport().set_input_as_handled()
		stop_peeking()
	elif event.is_action_pressed(&"interact") and can_peek():
		get_viewport().set_input_as_handled()
		peek()


## Whether the player sees the road now, so that he knows he is seen.
func looking() -> bool:
	return peeking and _peeked >= LOOK_AFTER


## Whether the sight is on the door with nobody there to answer.
func can_peek() -> bool:
	if peeking or _taking or _posts.covered or _posts.post() != RunState.WALKING or not _walker.settled() or _walker.seated:
		return false
	var aimed := _walker.aimed()
	return aimed != null and aimed.get_meta(&"use", &"") == RunState.POST_DOOR and not _posts.can_use(aimed) and _nobody_at_door()


func peek() -> void:
	peeking = true
	_peeked = 0.0
	_peek_spot.rotation.x = 0.0
	_walker.lock_to(_peek_spot)
	_carriage.set(&"staged_look", true)
	# What his last clap brought down would fall between the eyes and the road.
	(_carriage.get(&"_dust") as Node3D).hide()
	# Lowered as for the map: held up, the lantern hides a third of the road.
	_carriage.set(&"hands_on_map", true)
	_note("olhou para trás, ele a %.0f s" % pursuer.distance)


func stop_peeking() -> void:
	if not peeking:
		return
	peeking = false
	_walker.unlock()
	_carriage.set(&"staged_look", false)
	(_carriage.get(&"_dust") as Node3D).show()
	_carriage.set(&"hands_on_map", _map.visible)
	_note("fechou a porta depois de %.1f s" % _peeked)


func _nobody_at_door() -> bool:
	return Game.rules.visitor_at_door() == &"" and not _interface.get_node("Door").call(&"shows_visitor")


# The run by hand: the Feira without its siege, dry so the applause is heard, the
# passenger on the bench, one more in the world to knock, and the mask to win.
func _lay_the_run() -> void:
	# In the catalog in memory only, and out of it as the stretch goes.
	var entry := StopFindDef.new()
	entry.find = Game.content.find(MASK)
	entry.at = MASK_AT
	entry.turns_in_the_dark = true
	Game.content.stop(CAROUSEL).finds.append(entry)
	# The tug of the rope is one more thing to learn, and it is not what is on trial.
	var balance := Game.content.balance()
	_hold_was = Vector2(balance.hook_hold_chance, balance.hook_hold_step)
	balance.hook_hold_chance = 0.0
	balance.hook_hold_step = 0.0
	Game.start_run(Game.new_seed())
	Game.submit(EnterRegion.new(REGION))
	var state := Game.rules.state
	state.weather = RunState.WEATHER_DRY
	state.next_lightning = RunState.NO_LIGHTNING
	state.regions[REGION].siege_stop = &""
	state.regions[REGION].finds[CAROUSEL][MASK] = true
	for visitor: VisitorInstance in state.visitors.values():
		visitor.place = VisitorInstance.LOST
	state.visitors[PASSENGER].nature = VisitorInstance.HUMAN
	state.visitors[PASSENGER].tells.clear()
	# In by the door, as in any run: only so the core counts them as travelling.
	state.visitors[PASSENGER].knock_again()
	Game.submit(OpenDoor.new(PASSENGER))
	state.visitors[KNOCKER].place = VisitorInstance.AWAY
	Game.submit(TravelRoad.new(ROAD_THERE))
	_hold_back_the_road()


# The stretch says when someone knocks, not the road.
func _hold_back_the_road() -> void:
	Game.rules.state.next_knock = RunState.NO_KNOCK


func _watch_the_road() -> void:
	if part == Part.ROAD_IN and _view.halted():
		part = Part.STOP
		_note("chegou ao carrossel, ele a %.0f s" % pursuer.distance)
	elif part == Part.ROAD_OUT and not _stage.riding and not _someone_is_going():
		var with_mask := Game.rules.state.facts.count(FactTypes.FIND_COLLECTED, {"find": MASK}) > 0
		_finish("ui.trial.end_with_mask" if with_mask else "ui.trial.end_without_mask")


# The end waits for it: in Leonardo's game (22/12) the road ran out 0.3 s after he took
# the lamplighter, and its words covered the scene. It waits too for the words that say
# who was taken to be read, and while he is at the door and the scene cannot begin
# yet (_waited).
func _someone_is_going() -> bool:
	return _taking or _told_left > 0.0 or _waited > 0.0


func _be_at_the_stop(delta: float) -> void:
	_at_stop += delta
	# Whoever it is, and never later for it: quick with the mask, the knock comes unannounced.
	if not _knocked and not _knock_warned and _at_stop >= tuning.knock_after - Omen.WARNS:
		_knock_warned = true
		if not _omen.busy():
			_warn(func() -> void: pass)
	if not _knocked and _at_stop >= minf(tuning.knock_after, _mask_at + tuning.knock_after_mask):
		_knocked = true
		Game.rules.state.next_knock = Game.rules.state.time_of_day + 1


func _on_fact(fact: Fact) -> void:
	match fact.type:
		FactTypes.ROAD_TRAVELLED:
			if part == Part.STOP:
				part = Part.ROAD_OUT
				_note("partiu, ele a %.0f s, depois de %.0f s na parada" % [pursuer.distance, _at_stop])
				pursuer.left_behind()
				_hold_back_the_road.call_deferred()
		FactTypes.VISITOR_KNOCKED:
			_note("bateram na porta")
		FactTypes.DOOR_OPENED, FactTypes.DOOR_FORCED, FactTypes.VISITOR_CLIMBED, FactTypes.DOOR_HELD, FactTypes.VISITOR_IGNORED:
			_note("quem bateu: %s" % fact.type)
			if fact.type == FactTypes.VISITOR_IGNORED or fact.type == FactTypes.DOOR_HELD:
				_spy = KNOCKER
				_left_out = KNOCKER
		FactTypes.HOOK_THROWN:
			_note("lançou o gancho")
		FactTypes.FIND_COLLECTED:
			_note("pescou %s, com %.0f s de manivela ao todo" % [fact.args["find"], _wound_for])
			if fact.args["find"] == String(MASK):
				pursuer.angry = true
				_mask_at = _at_stop
				_silence = tuning.silence_in_anger
		FactTypes.FIND_LOST:
			_note("perdeu %s" % fact.args["find"])


# A tooth of the ratchet at a time, louder the faster it goes.
func _click(delta: float) -> void:
	if _view.hook().phase == HookView.Phase.WIND:
		_wound_for += delta
	_until_click -= delta * _winch.speed * TEETH / tuning.wind_seconds
	if _winch.speed <= 0.0:
		_until_click = 0.0
	elif _until_click <= 0.0:
		_until_click = 1.0
		_heard.ratchet(_winch.speed)


func _on_dropped() -> void:
	_heard.slam()
	_carriage.call(&"tremble", 1.0, false)


func _on_yanked() -> void:
	_note("a corda foi puxada de volta, ele a %.0f s" % pursuer.distance)
	pursuer.heard_the_yank()
	_heard.yank()
	_say("ui.trial.says_rope")


# The one on the bench says what the goal cannot: what it is to have him behind.
func _passenger_speaks(dark: bool) -> void:
	var heard_for := _time - tuning.claps_after
	if heard_for >= HEARS_AFTER:
		_say("ui.trial.says_claps")
	if part == Part.ROAD_IN and heard_for >= INSISTS_AFTER and pursuer.bows_given == 0:
		_say("ui.trial.says_look")
	if dark and part == Part.STOP:
		_say("ui.trial.says_dark")
	if pursuer.angry and _silence <= 0.0:
		_say("ui.trial.says_mask")


# Each line once, by the passenger, while they are there to say it.
func _say(key: String) -> void:
	if _said.has(key) or not Game.rules.travellers(VisitorInstance.INSIDE).has(PASSENGER):
		return
	_said[key] = true
	_interface.get_node("JourneyCaption").call(&"_show", key)
	_voice.say(tr(key), Game.content.visitor(PASSENGER).voice, Portrait.LETTER_TIME)
	_note("o acendedor falou: %s" % key)


func _applaud(delta: float) -> void:
	_silence = maxf(_silence - delta, 0.0)
	if _time < tuning.claps_after or _silence > 0.0:
		_until_clap = 0.0
		return
	_until_clap -= delta
	var every := pursuer.seconds_between_claps()
	if every == INF:
		_until_clap = 0.6
		return
	if _until_clap > 0.0:
		_until_clap = minf(_until_clap, every)
		return
	_until_clap = every
	var near := pursuer.nearness()
	_figure.clap = 1.0
	_heard.clap(near)
	_carriage.call(&"tremble", lerpf(tuning.tremble_far, tuning.tremble_near, near), not peeking and near > DUST_FROM)


# He has arrived: whoever is nearest his hand goes.
func _take_someone(delta: float) -> void:
	var at_door := Game.rules.visitor_at_door()
	if at_door != &"":
		_note("levou quem batia: %s" % at_door)
		_stop_waiting()
		_dim_the_light()
		_carriage.set(&"blackout", true)
		# The carriage has already drawn its light for this frame, and the figure goes now.
		_carriage.call(&"_process", 0.0)
		_lose(at_door)
		return
	var on_step := Game.rules.travellers(VisitorInstance.ON_STEP)
	if not on_step.is_empty():
		_note("levou do estribo: %s" % on_step[0])
		_stop_waiting()
		_dim_the_light()
		_lose(on_step[0])
		return
	var inside := Game.rules.travellers(VisitorInstance.INSIDE)
	if inside.is_empty():
		_note("levou o jogador")
		_clear_the_screen()
		_goal.hide()
		_set_off.hide()
		_corner.hide()
		# Nothing between the player and him.
		_carriage.set(&"hands_on_map", true)
		part = Part.TAKEN
		_music.stop()
		_taken_time = 0.0
		return
	_clear_the_screen()
	_waited += delta
	for visitor_id: StringName in inside:
		if _taken_scene.play(visitor_id):
			_note("levou do banco: %s" % visitor_id)
			_taking = true
			_waited = 0.0
			_lose(visitor_id)
			return
	if _waited >= PATIENCE:
		_waited = 0.0
		_note("levou sem cena: %s" % inside[0])
		_lose(inside[0])
		_give_back_the_screen()


# He took someone else while the bench's scene could not begin: the screen it had
# cleared goes back, and the road may end.
func _stop_waiting() -> void:
	if _waited > 0.0:
		_waited = 0.0
		_give_back_the_screen()


# He takes the one outside, with no scene to show it: the light sinks, and there is a
# scream. Not all black for as long as this: Leonardo took it for his own end (22/12).
func _dim_the_light() -> void:
	_dim_left = DIM
	_carriage.set(&"dimmed", true)
	_sounds.play(GameSounds.SCREAM, GameSounds.BEHIND)


func _bring_the_light_back(delta: float) -> void:
	_told_left = maxf(_told_left - delta, 0.0)
	if _dim_left <= 0.0:
		return
	_dim_left -= delta
	if _dim_left <= DIM - BLINK:
		_carriage.set(&"blackout", false)
	if _dim_left <= 0.0:
		_carriage.set(&"dimmed", false)
		_say("ui.trial.says_taken")


func _lose(visitor_id: StringName) -> void:
	_taken_name = Game.content.visitor(visitor_id).name_key
	_told_left = TOLD
	Game.rules.state.visitors[visitor_id].place = VisitorInstance.LOST
	Game.state_changed.emit()
	pursuer.took_someone()


# What the player had open goes: the map, the gap, the hook, the post.
func _clear_the_screen() -> void:
	stop_peeking()
	_map.hide()
	_view.hook().leave()
	_posts.leave(true)
	if _walker.seated or _walker.crouched:
		_walker.get_up()
	_posts.crosshair.hide()
	for name_: String in ["Door", "Stop"]:
		(_interface.get_node(name_) as Control).hide()
	_hint(false)
	_posts.set_process(false)
	_posts.set_process_unhandled_input(false)


# The lantern's hint shows itself every frame.
func _hint(on: bool) -> void:
	var hint := _interface.get_node("LanternHint") as Control
	hint.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	hint.hide()


func _give_back_the_screen() -> void:
	for name_: String in ["Door", "Stop"]:
		(_interface.get_node(name_) as Control).show()
	_hint(true)
	_posts.set_process(true)
	_posts.set_process_unhandled_input(true)


func _on_scene_ended() -> void:
	_taking = false
	_told_left = TOLD_AFTER_SCENE
	_give_back_the_screen()


# Nobody left: the eyes go to the door, it opens on him, and the light goes.
func _end_the_player(delta: float) -> void:
	_taken_time += delta
	_walker.walking = false
	_carriage.set(&"staged_door", true)
	_carriage.set(&"staged_flame", true)
	_figure.show_at(0.0, false, delta)
	_figure.visible = true
	var way := _figure.global_position + Vector3.UP * 1.9 - _walker.eyes.global_position
	var share := 1.0 - exp(-4.0 * delta)
	_walker.angles = Vector2(
		lerpf(_walker.angles.x, atan2(way.y, Vector2(way.x, way.z).length()), share),
		lerp_angle(_walker.angles.y, atan2(-way.x, -way.z), share)
	)
	if _taken_time >= TAKEN_DARK and not _carriage.get(&"blackout"):
		_carriage.set(&"blackout", true)
		_sounds.play(GameSounds.LANTERN_OUT)
	if _taken_time >= TAKEN_END:
		_finish("ui.trial.end_taken")


func _finish(text: String) -> void:
	part = Part.OVER
	_music.stop()
	_nerves.quiet()
	_scares.quiet()
	_roof.call_off()
	stop_peeking()
	_clear_the_screen()
	_walker.walking = false
	_figure.hide()
	_corner.hide()
	_goal.hide()
	_set_off.hide()
	_end_text.text = text
	_end.show()
	_mute(true)
	# The clock is under the game and would go on.
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	_note("fim: %s" % text)


func _mute(silent: bool) -> void:
	for bus: StringName in [&"Exterior", &"Interior", &"Door"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), silent)


func _play_again() -> void:
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


func _show_words() -> void:
	var peekable := can_peek()
	if peekable:
		_posts.crosshair.lit = true
		_posts.crosshair.verb_key = "ui.trial.peek"
	elif can_hold_the_hatch():
		_posts.crosshair.lit = true
		_posts.crosshair.verb_key = "ui.trial.hold_hatch"
	if peeking:
		_posts.crosshair.hide()
	_corner.visible = peeking
	_set_off.visible = part == Part.STOP and not peeking and not _taking and not _map.visible and _posts.post() == RunState.WALKING and _nobody_at_door()
	var room := (_corner.get_parent() as CanvasLayer).get_viewport().get_visible_rect().size
	_corner.position = room - _corner.get_combined_minimum_size() - Vector2(13.0, 13.0)
	if _posts.shows_lantern_key():
		# The lantern's own hint has the corner.
		_corner.position.y -= _corner.size.y + 4.0
	_set_off.position = Vector2(13.0, room.y - _set_off.get_combined_minimum_size().y - 13.0)
	_goal.visible = not _taking and not _map.visible and not _scares.has_the_screen()
	_goal.text = goal()
	# At a post of the stop its name has the first line.
	_goal.position = Vector2(60.0, 8.0 if _posts.post() == RunState.WALKING else 24.0)
	_goal.size = Vector2(room.x - 120.0, 0.0)
	if _numbers.visible:
		_numbers.text = "%s  %.0f s\nele a %.1f s%s\nreverências %d de %d\nnervosismo %.2f" % [
			Part.keys()[part], _time, pursuer.distance, "  (reverência)" if pursuer.bowing() else "",
			pursuer.bows_given, tuning.bow_seconds.size(), _nerves.level,
		]


## What there is to do now, already in the player's language.
func goal() -> String:
	if _told_left > 0.0:
		return tr("ui.trial.goal_taken").format({"who": tr(_taken_name)})
	if not _nobody_at_door():
		return tr("ui.trial.goal_knock")
	if _roof.wants_hands():
		return tr("ui.trial.goal_hatch")
	if peeking:
		return tr("ui.trial.goal_bowing" if pursuer.bowing() else "ui.trial.goal_not_bowing")
	if part == Part.ROAD_IN and _time < tuning.claps_after and pursuer.bows_given == 0:
		return ""
	if part == Part.ROAD_IN:
		return tr("ui.trial.goal_look" if pursuer.bows_given == 0 else "ui.trial.goal_road")
	if part == Part.ROAD_OUT:
		return tr("ui.trial.goal_road_angry" if pursuer.angry else "ui.trial.goal_road_out")
	if Game.rules.state.facts.count(FactTypes.FIND_COLLECTED, {"find": MASK}) > 0:
		return tr("ui.trial.goal_leave")
	if not Game.rules.has_hook():
		return tr("ui.trial.goal_leave_without")
	if _view.hook().phase == HookView.Phase.WIND:
		return tr("ui.trial.goal_let_go" if _winch.strain > LET_GO_FROM else "ui.trial.goal_wind")
	if _view.hook().is_out():
		return tr("ui.trial.goal_throw")
	if Game.rules.lantern_burns():
		return tr("ui.trial.goal_put_out").format({"key": _lantern_key.key_name()})
	return tr("ui.trial.goal_fish")


func _watch_the_lantern() -> void:
	var burns := Game.rules.lantern_burns()
	if burns != _was_flame:
		_note("acendeu a lanterna" if burns else "apagou a lanterna")
	_was_flame = burns


# For card #155: when they looked back, whether they put the lantern out, how long
# each part really took.
func _note(what: String) -> void:
	var line := "%6.1f  %s" % [_time, what]
	print(line)
	var file := FileAccess.open(LOG_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	if what == "começo":
		file.store_line("---- %s" % Time.get_datetime_string_from_system(false, true))
	file.store_line(line)
