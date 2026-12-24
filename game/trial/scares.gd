# Who spies on the player in the trial stretch (card #199, Matheus's idea from The
# Mortuary Assistant), to feel in the hand whether it frightens. Throwaway, as the
# whole of game/trial.
# At the window: someone stands at the edge of the glass, put there only while the
# player does not look. Unnoticed, they tap on it. Seen, there is the sound, and they
# slip away behind the frame. No leap at the player: Matheus had it out (24/12), what
# frightens there is having been watched.
# At the periscope, once: a face comes up before the lens, and goes.
# The sound comes at the very frame of the sight, never before: it answers the
# player's own look (Matheus, 24/12), and a sound that warned would spend it.
# It is never the Apresentador: a look holds him, and drives this one away. It says
# nothing of who is an impostor, and nothing of it is in the core.
#   F5 brings the next one at the window now; -- --sem-sustos plays without any.
# Left out on purpose: anything that harms the player, and sanity (card #25).
class_name Scares
extends Node3D

signal noted(what: String)

enum AtWindow { NOBODY, WAITING, SPYING, LEAVING }
enum Lens { UNUSED, CLEAR, FACE, SPENT }

const SCREAM := preload("res://assets/audio/trial/scare_scream.wav")
const PIANO := preload("res://assets/audio/trial/scare_piano.wav")
const VIOLIN := preload("res://assets/audio/trial/scare_violin.wav")
## In decibels. Together they stay under 0 dBFS (tests/game/test_scares.gd), some 15
## over his claps: the rest is hushed meanwhile (HUSH), so nothing adds to them.
const SCREAM_DB := 4.0
const PIANO_DB := -3.0
const VIOLIN_DB := 2.0
const PIANO_UNDER_VIOLIN_DB := -6.0
const HUSH := 2.6
## The right window, in the cabin's space: the left one mirrors it.
const GLASS := Vector3(1.225, 1.15, 0.175)
const GLASS_HALF := Vector2(0.29, 0.28)
## Where the eyes of whoever spies are: at the edge, half behind the frame, and where
## they slip away to, behind the wall.
const SPY_EYES := Vector3(1.42, 1.17, -0.02)
const GONE_EYES := Vector3(1.6, 1.1, -0.75)
## How far from the middle of the sight they count as seen, and for how long: a
## glimpse in passing is not a look.
const SEEN_WITHIN := deg_to_rad(24.0)
const SEEN_AFTER := 0.12
## They come only while the window is at least this far from the sight.
const UNSEEN_BEYOND := deg_to_rad(65.0)
const TAPS_AFTER := 5.0
const TAPS_EVERY := 3.5
const TAPS_DB := 2.0
## Once seen: how long they stay, and how long they take to slip away.
const STAYS := 0.35
const SLIPS_IN := 0.22
## How much light their face has, so it is a face and not a stain.
const SPY_GLOW := 0.3
## At the lens: the stop as it always is, then the face, up from below and away.
const LENS_CLEAR := 0.9
const LENS_UP_IN := 0.07
const LENS_FACE := 0.5
const LENS_DOWN_IN := 0.12
const LENS_AT := 0.5
const LENS_BELOW := 0.45
const TALL_TO_EYES := 0.92

## Off: nobody comes.
var on := not "--sem-sustos" in OS.get_cmdline_user_args()
## Whether the moment allows one: nobody at the door, no scene, no map.
var allowed := false
var window := AtWindow.NOBODY
var lens := Lens.UNUSED
## Seconds left in which the other sounds are silent.
var hush := 0.0

var _who := &""
var _left := false
var _time := 0.0
var _seen := 0.0
var _until_tap := 0.0
var _body: Node3D
var _tall := 0.0
var _glow := OmniLight3D.new()
var _lens_body: Node3D
var _lens_time := 0.0
var _players: Array[AudioStreamPlayer] = []
var _walker: CabinWalker
var _view: StopView
var _sounds: GameSounds


func _init(walker: CabinWalker, view: StopView, sounds: GameSounds) -> void:
	_walker = walker
	_view = view
	_sounds = sounds


func _ready() -> void:
	for index: int in 3:
		var player := AudioStreamPlayer.new()
		player.bus = &"Interior"
		add_child(player)
		_players.append(player)
	_glow.light_color = Color(1.0, 0.82, 0.6)
	_glow.omni_range = 1.4
	_glow.shadow_enabled = false
	_glow.visible = false
	add_child(_glow)


## This one will spy by a window as soon as the player looks away from one.
func send(visitor_id: StringName) -> void:
	if not on or window != AtWindow.NOBODY:
		return
	_who = visitor_id
	window = AtWindow.WAITING


func advance(delta: float) -> void:
	hush = maxf(hush - delta, 0.0)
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
	for player: AudioStreamPlayer in _players:
		player.stop()


## Whether a face has the lens: no words over it.
func has_the_screen() -> bool:
	return lens == Lens.FACE


## Whether these eyes see this spot through the opening of the window.
static func through_the_glass(from: Vector3, to: Vector3, left: bool) -> bool:
	var side := -1.0 if left else 1.0
	var glass := GLASS.x * side
	if from.x * side >= GLASS.x or to.x * side <= GLASS.x:
		return false
	var at := from.lerp(to, (glass - from.x) / (to.x - from.x))
	return absf(at.z - GLASS.z) <= GLASS_HALF.x and absf(at.y - GLASS.y) <= GLASS_HALF.y


static func _mirrored(spot: Vector3, left: bool) -> Vector3:
	return Vector3(-spot.x, spot.y, spot.z) if left else spot


func _at_the_window(delta: float) -> void:
	match window:
		AtWindow.WAITING:
			if allowed and _walker.eyes.current:
				for left: bool in [true, false]:
					if not _covered(left) and _angle_to(_mirrored(GLASS, left)) > UNSEEN_BEYOND:
						_come(left)
						break
		AtWindow.SPYING:
			if not allowed or _covered(_left):
				call_off()
				return
			var eyes := _mirrored(SPY_EYES, _left)
			# A slow lean, so what the corner of the eye has is alive.
			_stand(_body, eyes + Vector3(0.0, 0.012 * sin(_time * 1.7), 0.02 * sin(_time * 0.9)), _eyes_here())
			var looks := _walker.eyes.current and _angle_to(eyes) < SEEN_WITHIN and through_the_glass(_eyes_here(), eyes, _left)
			_seen = _seen + delta if looks else 0.0
			if _seen >= SEEN_AFTER:
				window = AtWindow.LEAVING
				_seen = 0.0
				_shout(VIOLIN, VIOLIN_DB, PIANO_UNDER_VIOLIN_DB)
				noted.emit("o jogador viu quem espiava")
				return
			_until_tap -= delta
			if _until_tap <= 0.0 and _walker.eyes.current:
				_until_tap = TAPS_EVERY
				_sounds.play(GameSounds.SIEGE_HAND, _mirrored(GLASS, _left), TAPS_DB)
		AtWindow.LEAVING:
			_seen += delta
			var away := clampf((_seen - STAYS) / SLIPS_IN, 0.0, 1.0)
			_stand(_body, _mirrored(SPY_EYES.lerp(GONE_EYES, away * away), _left), _eyes_here())
			if away >= 1.0:
				_end_the_window()


func _come(left: bool) -> void:
	_left = left
	_body = _make_body(self)
	if _body == null:
		window = AtWindow.NOBODY
		return
	window = AtWindow.SPYING
	_seen = 0.0
	_until_tap = TAPS_AFTER
	_stand(_body, _mirrored(SPY_EYES, left), _eyes_here())
	_glow.position = _mirrored(SPY_EYES + Vector3(-0.12, -0.12, 0.3), left)
	_glow.light_energy = SPY_GLOW
	_glow.visible = true
	noted.emit("alguém espia pela janela %s: %s" % ["esquerda" if left else "direita", _who])


func _end_the_window() -> void:
	_take_away()
	window = AtWindow.NOBODY


func _take_away() -> void:
	_glow.visible = false
	if _body != null:
		_body.queue_free()
		_body = null


## A face will come up before the lens the player has just raised.
func meet_at_the_lens(visitor_id: StringName) -> void:
	if not on or not allowed or lens != Lens.UNUSED or not _view.periscope_up:
		return
	var camera := _view.get_viewport().get_camera_3d()
	_who = visitor_id if window == AtWindow.NOBODY else _who
	_lens_body = _make_body(camera)
	if _lens_body == null:
		return
	lens = Lens.CLEAR
	_lens_time = 0.0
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
		_shout(SCREAM, SCREAM_DB, PIANO_DB)
		_glow.reparent(_lens_body.get_parent(), false)
		_glow.position = Vector3(0.05, -0.12, 0.18 - LENS_AT)
		_glow.light_energy = 1.0
		_glow.visible = true
		noted.emit("um rosto apareceu no periscópio")
	if lens == Lens.FACE:
		var up := minf(_lens_time / LENS_UP_IN, 1.0) - clampf((_lens_time - LENS_UP_IN - LENS_FACE) / LENS_DOWN_IN, 0.0, 1.0)
		_stand(_lens_body, Vector3(0.0, -LENS_BELOW * (1.0 - up), -LENS_AT), Vector3(0.0, -LENS_BELOW * (1.0 - up), 0.0))
		if _lens_time >= LENS_UP_IN + LENS_FACE + LENS_DOWN_IN:
			_end_the_lens()


func _end_the_lens() -> void:
	lens = Lens.SPENT
	_glow.visible = false
	if _glow.get_parent() != self:
		_glow.reparent(self, false)
	if _lens_body != null:
		_lens_body.queue_free()
		_lens_body = null


func _shout(loud: AudioStream, loud_db: float, under_db: float) -> void:
	hush = HUSH
	for entry: Array in [[_players[0], loud, loud_db], [_players[1], PIANO, under_db]]:
		var player: AudioStreamPlayer = entry[0]
		player.stream = entry[1]
		player.volume_db = entry[2]
		player.play()


func _covered(left: bool) -> bool:
	return Game.rules.left_window_covered() if left else Game.rules.window_covered()


func _eyes_here() -> Vector3:
	return to_local(_walker.eyes.global_position)


func _angle_to(spot: Vector3) -> float:
	var eyes := _walker.eyes
	return (-eyes.global_basis.z).angle_to(to_global(spot) - eyes.global_position)


func _make_body(under: Node) -> Node3D:
	var def := BenchRiders.body_of(_who)
	if def == null:
		return null
	var body := Crowd.body_in(def, StandardMaterial3D.new(), Color(0.62, 0.6, 0.6))
	_tall = 0.0
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		# Only the cabin's own light, as the siege's faces at the window.
		mesh.layers = 1
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tall = maxf(_tall, mesh.get_aabb().end.y)
	under.add_child(body)
	# Only in the tree: put off, it would come after a body already sent away.
	Crowd.pose_arms(body, 1)
	return body


# With its eyes at this spot, its face to that one. The models face -Z.
func _stand(body: Node3D, eyes: Vector3, toward: Vector3) -> void:
	var way := toward - eyes
	body.rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)
	body.position = eyes - Vector3(0.0, _tall * TALL_TO_EYES, 0.0)
