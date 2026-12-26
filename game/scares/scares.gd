# When the player is frightened by what does them no harm (card #207): in the trial
# stretch (card #153) Matheus liked each scare and had too many together, so here they
# are spread over the whole run (24/12). At most one a road, never the same one twice
# running, whole roads with nothing, and a little more often as the run goes on.
# The numbers are a Proposta until both have played a run with them.
# Only the screen's (docs/arquitetura.md, section 12): but for whoever comes in by the
# window or the hatch and puts out the lantern, as the player would (cards #201 and
# #200), it changes nothing. No rule asks for it, it is not in
# the save, and it draws from no generator of the run. What each road has comes from the
# seed and the number of the road, so the same run frightens at the same places.
# Whoever spies is the last one the player turned away (card #199) or, with nobody
# turned away yet, someone still out there. Never the Apresentador, whom a look holds.
# It is the same for a human and an impostor, and never while someone is at the door:
# it would pass for a clue about them.
# But for who calls from outside and the carriage's wood, which feels what comes
# (game/scares/omen.gd), and the window's frame under a hand, the only sound of a fright is the player's own
# breath: a scream and strings were tried, and were not of this game (Matheus, 24/12).
# It stays in their body for some seconds (game/sound/nerves.gd).
# Left out on purpose: sanity (card #25).
class_name Scares
extends Node3D

## Fingers tap on the frame of a window, for the first time this visit.
signal tapped(left: bool)
## Something comes in by a window.
signal reached_in(left: bool)
## Someone calls from outside, for the first time on this road.
signal called
## Someone walks on the roof, and then forces the hatch.
signal walked_above
signal hatch_forced

const NONE := &""
## Whoever spies by a window; one on the bench who is not as the player left them; and
## whoever was left at the door on the way here, who calls from outside.
const WINDOW := &"window"
const RIDER := &"rider"
const CALL := &"call"
## Steps on the roof, and the hatch forced from outside.
const ROOF := &"roof"
## What a road may have.
const KINDS: Array[StringName] = [WINDOW, RIDER, CALL, ROOF]
## The chance of a road having one, at the beginning and after so many roads.
const CHANCE := Vector2(0.45, 0.75)
const GROWS_OVER := 10.0
## The first road is the first knock's (card #134).
const FIRST_ROAD := 2
## Where on the road it comes, as a share of it.
const WHEN := Vector2(0.25, 0.6)
## The face at the lens comes once a run, no sooner than one of these roads.
const LENS_ROAD := Vector2i(3, 6)
## After a fright, so many seconds without another: two in a row spend each other.
const REST := 20.0
const GASP := preload("res://assets/audio/scares/gasp.wav")
const TAPS_DB := 2.0
## With less than this left of the road, whoever is on the roof would be stopped halfway:
## the creaks, the walk and the shoves. So they come early, up to this share of it.
const ROOF_TAKES := 24.0
const ROOF_BY := 0.4
## The frame under the arm: thin, or it would pass for the stowaway's lean on the roof
## (card #99) or for the carriage's own creak, which is deep.
const ARM_PITCH := 1.7

@export var walker: CabinWalker
@export var view: StopView
@export var sounds: GameSounds
@export var nerves: Nerves
@export var riders: BenchRiders
## What a hand that comes in by the window is after.
@export var lantern: Node3D
## What is forced from the roof, and the dust that falls from it.
@export var hatch: Node3D
@export var dust: CPUParticles3D

## Seconds left before another may come.
var rest := 0.0
## What this road has and has not had yet.
var planned := NONE
var window: WindowSpy
var roof: RoofWalker
var restless: RestlessRider
var left_out := LeftOut.new()
## What the carriage feels before a window has someone, or the door a knock.
var omen := Omen.new()
var lens := LensFace.new()

var _rules: RunRules
var _road := 0
var _riding := false
var _when := 0.0
var _last := NONE
var _lens_road := 0
var _lens_spent := false
var _told_of_taps := false
var _breath := AudioStreamPlayer.new()


func _ready() -> void:
	_breath.name = "Breath"
	_breath.bus = &"Interior"
	_breath.stream = GASP
	add_child(_breath)
	window = WindowSpy.new(walker, lantern)
	add_child(window)
	add_child(lens)
	roof = RoofWalker.new(walker, sounds, hatch, dust)
	add_child(roof)
	roof.walked.connect(_on_walked_above)
	roof.forced.connect(hatch_forced.emit)
	roof.given_up.connect(func() -> void: rest = REST)
	roof.broke_in.connect(_on_light_found)
	add_child(left_out)
	left_out.called.connect(_on_called)
	restless = RestlessRider.new(riders, walker)
	add_child(restless)
	restless.changed.connect(_on_changed)
	restless.found.connect(func() -> void: rest = REST)
	window.came.connect(_on_came)
	window.seen.connect(frighten)
	window.tapped.connect(_on_tapped)
	window.reached_in.connect(_on_reached_in)
	window.found_the_light.connect(_on_light_found)
	lens.seen.connect(_on_face)


func _process(delta: float) -> void:
	advance(delta)


## Moves it all on by this many seconds. Public for the tests, which drive time by hand.
func advance(seconds: float) -> void:
	if Game.rules != _rules:
		_meet_run()
	if _rules == null or _rules.run_ended():
		quiet()
		return
	rest = maxf(rest - seconds, 0.0)
	var allowed := _allowed()
	_follow_the_road()
	# Warned of again from the first creak, once the moment allows them.
	if not allowed:
		omen.call_off()
	var free := rest <= 0.0 and restless.doing != RestlessRider.Doing.CHANGED
	if planned != NONE and allowed and free and not omen.busy() and _rules.road_progress() >= _when:
		match planned:
			WINDOW:
				# Close to a knock, one creak would pass for the other's.
				if _rules.seconds_to_knock() > Omen.WARNS * 2.0:
					omen.of(_send_to_the_window)
			ROOF:
				if _rules.road_seconds_left() >= ROOF_TAKES:
					omen.of(_send_to_the_roof)
				else:
					planned = NONE
			RIDER:
				restless.send(_rng_of(_rules.state.run_seed, _road))
			CALL:
				left_out.send(Game.content.visitor(_left_behind()).voice, hash([_rules.state.run_seed, _road]))
		if planned not in [WINDOW, ROOF]:
			planned = NONE
	# The knock comes also with the map open: so does its warning.
	omen.feel_knock(_rules.seconds_to_knock() if _rules.state.region != &"" and not nerves.at_door() else INF)
	omen.advance(seconds)
	window.advance(seconds, allowed and _rules.on_road())
	# They go on under the map; a knock, or the end of the road, sends them off.
	if not allowed and not walker.covered or not _rules.on_road():
		roof.send_off()
	roof.advance(seconds)
	restless.advance(seconds, allowed and _rules.on_road())
	left_out.advance(seconds, allowed)
	_watch_the_lens(allowed)
	lens.advance(seconds)


## Nothing on its way, and nobody anywhere.
func quiet() -> void:
	planned = NONE
	omen.call_off()
	window.quiet()
	roof.quiet()
	restless.quiet()
	left_out.quiet()
	lens.quiet()


## What this road of the run has, from 1, after the last one that came.
static func kind_on(run_seed: int, road: int, last: StringName, kinds := KINDS) -> StringName:
	var rng := _rng_of(run_seed, road)
	var chance := lerpf(CHANCE.x, CHANCE.y, minf(road / GROWS_OVER, 1.0))
	var comes := rng.randf() < chance
	var fresh := kinds.filter(func(kind: StringName) -> bool: return kind != last)
	if road < FIRST_ROAD or not comes or fresh.is_empty():
		return NONE
	return fresh[rng.randi() % fresh.size()]


## The sight, the breath caught at it, and what it leaves in the body.
func frighten() -> void:
	rest = REST
	_breath.play()
	nerves.startle()


func _meet_run() -> void:
	_rules = Game.rules
	quiet()
	rest = 0.0
	_road = 0
	_riding = false
	_last = NONE
	_lens_spent = false
	if _rules != null:
		# Whatever a run picked up on the road had there is behind it.
		_road = _roads()
		_riding = _rules.on_road()
		_lens_road = _rng_of(_rules.state.run_seed, 0).randi_range(LENS_ROAD.x, LENS_ROAD.y)


# A road begins, or ends with whoever nobody saw.
func _follow_the_road() -> void:
	if not _rules.on_road():
		# Whoever was on the way to a window does not come to a stop.
		omen.call_off()
		_riding = false
		planned = NONE
		window.send_off()
		restless.call_off()
		left_out.quiet()
		return
	if _riding:
		return
	_riding = true
	_road = _roads()
	var can := _possible()
	planned = kind_on(_rules.state.run_seed, _road, _last, can)
	# With nothing but the last kind possible, a quiet road is what parts two of it.
	if can.all(func(kind: StringName) -> bool: return kind == _last):
		_last = NONE
	# Another number than the kind's, or it would say which comes.
	_when = _rng_of(_rules.state.run_seed, -_road).randf_range(WHEN.x, ROOF_BY if planned == ROOF else WHEN.y)


# The lens is raised at a stop, whoever may be on the roof: once a run.
func _watch_the_lens(allowed: bool) -> void:
	if not view.periscope_up or not allowed:
		lens.quiet()
		return
	# Unlit, the eyepiece is black: the breath would be caught at nothing.
	if _lens_spent or rest > 0.0 or restless.doing == RestlessRider.Doing.CHANGED or _road < _lens_road or not _rules.search_sees(StopView.PERISCOPE):
		return
	lens.meet(_someone_outside(), view.get_viewport().get_camera_3d())


# What there is someone for, on this road.
func _possible() -> Array[StringName]:
	var can: Array[StringName] = []
	if _someone_outside() != NONE and not (_rules.window_covered() and _rules.left_window_covered()):
		can.append(WINDOW)
	# With a stowaway up there (card #99), steps would tell of them.
	if _someone_outside() != NONE and _rules.stowaway() == NONE:
		can.append(ROOF)
	if not restless.able().is_empty():
		can.append(RIDER)
	if _left_behind() != NONE:
		can.append(CALL)
	return can


# Nobody at the door or leaving it, no crowd, no scene, and the player's eyes on the cabin.
func _allowed() -> bool:
	return _rules.state.region != &"" and not nerves.at_door() and not _rules.siege_active() and not _rules.ringmaster_waits() and not walker.covered


# Of whoever was turned away and hides on the roof the player knows nothing: they spy
# as if they had left, or another face would say where they are.
func _someone_outside() -> StringName:
	for turned: StringName in _refused(_rules.state.facts.entries()):
		if _still_out(turned) and BenchRiders.body_of(turned) != null:
			return turned
	var strangers := _rules.state.visitors.keys().filter(_is_outside)
	strangers.sort()
	return strangers[_rng_of(_rules.state.run_seed, _road).randi() % strangers.size()] if not strangers.is_empty() else NONE


# The last one turned away between the road before and this one, if they are still out
# there: whoever the Apresentador took does not call.
func _left_behind() -> StringName:
	var facts := _rules.state.facts.entries()
	var roads := 0
	var from := facts.size()
	while from > 0 and roads < 2 and facts[from - 1].type != FactTypes.REGION_ENTERED:
		from -= 1
		roads += int(facts[from].type == FactTypes.ROAD_TAKEN)
	var to := facts.size() - 1
	while to > from and facts[to].type != FactTypes.ROAD_TAKEN:
		to -= 1
	for turned: StringName in _refused(facts.slice(from, to + 1)):
		if _still_out(turned) and _has_voice(turned):
			return turned
	return NONE


# Whoever was refused at the door in these facts, the last one first. What counts is how
# their last visit ended: ignored and then given oil, nobody was refused. The crowd of a
# siege (VISITOR_ABANDONED) never came to it.
static func _refused(facts: Array[Fact]) -> Array[StringName]:
	var met: Array[StringName] = []
	var refused: Array[StringName] = []
	for index: int in range(facts.size() - 1, -1, -1):
		if not RunRules.ENCOUNTER_ENDS.has(facts[index].type):
			continue
		var visitor := StringName(facts[index].args["visitor"])
		if not met.has(visitor) and RunRules.TURNED_AWAY.has(facts[index].type):
			refused.append(visitor)
		met.append(visitor)
	return refused


# As at the door, a voice the catalog refuses is as none.
static func _has_voice(visitor_id: StringName) -> bool:
	var voice := Game.content.visitor(visitor_id).voice
	return voice != null and ContentDB.check_voice(visitor_id, voice).is_empty()


# As far as the player knows: whoever hides on the roof left, for them.
func _still_out(visitor_id: StringName) -> bool:
	return _rules.state.visitors[visitor_id].place in [VisitorInstance.AWAY, VisitorInstance.ON_ROOF]


func _is_outside(visitor_id: StringName) -> bool:
	return _rules.state.visitors[visitor_id].place == VisitorInstance.AWAY and BenchRiders.body_of(visitor_id) != null


func _roads() -> int:
	return _rules.state.facts.count(FactTypes.ROAD_TAKEN)


static func _rng_of(run_seed: int, road: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([&"scares", run_seed, road])
	return rng


func _send_to_the_window() -> void:
	planned = NONE
	window.send(_someone_outside())


func _send_to_the_roof() -> void:
	planned = NONE
	if _rules.stowaway() == NONE:
		roof.send(_someone_outside())


func _on_walked_above() -> void:
	_last = ROOF
	walked_above.emit()


func _on_came() -> void:
	_last = WINDOW
	_told_of_taps = false


# No breath is caught at it: they find it by themselves, and only then do they rest.
func _on_changed() -> void:
	_last = RIDER
	rest = REST


func _on_called() -> void:
	_last = CALL
	called.emit()


func _on_face() -> void:
	_lens_spent = true
	frighten()


func _on_reached_in(left: bool, at: Vector3) -> void:
	(sounds.play(GameSounds.ROOF_LEAN, at) as AudioStreamPlayer3D).pitch_scale = ARM_PITCH
	reached_in.emit(left)


# From the window or the hatch. The only thing a scare does to the run, and by the
# command the player has for it: they may light it again (WindowSpy.light_to_take), and
# the save and the rules see no more than that.
func _on_light_found() -> void:
	frighten()
	if WindowSpy.light_to_take():
		Game.submit(PutOutLantern.new())


func _on_tapped(left: bool, at: Vector3) -> void:
	sounds.play(GameSounds.SIEGE_HAND, at, TAPS_DB)
	if not _told_of_taps:
		_told_of_taps = true
		tapped.emit(left)
