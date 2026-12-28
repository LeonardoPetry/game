# The sounds of what happens (card #138): until it, only the rain, the creak, the
# wind and the voices were heard, and a player with their back to the door learned
# of a knock by reading it. "Ver pouco, ouvir muito" (docs/esboco.md).
# It hears the core's facts and watches the carriage, its parent, and plays what
# goes with each. It decides nothing and keeps nothing a rule needs: which take,
# its pitch and when the thunder rolls are decoration, drawn from a generator of
# its own (docs/arquitetura.md, section 6).
# What has a place in the cabin sounds from it (the door, the roof), so the
# player turns to it; the sky and the road are all around.
# The captions stay (game/ui/journey_caption.gd), for who plays without sound.
# What no screen may show makes no sound either: the impostor who lets go
# (visitor_fled), the oil they take, the stowaway climbing. The knock is the
# visitor's, the same for a human and an impostor, so it is never a tell.
# Every take leaves tools/audio_pipeline at one level (clip.py): the volumes in
# SOUNDS are the mix, a Proposta until the two listen to it in the game.
# Left out on purpose: the voices (game/door/visitor_voice.gd), the ambience
# (game/carriage/ambience.tscn) and the camp's fire (game/refuge/camp.gd).
class_name GameSounds
extends Node3D

## A sound began. The tests, which cannot hear, listen to this.
signal played(sound: StringName)
## The Apresentador clapped, this near (clap): the one pulse of his applause, which
## the door's dust and his hands keep too (card #159).
signal clapped(near: float)

const KNOCK := &"knock"
const DOOR_OPEN := &"door_open"
const DOOR_CLOSE := &"door_close"
## How quickly the creak of the door opening dies once it is shut, in seconds.
const CREAK_STOPS := 0.08
const DOOR_SHOVE := &"door_shove"
const DOOR_FORCED := &"door_forced"
const STEP_WOOD := &"step_wood"
const STEP_DIRT := &"step_dirt"
const LANTERN_OUT := &"lantern_out"
const CLOTH := &"cloth"
const WINDOW_ROPE := &"window_rope"
const PENCIL := &"pencil"
const STEP_CLIMB := &"step_climb"
const ROOF_STEPS := &"roof_steps"
const ROOF_LEAN := &"roof_lean"
const ROOF_TREAD := &"roof_tread"
const ROOF_BREATH := &"roof_breath"
const THUNDER_NEAR := &"thunder_near"
const THUNDER_FAR := &"thunder_far"
const ROPE := &"rope"
const CATCH := &"catch"
const SIEGE_HAND := &"siege_hand"
const LANTERN_TAKEN := &"lantern_taken"
const MAP := &"map"
const SCREAM := &"scream"
const THROW := &"throw"
const SNAP := &"snap"
const RATCHET := &"ratchet"
const CLAP := &"clap"
const PAPER := &"paper"
## The Apresentador has hold of someone (card #185): bones, as the hand closes on
## them and just before the light goes.
const TAKEN := &"taken"
## Pulled out of their seat, in the dark (card #182).
const PULLED := &"pulled"
## The carriage's hunger (cards #163 and #182): the boards part, it eats, and what it
## was given grows on it.
const FLOOR_OPENS := &"floor_opens"
const EATS := &"eats"
const GRAFT_GROWS := &"graft_grows"
const CAROUSEL_STOPS := &"carousel_stops"
## The theatre's (card #182), for its scene to play: a piece set on the stage, the
## curtain at the ground, the rope snatched back with the curtain going up, and the
## applause cut short, which comes as the two APPLAUSE loops are let go.
const PIECE_PLACED := &"piece_placed"
const CURTAIN_LANDS := &"curtain_lands"
const CURTAIN_HAULED := &"curtain_hauled"
const APPLAUSE_STOPS := &"applause_stops"
## What sounds for as long as it lasts (LOOPS, hold): the curtain on its way down, the
## rope that lets it, and the house, a few hands and then all of them.
const CURTAIN_FALLS := &"curtain_falls"
const ROPE_RUNS := &"rope_runs"
const APPLAUSE_FEW := &"applause_few"
const APPLAUSE_MANY := &"applause_many"

const WHEELS := preload("res://assets/audio/road/wheels.wav")
const CROWD := preload("res://assets/audio/siege/siege_crowd.wav")

const INTERIOR := &"Interior"
const EXTERIOR := &"Exterior"
const DOOR := &"Door"
## Each sound: its takes (one is drawn, never the last one again), its bus and
## its volume in decibels.
const SOUNDS: Dictionary[StringName, Dictionary] = {
	DOOR_OPEN: {"bus": INTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/door/open.wav")]},
	DOOR_CLOSE: {"bus": INTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/door/close.wav")]},
	DOOR_SHOVE: {"bus": INTERIOR, "db": -2.0, "takes": [
		preload("res://assets/audio/door/shove_1.wav"),
		preload("res://assets/audio/door/shove_2.wav"),
		preload("res://assets/audio/door/shove_3.wav"),
	]},
	DOOR_FORCED: {"bus": INTERIOR, "db": 3.0, "takes": [preload("res://assets/audio/door/forced.wav")]},
	STEP_WOOD: {"bus": INTERIOR, "db": -20.0, "takes": [
		preload("res://assets/audio/steps/wood_1.wav"),
		preload("res://assets/audio/steps/wood_2.wav"),
		preload("res://assets/audio/steps/wood_3.wav"),
		preload("res://assets/audio/steps/wood_4.wav"),
		preload("res://assets/audio/steps/wood_5.wav"),
		preload("res://assets/audio/steps/wood_6.wav"),
		preload("res://assets/audio/steps/wood_7.wav"),
		preload("res://assets/audio/steps/wood_8.wav"),
	]},
	# Someone's weight on the roof, as heard from under it (card #200).
	ROOF_TREAD: {"bus": EXTERIOR, "db": 3.0, "takes": [
		preload("res://assets/audio/steps/wood_1.wav"),
		preload("res://assets/audio/steps/wood_2.wav"),
		preload("res://assets/audio/steps/wood_3.wav"),
		preload("res://assets/audio/steps/wood_4.wav"),
		preload("res://assets/audio/steps/wood_5.wav"),
		preload("res://assets/audio/steps/wood_6.wav"),
		preload("res://assets/audio/steps/wood_7.wav"),
		preload("res://assets/audio/steps/wood_8.wav"),
	]},
	STEP_DIRT: {"bus": EXTERIOR, "db": -20.0, "takes": [
		preload("res://assets/audio/steps/dirt_1.wav"),
		preload("res://assets/audio/steps/dirt_2.wav"),
		preload("res://assets/audio/steps/dirt_3.wav"),
		preload("res://assets/audio/steps/dirt_4.wav"),
		preload("res://assets/audio/steps/dirt_5.wav"),
		preload("res://assets/audio/steps/dirt_6.wav"),
	]},
	LANTERN_OUT: {"bus": INTERIOR, "db": -14.0, "takes": [preload("res://assets/audio/cabin/lantern_snuffed.wav")]},
	# The rope by a side window (card #168), with what the hook already sounds like.
	WINDOW_ROPE: {"bus": INTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/hook/catch.wav")]},
	CLOTH: {"bus": INTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/cabin/cloth.wav")]},
	PENCIL: {"bus": INTERIOR, "db": -18.0, "takes": [preload("res://assets/audio/cabin/pencil.wav")]},
	STEP_CLIMB: {"bus": EXTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/road/step_climb.wav")]},
	ROOF_STEPS: {"bus": EXTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/road/roof_steps.wav")]},
	ROOF_LEAN: {"bus": EXTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/road/roof_lean.wav")]},
	ROOF_BREATH: {"bus": EXTERIOR, "db": -12.0, "takes": [preload("res://assets/audio/road/roof_breath.wav")]},
	THUNDER_NEAR: {"bus": EXTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/road/thunder_near.wav")]},
	THUNDER_FAR: {"bus": EXTERIOR, "db": -10.0, "takes": [preload("res://assets/audio/road/thunder_far.wav")]},
	ROPE: {"bus": INTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/hook/rope.wav")]},
	CATCH: {"bus": EXTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/hook/catch.wav")]},
	LANTERN_TAKEN: {"bus": INTERIOR, "db": -16.0, "takes": [preload("res://assets/audio/cabin/lantern_taken.wav")]},
	MAP: {"bus": INTERIOR, "db": -14.0, "takes": [preload("res://assets/audio/cabin/map.wav")]},
	PAPER: {"bus": EXTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/road/paper.wav")]},
	SCREAM: {"bus": EXTERIOR, "db": -2.0, "takes": [preload("res://assets/audio/road/scream.wav")]},
	THROW: {"bus": EXTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/hook/throw.wav")]},
	SNAP: {"bus": EXTERIOR, "db": 0.0, "takes": [preload("res://assets/audio/hook/snap.wav")]},
	RATCHET: {"bus": INTERIOR, "db": -5.0, "takes": [
		preload("res://assets/audio/hook/ratchet_1.wav"),
		preload("res://assets/audio/hook/ratchet_2.wav"),
		preload("res://assets/audio/hook/ratchet_3.wav"),
		preload("res://assets/audio/hook/ratchet_4.wav"),
	]},
	CLAP: {"bus": DOOR, "db": 1.0, "takes": [
		preload("res://assets/audio/applause/clap_1.wav"),
		preload("res://assets/audio/applause/clap_2.wav"),
		preload("res://assets/audio/applause/clap_3.wav"),
		preload("res://assets/audio/applause/clap_4.wav"),
		preload("res://assets/audio/applause/clap_5.wav"),
	]},
	TAKEN: {"bus": INTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/applause/crack.wav")]},
	PULLED: {"bus": INTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/cabin/pulled.wav")]},
	FLOOR_OPENS: {"bus": INTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/hunger/floor_opens.wav")]},
	EATS: {"bus": INTERIOR, "db": -2.0, "takes": [preload("res://assets/audio/hunger/eats.wav")]},
	GRAFT_GROWS: {"bus": INTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/hunger/graft_grows.wav")]},
	CAROUSEL_STOPS: {"bus": EXTERIOR, "db": -4.0, "takes": [preload("res://assets/audio/carousel/stops.wav")]},
	PIECE_PLACED: {"bus": EXTERIOR, "db": -8.0, "takes": [preload("res://assets/audio/theater/piece_placed.wav")]},
	CURTAIN_LANDS: {"bus": EXTERIOR, "db": 0.0, "takes": [preload("res://assets/audio/theater/curtain_lands.wav")]},
	CURTAIN_HAULED: {"bus": INTERIOR, "db": -6.0, "takes": [preload("res://assets/audio/theater/curtain_hauled.wav")]},
	APPLAUSE_STOPS: {"bus": EXTERIOR, "db": -12.0, "takes": [preload("res://assets/audio/theater/applause_stops.wav")]},
	SIEGE_HAND: {"bus": EXTERIOR, "db": -4.0, "takes": [
		preload("res://assets/audio/siege/siege_hand_1.wav"),
		preload("res://assets/audio/siege/siege_hand_2.wav"),
		preload("res://assets/audio/siege/siege_hand_3.wav"),
		preload("res://assets/audio/siege/siege_hand_4.wav"),
		preload("res://assets/audio/siege/siege_hand_5.wav"),
		preload("res://assets/audio/siege/siege_hand_6.wav"),
		preload("res://assets/audio/siege/siege_hand_7.wav"),
		preload("res://assets/audio/siege/siege_hand_8.wav"),
	]},
}
## The loops a scene holds for as long as it needs, by hold: their recording, bus and
## volume at the full share. The house claps under the Apresentador (CLAP_DB): his
## rhythm still has to be read.
const LOOPS: Dictionary[StringName, Dictionary] = {
	CURTAIN_FALLS: {"bus": EXTERIOR, "db": -10.0, "stream": preload("res://assets/audio/theater/curtain_falls.wav")},
	ROPE_RUNS: {"bus": INTERIOR, "db": -14.0, "stream": preload("res://assets/audio/theater/rope_runs.wav")},
	APPLAUSE_FEW: {"bus": EXTERIOR, "db": -14.0, "stream": preload("res://assets/audio/theater/applause_few.wav")},
	APPLAUSE_MANY: {"bus": EXTERIOR, "db": -14.0, "stream": preload("res://assets/audio/theater/applause_many.wav")},
}
## How much lower the ratchet is with the crank at its slowest.
const RATCHET_SLOW_DB := -15.0
const NOISES: Dictionary[StringName, StringName] = {
	RunState.NOISE_STEPS: ROOF_STEPS,
	RunState.NOISE_LEAN: ROOF_LEAN,
	RunState.NOISE_BREATH: ROOF_BREATH,
}
## A calm knock's volume; a harder one is louder by as much as it shakes more,
## up to LOUDEST.
const KNOCK_DB := -2.0
## The height of a knock at the foot of the door, in metres (card #198).
const DOOR_FOOT := 0.12
## The loops at their loudest. The wheels stay as low as the steps: the recording
## is harsh, and Matheus wants it only as ambience (22/12). The crowd's original
## is very faint.
const WHEELS_DB := -16.0
const CROWD_DB := 8.0
const SILENT_DB := -50.0
## Seconds the crowd takes to come up around the carriage, or to stay behind.
const CROWD_FADE := 2.0
## The thunder rolls this many seconds after its flash; one within THUNDER_CLOSE
## is the near one.
const THUNDER_SOONEST := 0.3
const THUNDER_LATEST := 2.6
const THUNDER_CLOSE := 1.1
## Metres walked for each step, in the cabin and at the camp.
const STRIDE := 0.62
const STRIDE_OUTSIDE := 0.85
## How much of a stride is already walked when the player sets off: the first
## step comes soon, and always as soon.
const FIRST_STEP := 0.5
## How much quieter a crouched player steps, in decibels.
const CROUCHED_DB := -8.0
## Seconds between two hands on the walls in the siege, at the least and most.
const HANDS_SOONEST := 0.5
const HANDS_LATEST := 1.8
## How much the pitch of a take may go to each side.
const PITCH_SPREAD := 0.05
## Within how many metres a placed sound is whole, and no louder however near:
## the cabin is five long, so the side it comes from tells more than how far.
const NEAR := 1.5
## No placed sound passes this, in decibels, however hard the knock.
const LOUDEST := 3.0
## In the cabin's space: over the middle of the roof.
const ROOF := Vector3(0.0, 2.3, 1.4)
## What is heard of a stop comes in by the window: no farther than this from the
## middle of the cabin, in metres, or a sheet of paper eight metres off is nothing.
const STOP_REACH := 2.5
## Where the one who falls from the step screams, already behind the carriage.
const BEHIND := Vector3(0.0, 0.5, -5.0)
## The Apresentador's applause (card #154, a Proposta until the two hear it): it
## is how far he is, told by three things at once, each given with him at his
## farthest and at the door. How far that is in seconds is the pursuit's to say.
## Behind the shut door the rhythm tells the most: between midway and near the
## door leaves little of the brightness. Far, it has to pass over the rain
## (Leonardo, 22/12). Opening the door raises every clap, as it does the voices.
const CLAP_EVERY := Vector2(2.4, 0.5)
const CLAP_DB := Vector2(-5.0, 0.0)
const CLAP_HZ := Vector2(1100.0, 4000.0)
## His hands are heavier than the ones recorded: lower. The glove is in the takes
## (tools/audio_pipeline, clip --dull).
const CLAP_PITCH := 0.8
## From his hands, on the road past the door, and whole all over the cabin: where
## the player stands must not pass for how far he is.
const CLAP_AT := Vector3(0.0, 1.3, -4.0)
const CLAP_WHOLE := 12.0
## The walls the siege's crowd beats on.
const WALLS: Array[Vector3] = [Vector3(-1.3, 0.9, 0.6), Vector3(1.3, 0.9, 0.6), Vector3(-1.3, 0.9, 2.6), Vector3(1.3, 0.9, 2.6), Vector3(0.0, 0.9, 3.9)]

const Carriage := preload("res://game/carriage/carriage.gd")
const Stage := preload("res://game/stage/stage.gd")
const WindowCloth := preload("res://game/carriage/window_cloth.gd")

var _rng := RandomNumberGenerator.new()
# The take each sound played last.
var _last_take: Dictionary[StringName, AudioStream] = {}
# What is on its way: [seconds left, sound].
var _coming: Array[Array] = []
var _door_was := 0.0
# The creak of the door opening, cut short if it shuts first.
var _creak: Node
# Whether the door was seen in this run: the carriage opens or shuts it for a new
# run only after the sounds met it.
var _door_met := false
var _forced := false
var _flame_out := false
var _clothed: Array[bool] = []
var _lantern_in_hand := false
var _map_up := false
# The house at the theater (card #182), as the curtain comes down: the shares of it at
# which a few hands are in full, and at which all of them begin.
const HOUSE_FEW := 0.35
const HOUSE_MANY := 0.3

# How much of the next step is walked, from 0 to 1.
var _way := FIRST_STEP
var _hands_in := 0.0
# The run whose facts are heard, and the frame it came in: what it records in
# that frame is how the run begins, not something that happens.
var _rules: RunRules
var _next_clap := 0.0
var _began_in := -1
var _rope: Node
# The LOOPS held so far.
var _held: Dictionary[StringName, AudioStreamPlayer] = {}

@onready var _carriage: Node3D = get_parent()
@onready var _door: Node3D = _carriage.get_node("%DoorPick")
@onready var _hatch: Node3D = _carriage.get_node("%HatchSpot")
@onready var _walker: CabinWalker = _carriage.get_node("Walker")
@onready var _stage: Stage = _carriage.get_node("Stage")
@onready var _view: StopView = _carriage.get_node("StopView")
@onready var _hook: HookView = _view.hook()
@onready var _curtain: CurtainView = _view.curtain()
@onready var _cloths: Array[WindowCloth] = [_carriage.get_node("Cabin/WindowCloth"), _carriage.get_node("Cabin/LeftWindowCloth")]
@onready var _wheels: AudioStreamPlayer = _loop("Wheels", WHEELS)
@onready var _crowd: AudioStreamPlayer = _loop("Crowd", CROWD)


func _ready() -> void:
	_rng.randomize()
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_meet_run)
	_carriage.connect(&"knocked", _on_knocked)
	_hook.changed.connect(_on_hook_changed)
	_hook.clicked.connect(_on_winch_clicked)
	_curtain.clicked.connect(_on_winch_clicked)
	_view.find_blew_in.connect(_on_find_blew_in)
	_view.came_to_rest.connect(_on_came_to_rest)
	_meet_run()


func _process(delta: float) -> void:
	var near := Game.rules.ringmaster_proximity() if Game.rules != null else -1.0
	if near < 0.0:
		_next_clap = 0.0
	else:
		_next_clap -= delta
		if _next_clap <= 0.0:
			clap(near)
			clapped.emit(near)
			_next_clap = seconds_between_claps(near)
	advance(delta)
	var flat := Vector2(_walker.velocity.x, _walker.velocity.z)
	if flat.length() <= 0.1:
		halted()
	elif _walker.is_on_floor():
		walked(flat.length() * delta, _walker.outside())


## Plays one take of the sound, at the place given in the cabin's space or all
## around, this much louder than its own volume.
func play(sound: StringName, at: Variant = null, louder := 0.0) -> Node:
	var entry: Dictionary = SOUNDS[sound]
	var takes: Array = entry["takes"]
	var fresh := takes.filter(func(take: AudioStream) -> bool: return take != _last_take.get(sound))
	var stream: AudioStream = takes[0] if fresh.is_empty() else fresh[_rng.randi() % fresh.size()]
	_last_take[sound] = stream
	return _sound(sound, stream, entry["bus"], float(entry["db"]) + louder, at)


## Keeps one of the LOOPS sounding at this share of its volume, from 0, silent, to 1,
## and at this speed. Whoever holds it calls again as it changes, and with 0 at the end.
func hold(sound: StringName, share: float, speed := 1.0) -> AudioStreamPlayer:
	if not _held.has(sound):
		_held[sound] = _loop(String(sound).to_pascal_case(), LOOPS[sound]["stream"])
		_held[sound].bus = LOOPS[sound]["bus"]
	var player := _held[sound]
	player.pitch_scale = maxf(speed, 0.01)
	_set_loop(player, LOOPS[sound]["db"], share)
	return player


## One clap of the Apresentador, from 0, with him at his farthest, to 1, at the
## door. Whoever drives him keeps the rhythm, with seconds_between_claps: he also
## stops, and that silence is a rule's and not a sound's.
func clap(near: float) -> Node:
	var player := play(CLAP, CLAP_AT, lerpf(CLAP_DB.x, CLAP_DB.y, near)) as AudioStreamPlayer3D
	player.pitch_scale *= CLAP_PITCH
	player.unit_size = CLAP_WHOLE
	# The engine dulls a sound the more it is below 0 dB: the far one is, and from
	# about 0.8 on, at 0 dB or more, all of it is left.
	player.attenuation_filter_cutoff_hz = CLAP_HZ.x * pow(CLAP_HZ.y / CLAP_HZ.x, near)
	return player


static func seconds_between_claps(near: float) -> float:
	return lerpf(CLAP_EVERY.x, CLAP_EVERY.y, near)


## Moves what is on its way, and the loops, on by this many seconds, and hears
## what changed in the cabin. Public for the tests, which drive time by hand.
func advance(seconds: float) -> void:
	for coming: Array in _coming.duplicate():
		coming[0] -= seconds
		if coming[0] <= 0.0:
			_coming.erase(coming)
			play(coming[1])
	_watch_door()
	_watch_cabin()
	_set_loop(_wheels, WHEELS_DB, _stage.pace())
	_besiege(seconds)
	_lower_curtain()


## The player walked this many metres: each stride is a step.
func walked(metres: float, outside: bool) -> void:
	_way += metres / (STRIDE_OUTSIDE if outside else STRIDE)
	while _way >= 1.0:
		_way -= 1.0
		play(STEP_DIRT if outside else STEP_WOOD, null, CROUCHED_DB if _walker.crouched else 0.0)


## The player stopped: the next walk starts its rhythm over.
func halted() -> void:
	_way = FIRST_STEP


func _on_fact(fact: Fact) -> void:
	match fact.type:
		FactTypes.CARRIAGE_ATE:
			play(EATS, HungryMouth.AT)
		FactTypes.GRAFT_CHOSEN:
			var token := StringName(fact.args["token"])
			if token != ChooseGraft.NONE:
				play(GRAFT_GROWS, CabinGrafts.EYE_AT if token == ChooseGraft.LAMP else CabinGrafts.ARM_AT)
		FactTypes.DOOR_FORCED:
			_forced = true
		FactTypes.VISITOR_FELL:
			play(SCREAM, BEHIND)
		FactTypes.VISITOR_CLIMBED:
			play(STEP_CLIMB, _door.position)
		FactTypes.STOWAWAY_HEARD:
			play(NOISES[StringName(fact.args["noise"])], ROOF)
		FactTypes.LIGHTNING_STRUCK:
			var after := _rng.randf_range(THUNDER_SOONEST, THUNDER_LATEST)
			_coming.append([after, THUNDER_NEAR if after < THUNDER_CLOSE else THUNDER_FAR])
		FactTypes.RUMOR_HEARD:
			if Engine.get_process_frames() != _began_in:
				play(PENCIL)
		FactTypes.PIECE_SET:
			# The mask goes on the player's own face.
			if StringName(fact.args["piece"]) == &"mask":
				play(CLOTH)
			else:
				play(PIECE_PLACED, _on_the_stage())
		FactTypes.CURTAIN_YANKED:
			play(CURTAIN_HAULED, _hatch.position)
		FactTypes.CURTAIN_FELL:
			play(CURTAIN_LANDS, _on_the_stage())
			play(APPLAUSE_STOPS)
		FactTypes.HOOK_HELD, FactTypes.FIND_COLLECTED:
			play(CATCH, _hatch.position)
		# A hook torn away goes in the same pull: one snap for the two.
		FactTypes.HOOK_YANKED:
			play(SNAP, _hatch.position)


# The theater is outside as any stop.
func _on_the_stage() -> Vector3:
	var stage := _view.show_stage()
	return to_local(stage.global_position).limit_length(STOP_REACH) if stage != null else Vector3.ZERO


# The rope and the cloth go by the crank, and the house by how far down the curtain is: it
# goes on while the player looks behind, and the last tooth cuts it.
func _lower_curtain() -> void:
	var speed := _curtain.speed() if Game.rules != null else 0.0
	_hold_if_any(ROPE_RUNS, speed, lerpf(0.75, 1.0, speed))
	_hold_if_any(CURTAIN_FALLS, speed, lerpf(0.8, 1.0, speed))
	var down := Game.rules.curtain_share() if Game.rules != null and Game.rules.show_holds_the_carriage() else 0.0
	_hold_if_any(APPLAUSE_FEW, smoothstep(0.0, HOUSE_FEW, down))
	_hold_if_any(APPLAUSE_MANY, smoothstep(HOUSE_MANY, 1.0, down))


func _hold_if_any(sound: StringName, share: float, speed := 1.0) -> void:
	if share > 0.01 or _held.has(sound):
		hold(sound, share if share > 0.01 else 0.0, speed)


func _on_find_blew_in(at: Vector3) -> void:
	play(PAPER, to_local(at).limit_length(STOP_REACH))


func _on_came_to_rest(at: Vector3) -> void:
	play(CAROUSEL_STOPS, to_local(at).limit_length(STOP_REACH))


# A new run is met as it is: what it opens with does not sound.
func _meet_run() -> void:
	if Game.rules == _rules and _began_in >= 0:
		return
	_rules = Game.rules
	_began_in = Engine.get_process_frames()
	_coming.clear()
	for held: StringName in _held:
		hold(held, 0.0)
	_forced = false
	_door_met = false
	_flame_out = _is_flame_out()
	_clothed = _covered()


func _on_knocked(by: StringName, strength: float) -> void:
	var louder := linear_to_db(maxf(strength, 0.1))
	if by == Carriage.SHOVE:
		play(DOOR_SHOVE, _door.position)
	elif by == Carriage.HANDS:
		play(SIEGE_HAND, _door.position)
	else:
		var def := Game.content.visitor(by) if Game.content != null else null
		if def == null:
			return
		if def.last_knock != null and Game.rules.visitor_mood(by) == RunRules.MOOD_AT_LIMIT:
			var foot := Vector3(_door.position.x, DOOR_FOOT, _door.position.z)
			_sound(KNOCK, def.last_knock, INTERIOR, KNOCK_DB + louder, foot)
		elif def.knock != null:
			_sound(KNOCK, def.knock, INTERIOR, KNOCK_DB + louder, _door.position)


# Louder and higher the faster the crank goes: what is loud here is heard on the road.
func _on_winch_clicked(speed: float) -> void:
	var tooth := play(RATCHET, _hatch.position, lerpf(RATCHET_SLOW_DB, 0.0, speed)) as AudioStreamPlayer3D
	tooth.pitch_scale = _rng.randf_range(0.85, 0.95) + 0.15 * speed


# The rope creaks while it is out with a find, and no longer.
func _on_hook_changed() -> void:
	if _hook.phase == HookView.Phase.FLY:
		play(THROW, _hatch.position)
	var held := _hook.phase == HookView.Phase.HELD
	if held and _rope == null:
		var rope := play(ROPE, _hatch.position) as AudioStreamPlayer3D
		# The winding can last longer than the recording.
		rope.finished.disconnect(rope.queue_free)
		rope.finished.connect(rope.play)
		_rope = rope
		_rope.tree_exited.connect(func() -> void: _rope = null)
	elif not held and _rope != null:
		_rope.queue_free()


func _watch_door() -> void:
	var swing := _door_swing()
	if not _door_met:
		_door_met = true
		_door_was = swing
	if swing == _door_was:
		return
	if swing > _door_was:
		var opening := play(DOOR_FORCED if _forced else DOOR_OPEN, _door.position)
		# The blow of a forced door rings on: it is a blow, not the door moving.
		_creak = null if _forced else opening
		_forced = false
	elif swing <= 0.0:
		if is_instance_valid(_creak):
			var dying := create_tween()
			dying.tween_property(_creak, ^"volume_db", -60.0, CREAK_STOPS)
			dying.tween_callback(_creak.queue_free)
		_creak = null
		play(DOOR_CLOSE, _door.position)
	_door_was = swing


func _watch_cabin() -> void:
	var out := _is_flame_out()
	if out and not _flame_out:
		play(LANTERN_OUT)
	_flame_out = out
	var clothed := _covered()
	for i: int in clothed.size():
		if clothed[i] != _clothed[i]:
			play(CLOTH, _cloths[i].position)
	_clothed = clothed
	# Taken from its hook or hung back: the same handle.
	var in_hand: bool = _carriage.get(&"lantern_in_hand")
	if in_hand != _lantern_in_hand:
		play(LANTERN_TAKEN)
	_lantern_in_hand = in_hand
	var map_up: bool = _carriage.get(&"hands_on_map")
	if map_up and not _map_up:
		play(MAP)
	_map_up = map_up


func _besiege(seconds: float) -> void:
	var besieged := Game.rules != null and Game.rules.siege_active()
	var share: float = move_toward(_crowd.get_meta(&"share", 0.0), 1.0 if besieged else 0.0, seconds / CROWD_FADE)
	_set_loop(_crowd, CROWD_DB, share)
	if not besieged:
		_hands_in = 0.0
		return
	_hands_in -= seconds
	if _hands_in <= 0.0:
		_hands_in = _rng.randf_range(HANDS_SOONEST, HANDS_LATEST)
		play(SIEGE_HAND, WALLS[_rng.randi() % WALLS.size()], _rng.randf_range(-8.0, 0.0))


func _door_swing() -> float:
	return _carriage.call(&"door_swing")


func _is_flame_out() -> bool:
	return Game.rules != null and Game.rules.flame() == RunRules.FLAME_OUT


func _covered() -> Array[bool]:
	var covered: Array[bool] = []
	for cloth: WindowCloth in _cloths:
		covered.append(cloth.covered())
	return covered


func _loop(loop_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = loop_name
	player.stream = stream
	player.bus = EXTERIOR
	player.volume_db = SILENT_DB
	add_child(player)
	return player


# From silent (0) to its loudest (1); silent, it does not play.
func _set_loop(player: AudioStreamPlayer, loudest: float, share: float) -> void:
	player.set_meta(&"share", share)
	player.volume_db = maxf(loudest + linear_to_db(maxf(share, 0.0001)), SILENT_DB)
	if share > 0.0 and not player.playing:
		player.play()
	elif share <= 0.0 and player.playing:
		player.stop()


func _sound(sound: StringName, stream: AudioStream, bus: StringName, db: float, at: Variant) -> Node:
	var pitch := _rng.randf_range(1.0 - PITCH_SPREAD, 1.0 + PITCH_SPREAD)
	var player: Node
	if at is Vector3:
		var placed := AudioStreamPlayer3D.new()
		placed.unit_size = NEAR
		placed.position = at
		placed.volume_db = minf(db, LOUDEST)
		# Without it the engine raises a sound nearer than NEAR up to its ceiling,
		# and a calm knock is as loud as a hard one beside the door.
		placed.max_db = placed.volume_db
		placed.pitch_scale = pitch
		placed.finished.connect(placed.queue_free)
		player = placed
	else:
		var around := AudioStreamPlayer.new()
		around.volume_db = db
		around.pitch_scale = pitch
		around.finished.connect(around.queue_free)
		player = around
	player.set(&"stream", stream)
	player.set(&"bus", bus)
	add_child(player)
	player.call(&"play")
	played.emit(sound)
	return player
