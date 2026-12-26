# The hook through the hatch (card #56; docs/brainstorm.md, "Paradas"): the
# player leans out over the painting of the stop, aims with the point of the
# hanging hook and throws. What a good throw catches is wound in with the winch, by
# holding the same button (card #214; winch.gd). The rope itself tells what is on it:
# debris keeps it still, something alive tugs at it in a rhythm. leave_post lets go.
#
# The screen measures the aim and the winding and hands only that to the core,
# which decides what comes of it and what is on the rope (docs/arquitetura.md,
# section 2). What it shows of a run it reads from there: a run loaded with the rope
# out opens here again, with all of it to wind.
#
# It stays closed while the door or the road takes the player away, and waits
# where it was under the map.
# Left out on purpose: the models of the hook and the winch (hook_model.gd) and the
# sounds (game/sound/game_sounds.gd).
class_name HookView
extends Node3D

## The hook went out, came back, or waits for something else from the player.
signal changed
## A tooth of the winch's ratchet went by, with the crank going this fast (0 to 1).
signal clicked(speed: float)

enum Phase { AWAY, AIM, FLY, HELD, HAUL, BACK }

const AIM_ACTIONS: Array[StringName] = [&"hook_aim_left", &"hook_aim_right", &"hook_aim_up", &"hook_aim_down"]
const FLY_SECONDS := 0.35
const HAUL_SECONDS := 0.5
const BACK_SECONDS := 0.5
## How far from the middle of a find, as a share of its height, the aim is worth
## nothing. Where the hook begins to catch is the core's to say
## (BalanceDef.hook_catch_from). At 1 a still find was hard and one that moves,
## impossible (Matheus, 22/12, card #153).
const AIM_REACH := 2.0
## How far the hanging hook sways, in radians, with a sound hand and a hurt one,
## which must miss at times whatever AIM_REACH forgives.
const SWAY := 0.008
const HURT_SWAY := 0.07
## Where the hook hangs, ahead of the lens.
## Where the arm of the glove comes from, under the picture, from the lens.
const SHOULDER := Vector3(0.35, -0.5, -1.2)
const HANG := 2.5
## Where what was wound in ends up, from the lens: over the winch, not into it.
const WOUND := Vector3(0.12, 0.05, -2.3)
const ROPE := Color(0.46, 0.36, 0.25)
## The drop of oil the glove takes (card #164).
const DROP := Color(1.0, 0.86, 0.55)
## Its width as a share of the distance from the lens, so the rope keeps its pixels
## near and far.
const ROPE_WIDTH := 0.0035
## Something alive tugs at the rope for this long, this often.
const TUG_EVERY := 1.3
const TUG_LASTS := 0.45
## Clicks of the ratchet in all of the rope.
const TEETH := 44
## The core hears of the noise in parcels of this many PassTime steps of its loudest,
## and not at every frame.
const PARCEL := 5
const ROPE_STEPS := 14

## Under the map nothing moves and the player looks from the seat.
var covered := false:
	set(value):
		covered = value
		_look()

var phase := Phase.AWAY

var _view: StopView
var _clock := 0.0
var _aiming_for := 0.0
var _target: StringName
var _quality := 0.0
# Where the hook lands, on the painting.
var _landing := Vector3.ZERO
var _winch := Winch.new()
# Whose rope is on the winch, and which find: put away by a knock, it comes back as
# far in as it was.
var _wound_run: RunRules
var _wound_find: StringName
var _until_click := 0.0
# The noise the core has not heard of yet, in PassTime steps of the loudest.
var _loud := 0.0
# Where the hook is, and where it was as it began to come back.
var _point := Vector3.ZERO
var _left_at := Vector3.ZERO
var _pulling := false
# A controller trigger reports itself pressed at every twitch, so a pull only
# counts after hook_pull was let up.
var _let_up := true
var _won := false
# The rope pulled back tore the hook away: only the rope comes back.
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
var _model := HookModel.new()

@onready var _lens: SeatedCamera = $Lens


func _ready() -> void:
	_lens.actions = AIM_ACTIONS
	_lens.turn_speed = StopView.PERISCOPE_TURN_SPEED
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
	_lens.add_child(_model)
	# After the lens turns: the winch goes with it, and the rope would trail behind.
	process_priority = 1
	_winch.yanked.connect(_on_yanked)
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_refresh)


## The view of the stop this hook reaches into, once it is ready.
func serve(view: StopView) -> void:
	_view = view
	_refresh()


func is_out() -> bool:
	return phase != Phase.AWAY


## Whether the player may put the hook away or let the rope go now: not while it
## flies or comes back.
func can_stop() -> bool:
	return phase == Phase.AIM or phase == Phase.HELD


func take_out() -> void:
	if is_out() or not _view.halted() or not Game.rules.can_throw_hook():
		return
	_view.lower_periscope()
	_lens.limits = _view.aim_limits()
	_lens.angles = Vector2.ZERO
	_aiming_for = 0.0
	_hurt = Game.rules.hand_is_hurt()
	_enter(Phase.AIM)


## How strained the rope is while it is wound, from 0 to 1.
func strain() -> float:
	return _winch.strain if phase == Phase.HELD else 0.0


## The carriage goes: the core has let go of whatever was on the rope.
func leave() -> void:
	if is_out():
		_put_away()


## Puts the hook away, or lets go of the rope.
func stop() -> void:
	if phase == Phase.HELD:
		if _answer(ReleaseHook.new()) and is_out():
			_drop_catch()
			_enter(Phase.BACK)
	elif phase == Phase.AIM:
		_put_away()


## The pull of the hook: throws it while aiming, winds while it is held.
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
	# The core refuses the rope while the Apresentador waits (card #160), and a refusal
	# reads here as the hook put away: PointOutScreen gets the player up this same frame.
	if covered or not is_out() or (Game.rules != null and Game.rules.ringmaster_waits()):
		return
	_clock += delta
	match phase:
		Phase.AIM:
			_aiming_for += delta
			_lens.sway = sway_at(_aiming_for, _hurt)
			_measure()
		Phase.FLY:
			# A good throw goes to where the find is by now (card #175).
			if _catches():
				_landing = _view.find_spot(_target)
			if _clock >= FLY_SECONDS:
				_land()
		Phase.HELD:
			_wind(delta)
		Phase.HAUL:
			if _clock >= HAUL_SECONDS:
				_again()
		Phase.BACK:
			if _clock >= BACK_SECONDS:
				_again()
	_draw()


func _throw() -> void:
	_measure()
	_enter(Phase.FLY)


## Whether a throw now would catch something: the hook lights up to say it.
func ready_to_catch() -> bool:
	return phase == Phase.AIM and _catches()


func _catches() -> bool:
	return _target != &"" and _quality >= Game.content.balance().hook_catch_from


# What a throw now would be worth, and at which find: the nearest the core lets the
# hook go for, seen or not, since one the lightning showed is there in the dark.
func _measure() -> void:
	_landing = _view.aimed_at(_lens)
	_quality = 0.0
	_target = &""
	var nearest := INF
	for id: StringName in Game.rules.finds_to_hook():
		var spot := _view.find_spot(id)
		var at := _view.aimed_at(_lens, spot.z)
		var miss := spot.distance_to(at)
		if miss < nearest:
			nearest = miss
			_target = id
			_quality = aim_quality(miss, Game.content.find(id).height) if _view.in_reach(id) else 0.0
			# A miss falls on the plane of the stop: as deep as what goes round behind
			# (card #175), it would go through the ground.
			_landing = at if _catches() else _view.aimed_at(_lens)


func _land() -> void:
	_won = false
	if not Game.submit(PullHook.new(_target, _quality)):
		_put_away()
	elif Game.rules.held_by() != &"":
		_winch.begin()
		_hold()
	else:
		_enter(Phase.BACK)


func _hold() -> void:
	if _wound_run != Game.rules or _wound_find != _target:
		_winch.begin()
	_winch.stop()
	_wound_run = Game.rules
	_wound_find = _target
	_until_click = 0.0
	_loud = 0.0
	_pulling = false
	_catch_find()
	_enter(Phase.HELD)


func _wind(delta: float) -> void:
	var numbers := Game.content.balance()
	_pulling = _pulling and Input.is_action_pressed(&"hook_pull")
	_winch.step(delta, _pulling, numbers)
	# The pull back may have ended this: the hook gone, or someone at the door.
	if phase != Phase.HELD:
		return
	_click(delta)
	_loud += _winch.noise(numbers) * minf(delta, Winch.LONGEST_STEP) * PassTime.STEPS_PER_SECOND
	if _loud >= PARCEL:
		_loud -= PARCEL
		_answer(RattleWinch.new(PARCEL))
	if _winch.over():
		_won = false
		_answer(WindIn.new())
		if _won and is_out():
			_enter(Phase.HAUL)


# A tooth at a time.
func _click(delta: float) -> void:
	_until_click -= delta * _winch.speed * TEETH / Game.content.balance().winch_seconds
	if _winch.speed <= 0.0:
		_until_click = 0.0
	elif _until_click <= 0.0:
		_until_click = 1.0
		clicked.emit(_winch.speed)


# The rope stays in the player's hands unless the hook went or someone came along it,
# who has already closed this. To wind again they press anew.
func _on_yanked() -> void:
	_pulling = false
	_answer(YankRope.new())
	if is_out() and Game.rules.held_by() == &"":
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
	_left_at = _point
	_torn = _torn and phase == Phase.BACK
	# Once thrown, the view stays on the rope the player has to read.
	_lens.still = phase != Phase.AIM
	_look()
	_draw()
	changed.emit()


func _put_away() -> void:
	_drop_catch()
	_rope.clear_surfaces()
	_model.hide()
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
	_model.show()
	_model.turn(_winch.angle(), _winch.noise(Game.content.balance()) * 0.4 + _winch.strain if phase == Phase.HELD else 0.0)
	var hatch := _model.rope_from()
	var shoulder := _lens.global_transform * SHOULDER
	var wound := _lens.global_transform * WOUND
	var hanging := _lens.global_transform * Vector3(0.0, 0.0, -HANG)
	var landing := _view.to_painting(_landing)
	var point := hanging
	var slack := 0.15
	match phase:
		Phase.FLY:
			point = hanging.lerp(landing, smoothstep(0.0, 1.0, _clock / FLY_SECONDS))
		Phase.HELD:
			slack = 0.0 if tugged() else 0.03 * (1.0 - _winch.speed)
			point = landing.lerp(wound, smoothstep(0.0, 1.0, _winch.progress))
			point += _pulled(eye.distance_to(point))
		Phase.HAUL:
			point = _left_at.lerp(hatch, smoothstep(0.0, 1.0, _clock / HAUL_SECONDS))
			slack = 0.03
		Phase.BACK:
			point = _left_at.lerp(hanging, smoothstep(0.0, 1.0, _clock / BACK_SECONDS))
			# More would hang out of the picture, the winch being in it.
			slack = 0.08
	_point = point
	if _catch != null:
		_catch.global_position = point
	var tied := _model.lay(point, hatch, eye, ready_to_catch(), not _torn)
	var target := Game.content.find(_target) if _target != &"" and Game.rules.graft == ChooseGraft.GLOVE else null
	if target != null and target.arm_keeps > 0:
		# The forearm reaches past the ordinary rope. A second line curls back
		# to the hatch with its share of the oil on a successful haul.
		var wrist := shoulder.lerp(tied, 0.55)
		var elbow := shoulder.lerp(wrist, 0.45) + _lens.global_basis.x * 0.16
		for side: int in [-1, 1]:
			var joint := elbow + _lens.global_basis.x * side * 0.045
			_ribbon(PackedVector3Array([shoulder, joint, wrist]), Color("995332"), eye, 3.0)
		if phase == Phase.HAUL:
			var drop := wrist.lerp(shoulder, clampf(_clock * 2.0 / HAUL_SECONDS, 0.0, 1.0))
			_ribbon(PackedVector3Array([drop, drop.lerp(wrist, 0.1)]), DROP, eye, 2.0)
		hatch = wrist
	_draw_rope(hatch, tied, slack, eye)


## Whether something alive tugs at the rope now: the player sees it before they
## choose how hard to wind.
func tugged() -> bool:
	return phase == Phase.HELD and Game.rules.held_by() == RunRules.ALIVE and fmod(_clock, TUG_EVERY) >= TUG_EVERY - TUG_LASTS


# What the rope tells: something alive drags the hook aside in jerks, and a rope about
# to be pulled back shivers. As wide on the screen near as far.
func _pulled(away: float) -> Vector3:
	var aside := _lens.global_basis.x * (0.028 + 0.006 * sin(_clock * 31.0)) if tugged() else Vector3.ZERO
	return (aside + _lens.global_basis.y * (0.006 * _winch.strain * sin(_clock * 55.0))) * away


func _draw_rope(from: Vector3, to: Vector3, slack: float, eye: Vector3) -> void:
	var points := PackedVector3Array()
	var length := from.distance_to(to)
	for step: int in ROPE_STEPS + 1:
		var at := step / float(ROPE_STEPS)
		points.append(from.lerp(to, at) + Vector3.DOWN * (4.0 * at * (1.0 - at) * slack * length))
	_ribbon(points, ROPE, eye)


# A strip that faces the lens, as wide near as far.
func _ribbon(points: PackedVector3Array, color: Color, eye: Vector3, width := 1.0) -> void:
	_rope.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in points.size():
		var along := points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]
		var to_eye := eye - points[index]
		var side := along.cross(to_eye).normalized() * (ROPE_WIDTH * width * 0.5 * to_eye.length())
		for edge: Vector3 in [points[index] - side, points[index] + side]:
			_rope.surface_set_color(color)
			_rope.surface_add_vertex(edge)
	_rope.surface_end()
