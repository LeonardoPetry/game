# The hook through the hatch (card #56; docs/brainstorm.md, "Paradas"): the
# player leans out over the painting of the stop, aims with the point of the
# hanging hook and throws. When something holds the rope, the rope itself tells
# what: debris keeps it still, something alive pulls at it in a rhythm. Pulling
# is insisting; the button of the plaque (stop.gd) lets go.
#
# The screen measures the aim and the tug (RopePlay) and hands only those
# numbers to the core, which decides what comes of them and what is on the rope
# (docs/arquitetura.md, section 2). What it shows of a run it reads from there:
# a run loaded with something on the rope opens here again.
#
# It stays closed while the door or the road takes the player away, and waits
# where it was under the map.
# On the trial stretch (card #153) it is given a winch: what a good throw catches is
# wound in by the player (Phase.WIND), and the core hears of it once it is in.
# Left out on purpose: the art of the hook and the rope, drawn here by script
# until it is generated; the sounds (game/sound/game_sounds.gd); the grafts that change the gathering,
# which the prototype does not have.
class_name HookView
extends Node3D

## The hook went out, came back, or waits for something else from the player.
signal changed

enum Phase { AWAY, AIM, FLY, HELD, HAUL, BACK, WIND }

const AIM_ACTIONS: Array[StringName] = [&"hook_aim_left", &"hook_aim_right", &"hook_aim_up", &"hook_aim_down"]
const FLY_SECONDS := 0.35
const HAUL_SECONDS := 0.9
const BACK_SECONDS := 0.5
## How far from the middle of a find, as a share of its height, the aim is worth
## nothing. Where the hook begins to catch is the core's to say
## (BalanceDef.hook_catch_from).
## At 1 a still find was hard and one that moves, impossible (Matheus, 22/12).
const AIM_REACH := 2.0
## How far the hanging hook sways, in radians, with a sound hand and a hurt one.
const SWAY := 0.008
const HURT_SWAY := 0.035
## Where the rope leaves the hatch and where the hook hangs, from the lens.
const HATCH := Vector3(0.35, -0.5, -1.2)
const HANG := 2.5
## Where what was wound in ends up, from the lens.
const WOUND := Vector3(0.12, 0.05, -2.3)
const ROPE := Color(0.46, 0.36, 0.25)
const IRON := Color(0.62, 0.58, 0.52)
## The hook over something it would catch.
const READY := Color(1.0, 0.86, 0.55)
## Widths and sizes as a share of the distance from the lens, so the rope keeps
## its pixels near and far.
const ROPE_WIDTH := 0.0035
const HOOK_SIZE := 0.03
const ROPE_STEPS := 14

## Under the map nothing moves and the player looks from the seat.
var covered := false:
	set(value):
		covered = value
		_look()

var phase := Phase.AWAY
## What the rope is wound in with, on the trial stretch; without it, the find comes
## by itself.
var winch: Winch

var _view: StopView
var _clock := 0.0
var _aiming_for := 0.0
var _target: StringName
var _quality := 0.0
# Where the hook lands, on the painting.
var _landing := Vector3.ZERO
var _play: RopePlay
var _pulling := false
# A controller trigger reports itself pressed at every twitch, so a pull only
# counts after hook_pull was let up.
var _let_up := true
var _won := false
# The tug tore the hook away: only the rope comes back.
var _torn := false
# A submit of this screen is being answered, so a state_changed that lets go of
# the rope is its own doing, not the core's.
var _answering := false
# A run with something on the rope came in while the carriage was riding to the
# stop: the rope is taken up once it halts.
var _awaiting_halt := false
var _hurt := false
var _catch: MeshInstance3D
var _rope := ImmediateMesh.new()
var _model: HookModel

@onready var _lens: SeatedCamera = $Lens


func _ready() -> void:
	_lens.actions = AIM_ACTIONS
	_lens.turn_speed = StopView.PERISCOPE_TURN_SPEED
	# The hand moves the aim itself, as at the periscope: chasing the cursor, it was
	# always late.
	_lens.free_look = true
	var rope := MeshInstance3D.new()
	rope.name = "Rope"
	rope.mesh = _rope
	rope.top_level = true
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	rope.material_override = material
	add_child(rope)
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_refresh)


## The view of the stop this hook reaches into, once it is ready.
func serve(view: StopView) -> void:
	_view = view
	_refresh()


## The trial stretch's winch, with the models of it and of the hook.
func give_winch(given: Winch) -> void:
	winch = given
	_model = HookModel.new()
	_lens.add_child(_model)


func is_out() -> bool:
	return phase != Phase.AWAY


## Whether the player may put the hook away or let the rope go now: not while it
## flies or comes back.
func can_stop() -> bool:
	return phase == Phase.AIM or phase == Phase.HELD or phase == Phase.WIND


func take_out() -> void:
	if is_out() or not _view.halted() or not Game.rules.can_throw_hook():
		return
	_view.lower_periscope()
	_lens.limits = _view.aim_limits()
	_lens.angles = Vector2.ZERO
	_aiming_for = 0.0
	_hurt = Game.rules.hand_is_hurt()
	_enter(Phase.AIM)


## The carriage goes: the core has let go of whatever was on the rope.
func leave() -> void:
	if is_out():
		_put_away()


## Puts the hook away, or lets go of what holds the rope.
func stop() -> void:
	if phase == Phase.HELD:
		if _answer(ReleaseHook.new()) and is_out():
			_drop_catch()
			_enter(Phase.BACK)
	elif phase == Phase.WIND:
		# Still in its place, for all the core knows.
		_drop_catch()
		_enter(Phase.BACK)
	elif phase == Phase.AIM:
		_put_away()


## The pull of the hook: throws it while aiming, pulls while something holds.
func pull() -> void:
	if covered or not _let_up:
		return
	_let_up = false
	if phase == Phase.AIM:
		_throw()
	elif phase == Phase.HELD:
		_pulling = true


## How good an aim is that lands this far from the middle of a find this tall.
static func aim_quality(miss: float, height: float) -> float:
	return clampf(1.0 - miss / (height * AIM_REACH), 0.0, 1.0)


## How the hanging hook sways after this long, in radians (pitch on x, yaw on y).
static func sway_at(time: float, hurt: bool) -> Vector2:
	var wide := HURT_SWAY if hurt else SWAY
	return Vector2(sin(time * 2.3) * 0.6, sin(time * 1.7 + 1.0)) * wide


func _process(delta: float) -> void:
	_let_up = _let_up or not Input.is_action_pressed(&"hook_pull")
	if _awaiting_halt and not covered and _view.halted():
		_refresh()
	if covered or not is_out():
		return
	_clock += delta
	match phase:
		Phase.AIM:
			_aiming_for += delta
			_lens.sway = sway_at(_aiming_for, _hurt)
			_measure()
		Phase.FLY:
			# A good throw goes to where the find is by now.
			if _quality >= _catch_from():
				_landing = _view.find_spot(_target)
			if _clock >= FLY_SECONDS:
				_land()
		Phase.HELD:
			_tug(delta)
		Phase.WIND:
			winch.step(delta, Input.is_action_pressed(&"hook_pull"))
			if winch.over():
				_wound()
		Phase.HAUL:
			if _clock >= HAUL_SECONDS:
				_again()
		Phase.BACK:
			if _clock >= BACK_SECONDS:
				_again()
	_draw()


# The nearest find the core lets the hook go for, seen or not: one the
# lightning showed is there in the dark.
func _throw() -> void:
	_measure()
	_enter(Phase.FLY)


# What a throw now would be worth, and at which find.
func _measure() -> void:
	_landing = _view.aimed_at(_lens)
	_quality = 0.0
	_target = &""
	var nearest := INF
	for id: StringName in Game.rules.finds_to_hook():
		var spot := _view.find_spot(id)
		var at := _view.aimed_at(_lens, spot.z if spot != StopView.OUT_OF_REACH else NAN)
		var miss := spot.distance_to(at)
		if miss < nearest:
			_landing = at
			nearest = miss
			_target = id
			_quality = aim_quality(miss, Game.content.find(id).height)


func _catch_from() -> float:
	return Game.content.balance().hook_catch_from


## Whether a throw now would catch something: the hook lights up to say it.
func ready_to_catch() -> bool:
	return phase == Phase.AIM and _quality >= _catch_from()


func _wound() -> void:
	_won = false
	winch.stop()
	if not Game.submit(PullHook.new(_target, _quality)):
		_put_away()
	elif Game.rules.held_by() != &"":
		_hold()
	else:
		_again()


func _land() -> void:
	_won = false
	if winch != null and _quality >= _catch_from():
		winch.begin()
		_catch_find()
		_enter(Phase.WIND)
		return
	if not Game.submit(PullHook.new(_target, _quality)):
		_put_away()
	elif Game.rules.held_by() != &"":
		_hold()
	elif _won:
		_catch_find()
		_enter(Phase.HAUL)
	else:
		_enter(Phase.BACK)


func _hold() -> void:
	_play = RopePlay.new(Game.rules.held_by() == RunRules.ALIVE)
	_pulling = false
	_catch_find()
	_enter(Phase.HELD)


func _tug(delta: float) -> void:
	_pulling = _pulling and Input.is_action_pressed(&"hook_pull")
	_play.step(delta, _pulling)
	if not _play.over():
		return
	_won = false
	_answer(InsistHook.new(_play.quality()))
	# Someone who followed the rope to the door has already closed this.
	if not is_out():
		return
	if _won:
		_enter(Phase.HAUL)
	else:
		_torn = not Game.rules.has_hook()
		_drop_catch()
		_enter(Phase.BACK)


func _answer(command: Command) -> bool:
	_answering = true
	var applied := Game.submit(command)
	_answering = false
	return applied


func _again() -> void:
	_drop_catch()
	if Game.rules.can_throw_hook():
		_enter(Phase.AIM)
	else:
		_put_away()


func _enter(next: Phase) -> void:
	phase = next
	_clock = 0.0
	_torn = _torn and phase == Phase.BACK
	# Once thrown, the view stays on the rope the player has to read.
	_lens.still = phase != Phase.AIM
	_look()
	_draw()
	changed.emit()


func _put_away() -> void:
	_drop_catch()
	if winch != null:
		winch.stop()
		_model.hide()
	_rope.clear_surfaces()
	_enter(Phase.AWAY)


func _look() -> void:
	if _view == null:
		return
	if is_out() and not covered:
		_lens.make_current()
	elif _lens.current:
		_view.look_from_seat(_lens)


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.FIND_COLLECTED:
		_won = true


# The door takes the player away (the road and a new run do it in leave); a run
# loaded with something on the rope brings them back here.
func _refresh() -> void:
	if _view == null:
		return
	var rules := Game.rules
	_awaiting_halt = false
	_hurt = rules != null and rules.hand_is_hurt()
	if is_out():
		# The core may let go on its own: a day that turns, a run swapped in.
		var let_go := phase == Phase.HELD and not _answering and rules != null and rules.held_by() == &""
		if rules == null or rules.visitor_at_door() != &"" or let_go:
			_put_away()
	elif rules != null and rules.held_by() != &"":
		_awaiting_halt = not _view.halted()
		if _awaiting_halt:
			return
		_target = rules.held_find()
		_lens.limits = _view.aim_limits()
		_lens.angles = _view.angles_to(_view.find_spot(_target))
		_hold()


# The find on the hook: the painting no longer has it once the core gives it
# away, so the one that moves is a copy.
func _catch_find() -> void:
	_drop_catch()
	_catch = _view.find_on_hook(_target)
	_landing = _view.find_spot(_target)


func _drop_catch() -> void:
	if _catch != null:
		_view.clear_hook(_catch)
		_catch = null


func _draw() -> void:
	_rope.clear_surfaces()
	if not is_out():
		return
	var eye := _lens.global_position
	var hatch := _lens.global_transform * HATCH
	if _model != null:
		_model.show()
		hatch = _model.rope_from()
	var hanging := _lens.global_transform * Vector3(0.0, 0.0, -HANG)
	var landing := _view.to_painting(_landing)
	var point := hanging
	var slack := 0.15
	match phase:
		Phase.FLY:
			point = hanging.lerp(landing, smoothstep(0.0, 1.0, _clock / FLY_SECONDS))
		Phase.HELD:
			slack = 0.0 if _play.surging() else 0.15 * (1.0 - _play.tension)
			point = landing + _strain()
		Phase.HAUL:
			point = landing.lerp(hatch, smoothstep(0.0, 1.0, _clock / HAUL_SECONDS))
			slack = 0.03
		Phase.WIND:
			slack = 0.03 * (1.0 - winch.speed)
			# It hangs over the winch at the end, and does not go into it.
			point = landing.lerp(_lens.global_transform * WOUND, smoothstep(0.0, 1.0, winch.progress))
			point += _lens.global_basis.y * 0.006 * eye.distance_to(point) * winch.strain * sin(_clock * 55.0)
		Phase.BACK:
			point = landing.lerp(hanging, smoothstep(0.0, 1.0, _clock / BACK_SECONDS))
			slack = 0.3
	if _catch != null:
		_catch.global_position = point
		if _model != null:
			_catch.global_position += _view.swing(_catch, winch.progress if phase == Phase.WIND else 0.0, _clock)
	var tied := point
	if _model != null:
		_model.turn(winch.angle(), winch.noise() * 0.4 + winch.strain)
		tied = _model.lay(point, hatch, eye, ready_to_catch(), not _torn)
	elif not _torn:
		tied = _draw_hook(point, hatch, eye)
	_draw_rope(hatch, tied, slack, eye)


# What the rope tells: the pull of something alive drags the hook away in jerks,
# and a rope about to snap shivers whoever holds it.
func _strain() -> Vector3:
	var away := Vector3.ZERO
	if _play.surging():
		away = _lens.global_basis.x * (0.22 + 0.05 * sin(_clock * 31.0))
	var tight := maxf(_play.tension - RopePlay.HIGH, 0.0) / (1.0 - RopePlay.HIGH)
	return away + _lens.global_basis.y * (0.08 * tight * sin(_clock * 55.0))


func _draw_rope(from: Vector3, to: Vector3, slack: float, eye: Vector3) -> void:
	var points := PackedVector3Array()
	var length := from.distance_to(to)
	for step: int in ROPE_STEPS + 1:
		var at := step / float(ROPE_STEPS)
		points.append(from.lerp(to, at) + Vector3.DOWN * (4.0 * at * (1.0 - at) * slack * length))
	_ribbon(points, ROPE, eye)


# Its point is where it aims: from there it bends away from the hatch and comes
# back along the shank. Answers where the rope is tied, at the end of it.
func _draw_hook(point: Vector3, hatch: Vector3, eye: Vector3) -> Vector3:
	var size := HOOK_SIZE * eye.distance_to(point)
	var ahead := (point - eye).normalized()
	var back := (hatch - point).slide(ahead).normalized() * size
	var side := ahead.cross(back)
	var points := PackedVector3Array([point])
	for step: int in 7:
		var turn := PI * step / 6.0
		points.append(point + side * (0.4 - 0.4 * cos(turn)) - back * (0.1 + 0.4 * sin(turn)))
	points.append(point + side * 0.8 + back * 1.1)
	_ribbon(points, READY if ready_to_catch() else IRON, eye)
	return points[-1]


# A strip that faces the lens, as wide near as far.
func _ribbon(points: PackedVector3Array, color: Color, eye: Vector3) -> void:
	_rope.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in points.size():
		var along := points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
		var to_eye := eye - points[index]
		var side := along.cross(to_eye).normalized() * (ROPE_WIDTH * 0.5 * to_eye.length())
		for edge: Vector3 in [points[index] - side, points[index] + side]:
			_rope.surface_set_color(color)
			_rope.surface_add_vertex(edge)
	_rope.surface_end()
