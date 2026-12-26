# Whoever spies on the player by a window of the cabin (card #199, Matheus's idea from
# The Mortuary Assistant; felt in the trial stretch of card #153): they stand at the
# edge of the opening, put there only while the player looks away from it. Unnoticed,
# they tap on its frame. Seen, they freeze, thrash and are pulled away behind it
# (game/scares/spy_figure.gd). No leap at the player: Matheus had it out (24/12), what
# frightens there is having been watched.
# The face is large, lit and still: small and quick it was only a stain (24/12).
# When one may come is game/scares/scares.gd's. This one knows of the rules
# only the cloths and the lantern.
# Ignored for longer, an arm comes in after the lantern (card #201), too long to be one,
# feeling its way. If it finds it, the light goes out. To look at the hand or the face,
# or to let the cloth down, drives it out; in the dark there is nothing to find.
# The hand is seen as the face is, with the eyes on it: at the edge of the view it goes
# on, or a lantern carried in the hand, always in view, would never be taken.
# Left out on purpose: any harm but the dark.
class_name WindowSpy
extends Node3D

## The player saw them, just now.
signal seen
## They are there, unseen.
signal came
## Their fingers on the frame, from this spot of the cabin.
signal tapped(left: bool, at: Vector3)
## Their arm is in, by this window, from this spot of the cabin.
signal reached_in(left: bool, at: Vector3)
## And has the lantern.
signal found_the_light

enum Doing { NOTHING, WAITING, SPYING, LEAVING }

## The right window, in the cabin's space: the left one mirrors it.
const OPENING := Vector3(1.225, 1.15, 0.175)
const OPENING_HALF := Vector2(0.29, 0.28)
## The outer side of the wall, and where their eyes are from there (across, up, out),
## then where they are pulled away to.
const PANE := 1.27
const EYES := Vector3(0.03, 0.09, 0.11)
const GONE_EYES := Vector3(0.75, -0.35, 0.5)
## Larger than anyone is.
const SIZE := 1.6
## The night behind them, in metres from the wall: against the lit Feira they were
## one more brown thing. Not all black: a black hole made them a paper figure.
const NIGHT_BEHIND := 1.1
const NIGHT := Color(0.006, 0.006, 0.007, 0.82)
## How far from the middle of the sight they count as seen, and for how long: a
## glimpse in passing is not a look.
const SEEN_WITHIN := deg_to_rad(32.0)
const SEEN_AFTER := 0.12
## They come only while the window is at least this far from the sight, and no corner of
## it on screen: from near, an edge of it may be.
const UNSEEN_BEYOND := deg_to_rad(65.0)
const TAPS_AFTER := 5.0
const TAPS_EVERY := 3.5
## Ignored this long, a hand comes in, so fast, in metres a second; it has the lantern from
## this near; and pulled away, it is out in so long.
const REACHES_AFTER := 13.0
const REACH_SPEED := 0.34
const HAS_IT := 0.16
const PULLED_IN := 0.22
## Where it comes in, from the middle of the opening.
const REACHES_FROM := Vector3(-0.1, -0.15, 0.0)
## Once seen: stock still for a moment, then thrashing until so many seconds, and how
## long they take to be gone.
const FROZEN := 0.12
const STAYS := 0.65
const SLIPS_IN := 0.13
const RESTLESS := 0.12
## The light on them, from below and from one side, so the face has depth.
const GLOW := 2.2
const GLOW_AT := Vector3(-0.02, -0.24, -0.22)

var doing := Doing.NOTHING

var _walker: CabinWalker
var _lantern: Node3D
var _who := &""
var _left := false
var _time := 0.0
var _seen := 0.0
var _until_tap := 0.0
# How long they have been ignored by the light of the lantern; where the hand is, in the cabin's space, or
# Vector3.INF; and from where it is pulled out.
var _there := 0.0
var _hand := Vector3.INF
var _hand_from := Vector3.INF
var _body: SpyFigure
var _pane := Node3D.new()
var _glow := glow()
var _night := MeshInstance3D.new()


func _init(walker: CabinWalker, lantern: Node3D) -> void:
	_walker = walker
	_lantern = lantern


func _ready() -> void:
	_glow.visible = false
	add_child(_glow)
	add_child(_pane)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	black.albedo_color = NIGHT
	var sheet := QuadMesh.new()
	sheet.size = Vector2(6.0, 4.0)
	_night.mesh = sheet
	_night.material_override = black
	_night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_night.position.z = NIGHT_BEHIND
	_night.visible = false
	_pane.add_child(_night)
	WorldView.cover_accent(_night)


## The light a face is seen by, which falls on nobody else.
static func glow() -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.6)
	light.omni_range = 1.4
	light.shadow_enabled = true
	light.light_cull_mask = SpyFigure.LIT_BY
	return light


## This one will be at a window as soon as the player looks away from one.
func send(visitor_id: StringName) -> void:
	if doing != Doing.NOTHING or BenchRiders.body_of(visitor_id) == null:
		return
	_who = visitor_id
	doing = Doing.WAITING


## Moves them on. While the moment does not allow them, whoever nobody saw is gone at
## once, to come back later; one already seen goes as they were going.
func advance(delta: float, allowed: bool) -> void:
	_time += delta
	if not allowed and doing == Doing.SPYING:
		_step_back()
	match doing:
		Doing.WAITING:
			if allowed and _walker.eyes.current:
				for left: bool in [true, false]:
					if not _covered(left) and _out_of_sight(left):
						_come(left)
						break
		Doing.SPYING:
			_spy(delta)
		Doing.LEAVING:
			_seen += delta
			var away := clampf((_seen - STAYS) / SLIPS_IN, 0.0, 1.0)
			_body.eyes = EYES.lerp(GONE_EYES, away * away)
			if _hand_from.is_finite():
				var out := clampf(_seen / PULLED_IN, 0.0, 1.0)
				_body.gropes = Vector3.INF if out >= 1.0 else to_global(_hand_from.lerp(_way_in(), out))
			_move(delta, 0.0 if _seen < FROZEN else 1.0)
			if away >= 1.0:
				quiet()


## The road is over: whoever has an arm in pulls it out first, for it may be in sight.
func send_off() -> void:
	if _hand.is_finite():
		_go()
	elif doing != Doing.LEAVING:
		quiet()


## Nobody at the windows, nor on the way.
func quiet() -> void:
	_take_away()
	doing = Doing.NOTHING


## Where the face of whoever spies is, in the cabin's space.
func face_at() -> Vector3:
	return _pane.transform * _body.eyes


## Whether these eyes see this spot through the opening of the window.
static func through_the_opening(from: Vector3, to: Vector3, left: bool) -> bool:
	var side := -1.0 if left else 1.0
	var plane := OPENING.x * side
	if from.x * side >= OPENING.x or to.x * side <= OPENING.x:
		return false
	var at := from.lerp(to, (plane - from.x) / (to.x - from.x))
	return absf(at.z - OPENING.z) <= OPENING_HALF.x and absf(at.y - OPENING.y) <= OPENING_HALF.y


func _spy(delta: float) -> void:
	if _covered(_left):
		_step_back()
		return
	_grope(delta)
	if doing != Doing.SPYING:
		return
	_body.eyes = EYES + Vector3(0.015 * sin(_time * 0.9), 0.01 * sin(_time * 1.7), 0.0)
	_move(delta, RESTLESS)
	var face := face_at()
	var here := to_local(_walker.eyes.global_position)
	var at_face := _angle_to(face) < SEEN_WITHIN and through_the_opening(here, face, _left)
	var at_hand := _hand.is_finite() and _angle_to(_hand) < SEEN_WITHIN
	var looks := _walker.eyes.current and (at_face or at_hand)
	_seen = _seen + delta if looks else 0.0
	if _seen >= SEEN_AFTER:
		_go()
		seen.emit()
		return
	_until_tap -= delta
	if _until_tap <= 0.0 and not _hand.is_finite() and _walker.eyes.current:
		_until_tap = TAPS_EVERY
		_body.slap()
		tapped.emit(_left, _mirrored(OPENING, _left))


func _come(left: bool) -> void:
	_left = left
	_pane.position = _mirrored(Vector3(PANE, OPENING.y, OPENING.z), left)
	_pane.rotation.y = -PI * 0.5 if left else PI * 0.5
	_body = SpyFigure.at(_pane, BenchRiders.body_of(_who), SIZE, self)
	_body.framed = true
	_body.eyes = EYES
	_move(1.0, RESTLESS)
	doing = Doing.SPYING
	_seen = 0.0
	_until_tap = TAPS_AFTER
	_there = 0.0
	_hand = Vector3.INF
	_hand_from = Vector3.INF
	_glow.position = _pane.transform * GLOW_AT
	_glow.light_energy = GLOW
	_glow.visible = true
	_night.visible = true
	came.emit()


## Whether whoever comes in may put the light out: not the last drop of the oil, which
## would never be lit again.
static func light_to_take() -> bool:
	return Game.rules.lantern_burns() and not Game.rules.state.last_drop


# After the lantern, wherever it is carried. Out, there is nothing to find.
func _grope(delta: float) -> void:
	if not light_to_take():
		# Lit again, it does not bring the hand in at once.
		_there = 0.0
		if _hand.is_finite():
			_go()
		return
	_there += delta
	if _there < REACHES_AFTER:
		return
	if not _hand.is_finite():
		_hand = _way_in()
		reached_in.emit(_left, _hand)
	var to := to_local(_lantern.global_position)
	# In starts and stops, as who feels their way.
	_hand = _hand.move_toward(to, REACH_SPEED * delta * (0.35 + 1.3 * absf(sin(_there * 2.3))))
	_body.gropes = to_global(_hand)
	if _hand.distance_to(to) <= HAS_IT:
		_go()
		found_the_light.emit()


# Seen, covered or with what they came for: they go, and the arm before them.
func _go() -> void:
	doing = Doing.LEAVING
	_seen = 0.0
	_hand_from = _hand
	_hand = Vector3.INF


func _way_in() -> Vector3:
	return _mirrored(OPENING + REACHES_FROM, _left)


# Whoever has an arm in does not vanish with it: it is pulled out, and they are gone.
func _step_back() -> void:
	if _hand.is_finite():
		_go()
		return
	_take_away()
	doing = Doing.WAITING


func _take_away() -> void:
	_hand = Vector3.INF
	_hand_from = Vector3.INF
	_glow.visible = false
	_night.visible = false
	if _body != null:
		_body.queue_free()
		_body = null


func _move(delta: float, agitation: float) -> void:
	_body.watched = _walker.eyes.global_position
	_body.agitation = agitation
	_body.advance(delta)


func _out_of_sight(left: bool) -> bool:
	if _angle_to(_mirrored(OPENING, left)) <= UNSEEN_BEYOND:
		return false
	for up: float in [-OPENING_HALF.y, OPENING_HALF.y]:
		for along: float in [-OPENING_HALF.x, OPENING_HALF.x]:
			if _walker.eyes.is_position_in_frustum(to_global(_mirrored(OPENING + Vector3(0.0, up, along), left))):
				return false
	return true


func _angle_to(spot: Vector3) -> float:
	var eyes := _walker.eyes
	return (-eyes.global_basis.z).angle_to(to_global(spot) - eyes.global_position)


static func _covered(left: bool) -> bool:
	return Game.rules.left_window_covered() if left else Game.rules.window_covered()


static func _mirrored(spot: Vector3, left: bool) -> Vector3:
	return Vector3(-spot.x, spot.y, spot.z) if left else spot
