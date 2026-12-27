# The trial of going down at the broken cart (card #216): the player chooses who
# minds the door, goes down with the lantern on a rope, rummages four places with the
# Apresentador coming, and has to knock to be let back in. Is it frightening, or do
# they clean the place in peace? Leonardo and Matheus answer that by playing it.
#   "$G" --path . res://game/trial/trial.tscn
# A prototype that nothing in the game opens: Matheus played it and took the idea
# (27/12), and the run gets its own version later (docs/arquitetura.md, section 7). It
# plays the real game (game/main.tscn, brought in as a child) halted at the cart, and
# breaks the contracts on purpose where a proper version would take weeks: nothing out
# there is in the core nor in the save, the finds do not go to the hold, and the game's
# clock is held.
# F3 shows the numbers, and what happened, with the time of each thing, goes to
# user://descer_216.log: how long the choice took and what was left unsearched are what
# the card asks.
extends Node

enum Part { INSIDE, CHOOSING, OUT, KNOCKING, BACK, OVER }

const MAIN := preload("res://game/main.tscn")
const Voice := preload("res://game/door/visitor_voice.gd")
const Portrait := preload("res://game/door/portrait.gd")
const Carriage := preload("res://game/carriage/carriage.gd")
const LOG_FILE := "user://descer_216.log"
const REGION := &"region.feira"
const ROAD := &"road.feira.to_wreck"
const STOP := &"stop.feira.wreck"
const GO_DOWN := &"trial_go_down"
const FINDS: Dictionary[String, String] = {
	"ui.trial.find.oil": "lamp_oil", "ui.trial.find.page": "page", "ui.trial.find.rope": "rope",
	"ui.trial.find.candles": "candles", "ui.trial.find.food": "food", "ui.trial.find.medicine": "medicine",
}
const RUMMAGE: Dictionary[String, AudioStream] = {
	"crate": preload("res://assets/audio/yard/rummage_crate.wav"),
	"cart": preload("res://assets/audio/yard/rummage_cart.wav"),
	"straw": preload("res://assets/audio/yard/rummage_straw.wav"),
	"chest": preload("res://assets/audio/yard/rummage_chest.wav"),
}
const TAKES: Dictionary[String, AudioStream] = {
	"ui.trial.find.oil": preload("res://assets/audio/yard/find_bottle.wav"),
	"ui.trial.find.medicine": preload("res://assets/audio/yard/find_bottle.wav"),
	"ui.trial.find.page": preload("res://assets/audio/road/paper.wav"),
	"ui.trial.find.rope": preload("res://assets/audio/hook/rope.wav"),
	"ui.trial.find.food": preload("res://assets/audio/cabin/cloth.wav"),
	"ui.trial.find.candles": preload("res://assets/audio/yard/find_small.wav"),
}
## His feet on the dirt: seconds between two, and how near they are heard.
const HIS_STEPS := 1.15
## The fear: how much of it the ground outside is worth, and from how near he adds to it.
const AFRAID := 0.22
const AFRAID_WITHIN := 26.0
## The rope creaks past this much of it, and not again for so many seconds.
const ROPE_CREAKS := 0.9
const CREAK_AGAIN := 3.2
## On a knock, whoever is inside walks to the door.
const COMES_IN := 0.55
const BAR := Vector2(64.0, 2.0)
const PASSENGERS: Array[StringName] = [&"visitor.lamplighter", &"visitor.bride"]
## Seconds each pull of a place takes, holding the key.
const PULL_SECONDS := 7.0
## Where the Apresentador comes from, and after how long outside.
const HE_COMES_FROM := Vector2(0.2, -34.0)
const HE_COMES_AFTER := 10.0
## Farther than this he is lost in the dark, and no look finds him.
const SEEN_WITHIN := 24.0
## He is told of nearer than this, and not again for a while.
const WARNED_AT := 9.0
const WARN_AGAIN := 18.0
## Seconds between two claps, far and near.
const CLAPS := Vector2(2.8, 0.7)
## The clearing the stop keeps around it, in its own space (x, z, radius): all the
## player can reach, since what stands by the road has no body.
const CLEARING := Vector3(-3.0, -4.5, 15.0)
## Past the door's swing the door shuts behind the player.
const OFF_THE_STEPS := -2.35
## Or to the side of them.
const BESIDE_THE_STEPS := 1.2
const IN_THE_CABIN := -0.5
## How straight at the door the face must be for the light to show it.
const FACING := 0.9
const TOLD_SECONDS := 5.0
## What answers at the door, on the keyboard and on a controller.
const ANSWER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3]
const ANSWER_BUTTONS: Array[JoyButton] = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]
## Where what is said ends, just over the answers.
const SAYS_ENDS := 200.0
const DARK_SECONDS := 1.8

var part := Part.INSIDE
var keepers: Array[DoorKeeper] = []
var keeper: DoorKeeper
var pursuer := TrialPursuer.new(HE_COMES_FROM)
## What the player carries, as translation keys.
var bag: Array[String] = []
var pulls_made := 0

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _outside := 0.0
var _chose_from := 0.0
var _seen := false
var _met_him := false
var _was_step := DoorKeeper.Step.NONE
var _since_warned := INF
var _calmed := false
var _until_clap := 1.0
var _told := ""
var _told_left := 0.0
var _dark_left := 0.0
var _rummaging := false
var _finds_in_all := 0
var _clearings_were := PackedVector3Array()
var _figure := RingmasterFigure.new()
var _claps := AudioStreamPlayer3D.new()
var _rustle := AudioStreamPlayer.new()
var _fist := AudioStreamPlayer.new()
var _take_sound := AudioStreamPlayer.new()
var _creak := AudioStreamPlayer.new()
var _inside := AudioStreamPlayer3D.new()
var _his_feet := AudioStreamPlayer3D.new()
var _until_foot := 1.0
var _since_creak := INF
var _steps_in := 0
var _until_step_in := 0.0
var _hand := RummageHand.new()
var _digging: WreckYard.Place
var _snuffed := AudioStreamPlayer3D.new()
var _voice: Voice = Voice.new()
var _yard := WreckYard.new()
var _goal := _label()
var _says := _label()
var _numbers := _label()
var _answers := VBoxContainer.new()
var _choice := PanelContainer.new()
var _bar := ColorRect.new()
var _bar_done := ColorRect.new()

@onready var _main: Node = _open_the_game()
@onready var _carriage: Carriage = $Main/WorldView/World/Carriage
@onready var _view: StopView = $Main/WorldView/World/Carriage/StopView
@onready var _sounds: GameSounds = $Main/WorldView/World/Carriage/Sounds
@onready var _walker: CabinWalker = $Main/WorldView/World/Carriage/Walker
@onready var _nerves: Nerves = _main.find_children("*", "Nerves", true, false)[0]
@onready var _posts: CabinPosts = $Main/Posts
@onready var _bench: BenchRiders = $Main/WorldView/World/Carriage/BenchRiders
@onready var _clock: GameClock = $Main/Clock
@onready var _interface: CanvasLayer = $Main/Interface
@onready var _end: Control = $Curtain/End
@onready var _end_lines: Control = $Curtain/End/Lines
@onready var _end_text: Label = $Curtain/End/Lines/Text


func _open_the_game() -> Node:
	_lay_the_run()
	var main := MAIN.instantiate()
	add_child(main)
	move_child(main, 0)
	return main


# Halted at the cart with the two on the bench, dry, with nobody to knock.
func _lay_the_run() -> void:
	var model := Game.content.stop(STOP).model
	_clearings_were = model.clearings.duplicate()
	model.clearings = model.clearings + PackedVector3Array([CLEARING])
	Game.start_run(Game.new_seed())
	Game.submit(EnterRegion.new(REGION))
	var state := Game.rules.state
	state.regions[REGION].siege_stop = &""
	for visitor: VisitorInstance in state.visitors.values():
		visitor.place = VisitorInstance.LOST
	for id: StringName in PASSENGERS:
		state.visitors[id].nature = VisitorInstance.HUMAN
		state.visitors[id].tells.clear()
		state.visitors[id].knock_again()
		Game.submit(OpenDoor.new(id))
	Game.submit(TravelRoad.new(ROAD))
	for step: int in 10000:
		if not Game.rules.on_road():
			break
		state.next_knock = RunState.NO_KNOCK
		state.pursuit = Pursuit.new()
		Game.submit(PassTime.new(1))
	state.next_knock = RunState.NO_KNOCK
	state.pursuit = Pursuit.new()
	state.weather = RunState.WEATHER_DRY
	state.next_lightning = RunState.NO_LIGHTNING
	if not Game.rules.lantern_burns():
		Game.submit(LightLantern.new())
	_rng.randomize()
	keepers = DoorKeeper.draw(PASSENGERS, _rng)


func _exit_tree() -> void:
	Game.content.stop(STOP).model.clearings = _clearings_were
	_mute(false)


func _ready() -> void:
	# After the posts and the carriage, which write the sight and the muffling.
	process_priority = 10
	process_physics_priority = 10
	_clock.held = true
	_carriage.add_child(_yard)
	_yard.build(_pieces(), _rng)
	for place: WreckYard.Place in _yard.places:
		_finds_in_all += place.pulls.filter(func(find: String) -> bool: return find != "").size()
	_yard.board_the_door(_carriage.get_node(^"%DoorHinge") as Node3D)
	pursuer.solids = _yard.solids
	_carriage.add_child(_figure)
	_figure.set_process(false)
	_claps.bus = &"Exterior"
	_claps.unit_size = 7.0
	_claps.max_db = 0.0
	_claps.position.y = 1.4
	_figure.add_child(_claps)
	_rustle.volume_db = -3.0
	add_child(_rustle)
	_fist.stream = preload("res://assets/audio/door/knock_gravedigger.wav")
	add_child(_fist)
	_take_sound.volume_db = -4.0
	add_child(_take_sound)
	_creak.stream = preload("res://assets/audio/hook/rope.wav")
	_creak.volume_db = -6.0
	add_child(_creak)
	_inside.bus = &"Exterior"
	_inside.unit_size = 4.0
	_inside.max_db = 0.0
	_inside.position = Vector3(0.0, 0.6, -0.6)
	_carriage.add_child(_inside)
	_his_feet.bus = &"Exterior"
	_his_feet.unit_size = 5.0
	_his_feet.max_db = 3.0
	_figure.add_child(_his_feet)
	_walker.eyes.add_child(_hand)
	_hand.dug.connect(_on_dug)
	# The nerves know the game's pursuit, and here it is held: this one tells them.
	_nerves.set_process(false)
	_snuffed.stream = preload("res://assets/audio/cabin/lantern_snuffed.wav")
	_snuffed.bus = &"Exterior"
	_snuffed.unit_size = 8.0
	_snuffed.max_db = 0.0
	_snuffed.position = WreckYard.CANDLE
	_carriage.add_child(_snuffed)
	add_child(_voice)
	_shut_off_the_cabin()
	_posts.call(&"_set_lantern_in_hand", true)
	_lay_words()
	_note("começo")


# What of the cabin has no place in the trial: all that moves the carriage, the map
# and the hook. The window and the periscope stay, to look before going down.
func _shut_off_the_cabin() -> void:
	for pick: Area3D in _carriage.find_children("*", "Area3D", true, false):
		var use: StringName = pick.get_meta(&"use", &"")
		if use == RunState.POST_DOOR:
			pick.set_meta(&"use", GO_DOWN)
		elif use in [CabinPosts.LEFT_ROPE, CabinPosts.RIGHT_ROPE, CabinPosts.MAP, CabinPosts.LOOKOUT, RunState.POST_HATCH]:
			pick.collision_layer = 0
	for hint: String in ["StuckHelp", "JourneyCaption"]:
		var node := _interface.get_node(hint) as Control
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.modulate.a = 0.0


func _pieces() -> Array[Node3D]:
	var pieces: Array[Node3D] = []
	var model := _view.find_children("Model", "StopModel", true, false)[0]
	for piece: Node in model.get_children():
		if piece.has_meta(&"piece"):
			pieces.append(piece as Node3D)
	return pieces


func _physics_process(_delta: float) -> void:
	if part == Part.OUT or part == Part.KNOCKING or part == Part.BACK:
		_walker.position = WreckYard.held(_walker.position)


func _process(delta: float) -> void:
	if part == Part.OVER:
		return
	_time += delta
	_told_left = maxf(_told_left - delta, 0.0)
	if _dark_left > 0.0:
		_dark_left -= delta
		if _dark_left <= 0.0:
			_finish(true)
		return
	_rummaging = false
	if part == Part.OUT or part == Part.KNOCKING or part == Part.BACK:
		_be_outside(delta)
	_hand.advance(delta, _rummaging)
	_be_afraid(delta)
	if _yard.minder != null and _yard.candle_burns():
		_yard.minder.watch(_walker.eyes.global_position, delta)
	_show_words()


# Out there the breath never settles; he adds the rest, and more while nobody looks.
func _be_afraid(delta: float) -> void:
	var fear := 0.0
	if _walker.outside() and part != Part.INSIDE:
		fear = AFRAID
		if _outside >= HE_COMES_AFTER:
			var away := pursuer.at.distance_to(Vector2(_walker.position.x, _walker.position.z))
			var near := 1.0 - clampf(away / AFRAID_WITHIN, 0.0, 1.0)
			fear += near * (0.65 if _seen else 0.8)
		if keeper.light_out:
			fear += 0.12
	_nerves.follow(clampf(fear, 0.0, 1.0), false, delta)
	_nerves.shake()


func _be_outside(delta: float) -> void:
	# Choosing opens the door; the time counts from the first step out of it.
	if part != Part.OUT or not _carriage.way_out or _walker.outside():
		_outside += delta
	_since_warned += delta
	var at := _walker.position
	if part == Part.OUT:
		if _carriage.way_out and (at.z < OFF_THE_STEPS or (_walker.outside() and absf(at.x) > BESIDE_THE_STEPS)):
			_shut_the_door()
		if not _carriage.way_out:
			keeper.mind(delta)
			_rummage(delta)
	elif part == Part.KNOCKING:
		_be_at_the_door(delta)
	elif at.z > IN_THE_CABIN and not _walker.outside():
		_shut_the_door()
		_finish(false)
		return
	if keeper.light_out and _yard.candle_burns():
		_yard.put_candle_out()
		_snuffed.play()
		_note("SINAL: a vela da janela apagou")
	if _walker.outside():
		_yard.pull_rope(at + Vector3.UP * 0.95)
		# The game muffles the outside with the door shut, for ears that are inside.
		_open_ears()
	else:
		_yard.drop_rope()
	_creak_the_rope(delta)
	_walk_inside(delta)
	_bring_him(delta)


func _creak_the_rope(delta: float) -> void:
	_since_creak += delta
	if _walker.outside() and WreckYard.stretch(_walker.position) > ROPE_CREAKS and _since_creak > CREAK_AGAIN and _walker.velocity.length() > 0.3:
		_since_creak = 0.0
		_creak.pitch_scale = _rng.randf_range(0.85, 1.05)
		_creak.play()


func _walk_inside(delta: float) -> void:
	if _steps_in <= 0:
		return
	_until_step_in -= delta
	if _until_step_in <= 0.0:
		_steps_in -= 1
		_until_step_in = COMES_IN
		_inside.stream = load("res://assets/audio/steps/wood_%d.wav" % _rng.randi_range(1, 8))
		_inside.volume_db = 2.0 - 3.0 * _steps_in
		_inside.play()


func _bring_him(delta: float) -> void:
	if _outside < HE_COMES_AFTER:
		_figure.hide()
		return
	var eyes := _walker.eyes.global_position
	_seen = sees_him()
	if _seen and not _met_him:
		_met_him = true
		_tell("ui.trial.goal.him")
	var bows := pursuer.bows
	var whom := Vector2(_walker.position.x, _walker.position.z)
	pursuer.advance(delta, whom, _seen, _rummaging)
	if pursuer.bows != bows:
		_note("olhou para ele, a %.1f m" % pursuer.at.distance_to(whom))
	# Shown by the seconds it stands for, then put where it is.
	var away := Vector2(pursuer.at.x, pursuer.at.y + 1.0).length()
	_figure.show_at(maxf(away - RingmasterFigure.AT_DOOR, 0.0) / RingmasterFigure.METRES_PER_SECOND, pursuer.bowing(), 0.0, delta)
	_figure.position = _him()
	var toward := _figure.global_position.direction_to(eyes)
	_figure.rotation.y = atan2(toward.x, toward.z)
	_tread(delta)
	_applaud(delta, pursuer.at.distance_to(whom))
	_warn(pursuer.at.distance_to(whom))
	if pursuer.has_reached(whom) and _walker.outside():
		_be_taken()


func _him() -> Vector3:
	return Vector3(pursuer.at.x, WreckYard.GROUND, pursuer.at.y)


## Whether he is in the view, with nothing between him and the eyes.
func sees_him() -> bool:
	var chest := _carriage.to_global(_him() + Vector3.UP * 1.5)
	if _walker.eyes.global_position.distance_to(chest) > SEEN_WITHIN or not _walker.eyes.is_position_in_frustum(chest):
		return false
	var query := PhysicsRayQueryParameters3D.create(_walker.eyes.global_position, chest, CabinWalker.WALLS, [_walker.get_rid()])
	return _walker.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _tread(delta: float) -> void:
	if pursuer.bowing():
		return
	_until_foot -= delta
	if _until_foot <= 0.0:
		_until_foot = HIS_STEPS
		_his_feet.stream = load("res://assets/audio/steps/dirt_%d.wav" % _rng.randi_range(1, 6))
		_his_feet.pitch_scale = _rng.randf_range(0.6, 0.72)
		_his_feet.play()


# His hands are busy while he bows, and the silence tells it.
func _applaud(delta: float, away: float) -> void:
	_until_clap -= delta
	if pursuer.bowing():
		_until_clap = maxf(_until_clap, 0.4)
	elif _until_clap <= 0.0:
		_until_clap = lerpf(CLAPS.y, CLAPS.x, clampf(away / 25.0, 0.0, 1.0))
		_figure.set(&"_clap", 1.0)
		_claps.stream = load("res://assets/audio/applause/clap_%d.wav" % _rng.randi_range(1, 5))
		_claps.play()


func _warn(away: float) -> void:
	if part != Part.OUT or _seen or _since_warned < WARN_AGAIN:
		return
	if keeper.light_out:
		if not _calmed and away < WARNED_AT * 1.5:
			_calmed = true
			_say("ui.trial.says.calm")
	elif away < WARNED_AT:
		_since_warned = 0.0
		_say("ui.trial.says.behind")


func _rummage(delta: float) -> void:
	var place := _yard.place_of(_walker.aimed())
	if place == null or place.empty() or not Input.is_action_pressed(&"interact") or _hand.shows():
		_rustle.stream_paused = true
		return
	_rummaging = true
	if _digging != place:
		_digging = place
		_rustle.stream = RUMMAGE[place.kind]
		_rustle.play()
		if place.kind == "chest" and place.taken == 0 and place.progress == 0.0:
			_take_up(preload("res://assets/audio/yard/chest_open.wav"))
	# It goes on from where it stopped, or each pull would sound the same.
	_rustle.stream_paused = false
	if not _rustle.playing:
		_rustle.pitch_scale = _rng.randf_range(0.92, 1.06)
		_rustle.play()
	place.progress += delta / PULL_SECONDS
	if place.progress < 1.0:
		return
	var find := place.pulls[place.taken]
	place.taken += 1
	place.progress = 0.0
	pulls_made += 1
	if find == "":
		_tell("ui.trial.found_nothing")
	else:
		bag.append(find)
		_tell(tr("ui.trial.found").format({"find": tr(find)}))
		_take_up(TAKES[find])
	_hand.show_find(load("res://content/finds/find_%s.tres" % FINDS[find]) as FindDef if find != "" else null)
	_yard.leave_scraps(place, _rng)
	_note("vasculhou o lugar %d: %s" % [_yard.places.find(place) + 1, find if find != "" else "nada"])


func _take_up(sound: AudioStream) -> void:
	_take_sound.stream = sound
	_take_sound.play()


# Where the eyes meet the place, or its middle.
func _on_dug(strength: float) -> void:
	if _digging == null:
		return
	var box := (_digging.pick.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var into := (_digging.pick.get_child(0) as Node3D).global_transform.affine_inverse()
	var eyes := _walker.eyes.global_transform
	var hit: Variant = AABB(-box.size * 0.5, box.size).intersects_ray(into * eyes.origin, into.basis * -eyes.basis.z)
	var at := into.affine_inverse() * (hit as Vector3 if hit != null else Vector3.ZERO)
	_yard.dig(_digging, _yard.to_local(at), strength)


## Sends the player down with this one minding the door.
func choose(index: int) -> void:
	if part != Part.CHOOSING:
		return
	keeper = keepers[index]
	_note("escolheu %s depois de %.1f s (%s, %s)" % [keeper.visitor, _time - _chose_from, "impostor" if keeper.impostor else "humano", "interrogado" if keeper.harsh else "entrou logo"])
	_choice.hide()
	_posts.covered = false
	part = Part.OUT
	_carriage.way_out = true
	_say("ui.trial.says.minds")
	_tell("ui.trial.goal.search")


func ask_who_stays() -> void:
	part = Part.CHOOSING
	_chose_from = _time
	_posts.covered = true
	_choice.show()
	(_choice.find_children("*", "Button", true, false)[0] as Button).grab_focus()


func _shut_the_door() -> void:
	_carriage.way_out = false
	_yard.knock_pick.collision_layer = CabinWalker.USABLE if part == Part.OUT else 0
	if part == Part.OUT:
		# Out of the player's sight: from the bench to the window.
		_yard.light_candle(Game.content.visitor(keeper.visitor))
		_yard.open_window(_carriage, true)
		_bench.rider_of(keeper.visitor).hide()
		# Whoever had hung it took it on the way: the door may ask for its light, and
		# the hook is behind that door.
		_posts._set_lantern_in_hand(true)
		_inside.stream = preload("res://assets/audio/yard/bolt.wav")
		_inside.volume_db = 0.0
		_inside.play()


func knock() -> void:
	part = Part.KNOCKING
	_yard.knock_pick.collision_layer = 0
	_fist.play()
	_steps_in = 3
	_until_step_in = 0.9
	# At the door now, and not at the window.
	if _yard.minder != null:
		_yard.minder.hide()
	keeper.knock(not bag.is_empty())
	_was_step = DoorKeeper.Step.NONE
	var left := _yard.places.filter(func(place: WreckYard.Place) -> bool: return not place.empty()).size()
	_note("bateu, com %d de %d buscas feitas, %d lugares por terminar, ele a %.1f m" % [pulls_made, _pulls_in_all(), left, pursuer.at.distance_to(Vector2(_walker.position.x, _walker.position.z))])


func _be_at_the_door(delta: float) -> void:
	keeper.advance(delta, _face_is_lit())
	if keeper.step != _was_step or keeper.line != _says.get_meta(&"key", ""):
		_was_step = keeper.step
		_say(keeper.line)
		_note("porta: %s" % keeper.line)
	if keeper.takes_find and not bag.is_empty():
		keeper.takes_find = false
		var lost := _best_find()
		bag.erase(lost)
		_tell(tr("ui.trial.lost_find").format({"find": tr(lost)}))
		_note("traição: ficou com %s" % lost)
	if keeper.step == DoorKeeper.Step.OPEN:
		part = Part.BACK
		_yard.open_window(_carriage, false)
		_bench.rider_of(keeper.visitor).show()
		_carriage.way_out = true


# The page first, then what is scarcer.
func _best_find() -> String:
	for find: String in ["page", "medicine", "oil", "rope", "food", "candles"]:
		if bag.has("ui.trial.find." + find):
			return "ui.trial.find." + find
	return bag[0]


# The lantern on the player's face, turned to the door from near it.
func _face_is_lit() -> bool:
	var door := _carriage.to_global(Vector3(0.0, 1.0, -1.0))
	var eyes := _walker.eyes
	return Game.rules.lantern_burns() and eyes.global_position.distance_to(door) < 3.5 \
			and -eyes.global_basis.z.dot(eyes.global_position.direction_to(door)) >= FACING


func _be_taken() -> void:
	_note("ELE ALCANÇOU, na parte %s" % Part.keys()[part])
	_rustle.stop()
	_walker.walking = false
	_carriage.blackout = true
	# The stop's own lamps and the candle know nothing of the blackout.
	_end_lines.hide()
	_end.show()
	_figure.hide()
	_sounds.play(GameSounds.SCREAM)
	_sounds.play(GameSounds.LANTERN_OUT)
	_dark_left = DARK_SECONDS
	for words: Control in [_goal, _says, _answers, _bar]:
		words.hide()
	_posts.crosshair.hide()


func _finish(taken: bool) -> void:
	part = Part.OVER
	_yard.drop_rope()
	var lines: Array[String] = [tr("ui.trial.end.taken" if taken else "ui.trial.end.back")]
	if not taken:
		var names := ", ".join(bag.map(func(find: String) -> String: return tr(find)))
		lines.append(tr("ui.trial.end.empty") if bag.is_empty() else tr("ui.trial.end.brought").format({"count": bag.size(), "all": _finds_in_all, "finds": names}))
	lines.append(tr("ui.trial.end.time").format({"seconds": roundi(_outside)}))
	lines.append(tr("ui.trial.end.impostor" if keeper.impostor else "ui.trial.end.human").format({"who": tr(Game.content.visitor(keeper.visitor).name_key)}))
	_end_text.text = "\n".join(lines)
	_end_lines.show()
	_end.show()
	for words: Control in [_goal, _says, _answers, _bar]:
		words.hide()
	_mute(true)
	# The rest of the game would go on under the curtain.
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	_note("fim: %s, %.0f s lá fora, %d de %d buscas, %d achados" % ["alcançado" if taken else "voltou", _outside, pulls_made, _pulls_in_all(), bag.size()])


func _pulls_in_all() -> int:
	var all := 0
	for place: WreckYard.Place in _yard.places:
		all += place.pulls.size()
	return all


func _mute(silent: bool) -> void:
	for bus: StringName in [&"Exterior", &"Interior", &"Door"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), silent)


func _open_ears() -> void:
	var filter := AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Exterior"), 0) as AudioEffectLowPassFilter
	if filter != null:
		filter.cutoff_hz = Carriage.MUFFLE_OPEN_HZ


# Before the game hears it.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_F3:
		_numbers.visible = not _numbers.visible
		return
	if part == Part.OVER:
		if event.is_action_pressed(&"interact"):
			_take(event)
			if get_tree().current_scene == self:
				get_tree().reload_current_scene.call_deferred()
		return
	if part == Part.CHOOSING:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"leave_post"):
			_take(event)
			_choice.hide()
			_posts.covered = false
			part = Part.INSIDE
			_note("desistiu da escolha")
		elif PlaqueInput.press_focused(_choice, event):
			_take(event)
	elif part == Part.KNOCKING and _option_of(event) >= 0:
		_take(event)
		keeper.answer(_option_of(event))
	elif event.is_action_pressed(&"interact") and _dark_left <= 0.0 and _posts.post() == RunState.WALKING:
		match _use_in_sight():
			GO_DOWN:
				if part == Part.INSIDE:
					_take(event)
					ask_who_stays()
			WreckYard.KNOCK:
				_take(event)
				knock()


func _take(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


# The answers have keys of their own: the player has to go on looking over their
# shoulder, so no list may keep the cursor.
func _option_of(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		return ANSWER_KEYS.find(key.keycode)
	var button := event as InputEventJoypadButton
	if button != null and button.pressed:
		return ANSWER_BUTTONS.find(button.button_index)
	return -1


func _use_in_sight() -> StringName:
	var pick := _walker.aimed()
	return pick.get_meta(&"use", &"") if pick != null else &""


static func _label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 4)
	return label


func _lay_words() -> void:
	var theme: Theme = ($Curtain/End/Lines as Control).theme
	for words: Control in [_goal, _says, _numbers, _answers, _choice, _bar]:
		words.theme = theme
		_interface.add_child(words)
	_goal.position = Vector2(50.0, 6.0)
	_goal.size = Vector2(380.0, 0.0)
	_says.position = Vector2(60.0, 180.0)
	_says.size = Vector2(360.0, 0.0)
	_numbers.position = Vector2(6.0, 60.0)
	_numbers.size = Vector2(200.0, 0.0)
	_numbers.hide()
	_answers.position = Vector2(150.0, 202.0)
	_bar.position = Vector2(208.0, 160.0)
	_bar.size = BAR
	_bar.color = Color(0.03, 0.02, 0.01, 0.8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_done.size = BAR
	_bar_done.color = Color("#A98269")
	_bar_done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_bar_done)
	_choice.theme_type_variation = &"TalkBox"
	_choice.position = Vector2(80.0, 50.0)
	_choice.custom_minimum_size = Vector2(320.0, 0.0)
	_choice.hide()
	var rows := VBoxContainer.new()
	_choice.add_child(rows)
	var title := _label()
	title.text = "ui.trial.who"
	rows.add_child(title)
	for index: int in keepers.size():
		var one := keepers[index]
		var button := Button.new()
		button.text = Game.content.visitor(one.visitor).name_key
		button.pressed.connect(choose.bind(index))
		rows.add_child(button)
		var memory := _label()
		memory.text = memory_of(one)
		rows.add_child(memory)


## What the player remembers of them, already in their language.
func memory_of(one: DoorKeeper) -> String:
	var treated := tr("ui.trial.treated.harsh").format({"asked": tr(DoorKeeper.QUESTIONS[one.asked])}) if one.harsh else tr("ui.trial.treated.kind")
	return "%s %s" % [treated, tr(one.seen)]


func _show_words() -> void:
	if _dark_left > 0.0:
		return
	var use := _use_in_sight()
	var place := _yard.place_of(_walker.aimed())
	var verb := ""
	if _posts.post() == RunState.WALKING and part != Part.CHOOSING and not _hand.shows():
		if use == GO_DOWN and part == Part.INSIDE:
			verb = "ui.trial.go_down"
		elif use == WreckYard.KNOCK:
			verb = "ui.trial.knock"
		elif place != null and part == Part.OUT:
			verb = "ui.trial.searched" if place.empty() else tr("ui.trial.search").format({"left": place.pulls.size() - place.taken})
	if verb != "":
		_posts.crosshair.lit = place == null or not place.empty()
		_posts.crosshair.verb_key = verb if _posts.crosshair.lit else ""
	_bar.visible = place != null and not _hand.shows() and place.progress > 0.0 and part == Part.OUT
	_bar_done.size.x = roundf(BAR.x * (place.progress if place != null else 0.0))
	_goal.visible = part != Part.CHOOSING
	_goal.text = _goal_now()
	_says.visible = float(_says.get_meta(&"until", 0.0)) > _time
	_says.size.y = 0.0
	_says.position.y = SAYS_ENDS - _says.size.y
	_show_answers()
	if _numbers.visible:
		_numbers.text = "%s %.0f s\nele a %.1f m%s\nolhares %d\ncorda %d%%" % [
			Part.keys()[part], _outside, pursuer.at.distance_to(Vector2(_walker.position.x, _walker.position.z)),
			" (reverência)" if pursuer.bowing() else "", pursuer.bows, roundi(WreckYard.stretch(_walker.position) * 100.0),
		]


func _goal_now() -> String:
	if part == Part.INSIDE:
		return tr("ui.trial.goal.inside")
	if part == Part.KNOCKING and keeper.step == DoorKeeper.Step.LIGHT and not Game.rules.lantern_burns():
		return tr("ui.trial.goal.light")
	if _told_left > 0.0:
		return _told
	if part == Part.OUT and not _carriage.way_out:
		if WreckYard.stretch(_walker.position) > 0.985:
			return tr("ui.trial.goal.rope")
		if _walker.position.z > OFF_THE_STEPS and absf(_walker.position.x) < 0.8:
			return tr("ui.trial.goal.knock")
	return ""


func _show_answers() -> void:
	var options: Array[String] = []
	if part == Part.KNOCKING:
		options.assign(keeper.options())
	_answers.visible = not options.is_empty()
	if options == _answers.get_meta(&"options", []) and InputPrompts.device == _answers.get_meta(&"device", -1):
		return
	_answers.set_meta(&"options", options)
	_answers.set_meta(&"device", InputPrompts.device)
	for child: Node in _answers.get_children():
		_answers.remove_child(child)
		child.queue_free()
	for index: int in options.size():
		var line := _label()
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		var key := OS.get_keycode_string(ANSWER_KEYS[index])
		if InputPrompts.device == InputPrompts.Device.PAD:
			key = tr(InputPrompts.PAD_BUTTON_KEYS[ANSWER_BUTTONS[index]])
		line.text = "[%s] %s" % [key, tr(options[index])]
		_answers.add_child(line)


func _tell(words: String) -> void:
	_told = tr(words)
	_told_left = TOLD_SECONDS


func _say(key: String) -> void:
	var def := Game.content.visitor(keeper.visitor)
	_says.text = "%s: %s" % [tr(def.name_key), tr(key)]
	_says.set_meta(&"key", key)
	# What is asked at the door stays until it is answered.
	_says.set_meta(&"until", _time + (600.0 if part == Part.KNOCKING else TOLD_SECONDS))
	_voice.say(tr(key), def.voice, Portrait.LETTER_TIME)


func _note(what: String) -> void:
	var line := "%6.1f  %s" % [_time, what]
	print(line)
	# The file answers what the card asks: the tests and the captures stay out of it.
	if get_tree().current_scene != self:
		return
	var file := FileAccess.open(LOG_FILE, FileAccess.READ_WRITE if FileAccess.file_exists(LOG_FILE) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	if what == "começo":
		file.store_line("---- %s" % Time.get_datetime_string_from_system(false, true))
	file.store_line(line)
