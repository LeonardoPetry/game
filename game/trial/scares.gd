# Who spies on the player in the trial stretch (card #199, Matheus's idea from The
# Mortuary Assistant), to feel in the hand whether it frightens. Throwaway, as the
# whole of game/trial.
# At the window (an opening, with a cloth and no glass): someone stands at its edge, put there only while the
# player does not look. Unnoticed, they tap on it. Seen, they
# freeze, thrash, and are pulled away behind the frame (game/trial/spy_figure.gd). No leap at the player: Matheus had it out (24/12), what
# frightens there is having been watched.
# At the periscope, once: the lens goes up on a face, which goes.
# In both the face is large, lit and still: small and quick it was only a stain
# (Matheus, 24/12). It leaves the player's heart racing for some seconds (startled).
# The only sound is the player's own: a breath caught at the sight. A scream and strings
# were tried first, and frightened, but were not of this game (Matheus, 24/12).
# It is never the Apresentador: a look holds him, and drives this one away. It says
# nothing of who is an impostor, and nothing of it is in the core.
#   F5 brings the next one at the window now; nobody spies without -- --com-sustos.
# Left out on purpose: anything that harms the player, and sanity (card #25).
class_name Scares
extends Node3D

signal noted(what: String)
## The hand that came in by the window has found the lantern (card #201).
signal found_the_light

enum AtWindow { NOBODY, WAITING, SPYING, LEAVING }
enum Lens { UNUSED, CLEAR, FACE, SPENT }

const GASP := preload("res://assets/audio/trial/gasp.wav")
const GASP_DB := 0.0
## How long his claps and the music leave the gasp alone.
const HUSH := 0.8
## How long the fright stays in the player's body, before it begins to pass.
const STARTLED_FOR := 6.0
## After a fright, so long without another: two in a row spend each other.
const REST := 20.0
## The right window, in the cabin's space: the left one mirrors it.
const OPENING := Vector3(1.225, 1.15, 0.175)
const OPENING_HALF := Vector2(0.29, 0.28)
## The outer side of the wall, and where their eyes are from there (across, up, out), then
## where they are pulled away to.
const PANE := 1.27
const SPY_EYES := Vector3(0.03, 0.09, 0.11)
const GONE_EYES := Vector3(0.75, -0.35, 0.5)
## Larger than anyone is.
const SPY_SIZE := 1.6
## The night behind them, in metres from the wall: against the lit Feira they were
## one more brown thing. Not all black: a black hole made them a paper figure.
const NIGHT_BEHIND := 1.1
const NIGHT := Color(0.006, 0.006, 0.007, 0.82)
## How far from the middle of the sight they count as seen, and for how long: a
## glimpse in passing is not a look.
const SEEN_WITHIN := deg_to_rad(32.0)
const SEEN_AFTER := 0.12
## They come only while the window is at least this far from the sight.
const UNSEEN_BEYOND := deg_to_rad(65.0)
const TAPS_AFTER := 5.0
const TAPS_EVERY := 3.5
const TAPS_DB := 2.0
## Ignored this long, a hand comes in after the lantern (card #201), so fast, in metres a
## second; it has it from this near; and pulled away, it is out in so long.
const REACHES_AFTER := 13.0
const REACH_SPEED := 0.34
const HAS_IT := 0.16
const PULLED_IN := 0.22
## Once seen: stock still for a moment, then thrashing until so many seconds, and how
## long they take to be gone.
const FROZEN := 0.12
const STAYS := 0.65
const SLIPS_IN := 0.13
const RESTLESS := 0.12
## The light on them, from below and from one side, so the face has depth.
const SPY_GLOW := 2.2
const GLOW_AT := Vector3(-0.02, -0.24, -0.22)
## At the lens, in the same way: from the camera to where the hands lie, and from there
## to the eyes.
const LENS_CLEAR := 0.12
const LENS_FROZEN := 0.15
const LENS_FACE := 0.7
const LENS_DOWN_IN := 0.14
const LENS_PANE := 0.42
const LENS_EYES := Vector3(0.0, 0.0, 0.16)
const LENS_GONE := Vector3(0.1, -0.6, 0.3)
const LENS_HANDS: Array[Vector2] = [Vector2(-0.13, -0.1), Vector2(0.135, -0.13)]
const LENS_GLOW := 0.7
const LENS_GLOW_AT := Vector3(-0.05, 0.1, -0.2)

## Off: nobody comes. Asked for with `-- --com-sustos`: whether the stretch frightens by
## itself (card #155) is played without them first.
var on := "--com-sustos" in OS.get_cmdline_user_args()
## Whether the moment allows one: nobody at the door, no scene, no map.
var allowed := false
var window := AtWindow.NOBODY
var lens := Lens.UNUSED
## Seconds left of the fright at its worst.
var startled := 0.0
## Seconds left before another may come.
var rest := 0.0
## Seconds left in which the other sounds are silent.
var hush := 0.0

var _who := &""
var _left := false
var _time := 0.0
var _seen := 0.0
var _until_tap := 0.0
# How long they have been there, and where the hand is, in the cabin's space.
var _there := 0.0
var _hand := Vector3.INF
var _hand_from := Vector3.INF
var _body: SpyFigure
var _pane := Node3D.new()
var _glow := OmniLight3D.new()
var _night := MeshInstance3D.new()
var _lens_body: SpyFigure
var _lens_pane := Node3D.new()
var _lens_time := 0.0
var _breath := AudioStreamPlayer.new()
var _walker: CabinWalker
var _view: StopView
var _sounds: GameSounds
var _lantern: Node3D


func _init(walker: CabinWalker, view: StopView, sounds: GameSounds, lantern: Node3D) -> void:
	_lantern = lantern
	_walker = walker
	_view = view
	_sounds = sounds


func _ready() -> void:
	_breath.bus = &"Interior"
	_breath.volume_db = GASP_DB
	_breath.stream = GASP
	add_child(_breath)
	_glow.light_color = Color(1.0, 0.82, 0.6)
	_glow.omni_range = 1.4
	_glow.shadow_enabled = true
	_glow.light_cull_mask = SpyFigure.LIT_BY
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


## This one will spy by a window as soon as the player looks away from one.
func send(visitor_id: StringName) -> void:
	if not on or window != AtWindow.NOBODY:
		return
	_who = visitor_id
	window = AtWindow.WAITING


func advance(delta: float) -> void:
	hush = maxf(hush - delta, 0.0)
	startled = maxf(startled - delta, 0.0)
	rest = maxf(rest - delta, 0.0)
	_time += delta
	_at_the_window(delta)
	_at_the_lens(delta)


## Whoever spies goes at once and unseen, to come back later; what had begun is over.
func call_off() -> void:
	if window == AtWindow.WAITING or window == AtWindow.SPYING:
		_take_away()
		window = AtWindow.WAITING
	elif window != AtWindow.NOBODY:
		_end_the_window()
	if lens == Lens.CLEAR or lens == Lens.FACE:
		_end_the_lens()


func quiet() -> void:
	call_off()
	window = AtWindow.NOBODY
	_breath.stop()


## Whether a face has the lens: no words over it.
func has_the_screen() -> bool:
	return lens == Lens.FACE


## Whether these eyes see this spot through the opening of the window.
static func through_the_opening(from: Vector3, to: Vector3, left: bool) -> bool:
	var side := -1.0 if left else 1.0
	var plane := OPENING.x * side
	if from.x * side >= OPENING.x or to.x * side <= OPENING.x:
		return false
	var at := from.lerp(to, (plane - from.x) / (to.x - from.x))
	return absf(at.z - OPENING.z) <= OPENING_HALF.x and absf(at.y - OPENING.y) <= OPENING_HALF.y


static func _mirrored(spot: Vector3, left: bool) -> Vector3:
	return Vector3(-spot.x, spot.y, spot.z) if left else spot


func _at_the_window(delta: float) -> void:
	match window:
		AtWindow.WAITING:
			if allowed and rest <= 0.0 and _walker.eyes.current:
				for left: bool in [true, false]:
					if not _covered(left) and _angle_to(_mirrored(OPENING, left)) > UNSEEN_BEYOND:
						_come(left)
						break
		AtWindow.SPYING:
			if _covered(_left) and _hand.is_finite():
				# The cloth comes down on the arm, which is pulled out.
				_go()
				noted.emit("o pano baixou sobre o braço")
				return
			if not allowed or _covered(_left):
				call_off()
				return
			_there += delta
			_grope(delta)
			if window != AtWindow.SPYING:
				return
			_body.eyes = SPY_EYES + Vector3(0.015 * sin(_time * 0.9), 0.01 * sin(_time * 1.7), 0.0)
			_move(_body, delta, RESTLESS)
			var face := face_at()
			var looks := _walker.eyes.current and (_angle_to(face) < SEEN_WITHIN and through_the_opening(_eyes_here(), face, _left) or _hand.is_finite() and _angle_to(_hand) < SEEN_WITHIN)
			_seen = _seen + delta if looks else 0.0
			if _seen >= SEEN_AFTER:
				_go()
				frighten()
				noted.emit("o jogador viu quem espiava")
				return
			_until_tap -= delta
			if _until_tap <= 0.0 and not _hand.is_finite() and _walker.eyes.current:
				_until_tap = TAPS_EVERY
				_body.slap()
				_sounds.play(GameSounds.SIEGE_HAND, _mirrored(OPENING, _left), TAPS_DB)
		AtWindow.LEAVING:
			_seen += delta
			var away := clampf((_seen - STAYS) / SLIPS_IN, 0.0, 1.0)
			_body.eyes = SPY_EYES.lerp(GONE_EYES, away * away)
			if _hand_from.is_finite():
				var out := clampf(_seen / PULLED_IN, 0.0, 1.0)
				_body.gropes = Vector3.INF if out >= 1.0 else to_global(_hand_from.lerp(_opening(), out))
			_move(_body, delta, 0.0 if _seen < FROZEN else 1.0)
			if away >= 1.0:
				_end_the_window()


func _come(left: bool) -> void:
	_left = left
	var def := BenchRiders.body_of(_who)
	if def == null:
		window = AtWindow.NOBODY
		return
	_pane.position = _mirrored(Vector3(PANE, OPENING.y, OPENING.z), left)
	_pane.rotation.y = -PI * 0.5 if left else PI * 0.5
	_body = SpyFigure.at(_pane, def, SPY_SIZE, self)
	_body.framed = true
	_body.eyes = SPY_EYES
	_move(_body, 1.0, RESTLESS)
	window = AtWindow.SPYING
	_seen = 0.0
	_until_tap = TAPS_AFTER
	_there = 0.0
	_hand = Vector3.INF
	_hand_from = Vector3.INF
	_glow.position = _pane.transform * GLOW_AT
	_glow.light_energy = SPY_GLOW
	_glow.visible = true
	_night.visible = true
	noted.emit("alguém espia pela janela %s: %s" % ["esquerda" if left else "direita", _who])


# Seen, covered or with what they came for: they go, and the arm before them.
func _go() -> void:
	window = AtWindow.LEAVING
	_seen = 0.0
	_hand_from = _hand
	_hand = Vector3.INF


func _opening() -> Vector3:
	return _mirrored(OPENING + Vector3(-0.1, -0.15, 0.0), _left)


# After the lantern, wherever it is carried. Out, there is nothing to find.
func _grope(delta: float) -> void:
	if _there < REACHES_AFTER or not Game.rules.lantern_burns():
		if _hand.is_finite():
			_go()
		return
	if not _hand.is_finite():
		_hand = _opening()
		_sounds.play(GameSounds.ROOF_LEAN, _hand)
		noted.emit("um braço entrou pela janela")
	var to := to_local(_lantern.global_position)
	# In starts and stops, as who feels their way.
	_hand = _hand.move_toward(to, REACH_SPEED * delta * (0.35 + 1.3 * absf(sin(_there * 2.3))))
	_body.gropes = to_global(_hand)
	if _hand.distance_to(to) <= HAS_IT:
		_go()
		frighten()
		found_the_light.emit()
		noted.emit("a mão achou a lanterna")


func _end_the_window() -> void:
	_take_away()
	window = AtWindow.NOBODY


func _take_away() -> void:
	_glow.visible = false
	_night.visible = false
	if _body != null:
		_body.queue_free()
		_body = null


## A face will come up before the lens the player has just raised.
func meet_at_the_lens(visitor_id: StringName) -> void:
	if not on or not allowed or lens != Lens.UNUSED or not _view.periscope_up:
		return
	var camera := _view.get_viewport().get_camera_3d()
	_who = visitor_id if window == AtWindow.NOBODY else _who
	var def := BenchRiders.body_of(_who)
	if def == null:
		return
	camera.add_child(_lens_pane)
	_lens_pane.position = Vector3(0.0, 0.0, -LENS_PANE)
	_lens_pane.rotation.y = PI
	_lens_body = SpyFigure.at(_lens_pane, def, 1.0)
	_lens_body.eyes = LENS_EYES
	_lens_body.hands = LENS_HANDS.duplicate()
	_lens_body.bend = 0.2
	lens = Lens.CLEAR
	# After a fright the lens is only a lens for a while, and then has its face.
	_lens_time = -rest
	_lens_body.visible = false


func _at_the_lens(delta: float) -> void:
	if lens != Lens.CLEAR and lens != Lens.FACE:
		return
	if not _view.periscope_up:
		_end_the_lens()
		return
	_lens_time += delta
	if lens == Lens.CLEAR and _lens_time >= LENS_CLEAR:
		lens = Lens.FACE
		_lens_time = 0.0
		_lens_body.visible = true
		# Whoever is at a window unseen comes back later: one at a time.
		if window == AtWindow.SPYING:
			_take_away()
			window = AtWindow.WAITING
		frighten()
		_glow.reparent(_lens_pane, false)
		_glow.position = LENS_GLOW_AT
		_glow.light_energy = LENS_GLOW
		_glow.visible = true
		noted.emit("um rosto apareceu no periscópio")
	if lens == Lens.FACE:
		var away := clampf((_lens_time - LENS_FACE) / LENS_DOWN_IN, 0.0, 1.0)
		_lens_body.eyes = LENS_EYES.lerp(LENS_GONE, away * away)
		_lens_body.watched = _lens_pane.get_parent_node_3d().global_position
		_lens_body.agitation = 0.0 if _lens_time < LENS_FROZEN else 1.0
		_lens_body.advance(delta)
		if _lens_time >= LENS_FACE + LENS_DOWN_IN:
			_end_the_lens()


func _end_the_lens() -> void:
	lens = Lens.UNUSED if lens == Lens.CLEAR and _lens_time < 0.0 else Lens.SPENT
	_glow.visible = false
	if _glow.get_parent() != self:
		_glow.reparent(self, false)
	if _lens_body != null:
		_lens_body.queue_free()
		_lens_body = null
	if _lens_pane.get_parent() != null:
		_lens_pane.get_parent().remove_child(_lens_pane)


func _exit_tree() -> void:
	if _lens_pane.get_parent() == null:
		_lens_pane.free()


func frighten() -> void:
	hush = HUSH
	startled = STARTLED_FOR
	rest = REST
	_breath.play()


func _covered(left: bool) -> bool:
	return Game.rules.left_window_covered() if left else Game.rules.window_covered()


func _eyes_here() -> Vector3:
	return to_local(_walker.eyes.global_position)


func _angle_to(spot: Vector3) -> float:
	var eyes := _walker.eyes
	return (-eyes.global_basis.z).angle_to(to_global(spot) - eyes.global_position)


## Where the face of whoever spies is, in the cabin's space.
func face_at() -> Vector3:
	return _pane.transform * _body.eyes


func _move(body: SpyFigure, delta: float, agitation: float) -> void:
	body.watched = _walker.eyes.global_position
	body.agitation = agitation
	body.advance(delta)
