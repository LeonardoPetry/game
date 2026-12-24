# Who spies on the player in the trial stretch (card #199, Matheus's idea from The
# Mortuary Assistant), to feel in the hand whether it frightens. Throwaway, as the
# whole of game/trial.
# At the window: someone stands at the edge of the glass, put there only while the
# player does not look. Unnoticed, they tap on it. The moment they are seen they throw
# themselves in through it with a scream, the sight is wrenched to them, and the light
# goes: when it is back there is nobody.
# At the periscope, once: the lens goes up into black, and the black draws back. It was
# a face against the glass.
# The sound comes at the very frame of the sight, never before: it answers the
# player's own look (Matheus, 24/12), and a sound that warned would spend it.
# It is never the Apresentador: a look holds him, and drives this one away. It says
# nothing of who is an impostor, and nothing of it is in the core.
#   F5 brings the next one at the window now; -- --sem-sustos plays without any.
# Left out on purpose: anything that harms the player, and sanity (card #25).
class_name Scares
extends Node3D

signal noted(what: String)

enum AtWindow { NOBODY, WAITING, SPYING, LUNGE, DARK }
enum Lens { UNUSED, BLACK, FACE, SPENT }

const Carriage := preload("res://game/carriage/carriage.gd")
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
## Where the eyes of whoever spies are: at the edge, half behind the frame, and then
## in through the window: against the glass the face was small and far.
const SPY_EYES := Vector3(1.42, 1.17, -0.02)
const LUNGE_EYES := Vector3(0.98, 1.17, 0.175)
## How far from the middle of the sight they count as seen, and for how long: a
## glimpse in passing is not a look.
const SEEN_WITHIN := deg_to_rad(24.0)
const SEEN_AFTER := 0.12
## They come only while the window is at least this far from the sight.
const UNSEEN_BEYOND := deg_to_rad(65.0)
const TAPS_AFTER := 5.0
const TAPS_EVERY := 3.5
const TAPS_DB := 2.0
## Seconds of the throw at the glass, of the face there, of the black, of the low light.
const LUNGE_IN := 0.08
const LUNGE_SECONDS := 0.6
const BLACK := 0.3
const DIM := 1.6
## How narrow the sight gets on the face, in degrees, from however far away: the face
## is this many metres tall in it.
const PUNCH_TALL := 0.32
## At the lens: the black, then the face there. The distances are from the glass.
const LENS_BLACK := 1.5
const LENS_FACE := 0.75
const LENS_BACK_IN := 0.1
const LENS_NEAR := 0.3
const LENS_FAR := 0.62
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
var _lens_black := MeshInstance3D.new()
var _lens_time := 0.0
var _players: Array[AudioStreamPlayer] = []
var _carriage: Node3D
var _walker: CabinWalker
var _view: StopView
var _sounds: GameSounds


func _init(carriage: Node3D, walker: CabinWalker, view: StopView, sounds: GameSounds) -> void:
	_carriage = carriage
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
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.004, 0.004, 0.004)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.4
	_lens_black.mesh = sheet
	_lens_black.material_override = black
	_lens_black.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## This one will spy by a window as soon as the player looks away from one.
func send(visitor_id: StringName) -> void:
	if not on or window != AtWindow.NOBODY:
		return
	_who = visitor_id
	window = AtWindow.WAITING


## After the walker has placed the eyes this frame: the sight is wrenched over that.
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
	if lens == Lens.BLACK or lens == Lens.FACE:
		_end_the_lens()


func quiet() -> void:
	call_off()
	window = AtWindow.NOBODY
	for player: AudioStreamPlayer in _players:
		player.stop()


## Whether the face, or what comes just before and after it, has the screen: no words
## then.
func has_the_screen() -> bool:
	return window == AtWindow.LUNGE or window == AtWindow.DARK or lens == Lens.BLACK or lens == Lens.FACE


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
				_lunge()
				return
			_until_tap -= delta
			if _until_tap <= 0.0 and _walker.eyes.current:
				_until_tap = TAPS_EVERY
				_sounds.play(GameSounds.SIEGE_HAND, _mirrored(GLASS, _left), TAPS_DB)
		AtWindow.LUNGE:
			_time_in_lunge(delta)
		AtWindow.DARK:
			_seen += delta
			if _seen >= BLACK:
				_carriage.set(&"blackout", false)
			if _seen >= BLACK + DIM:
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
	noted.emit("alguém espia pela janela %s: %s" % ["esquerda" if left else "direita", _who])


func _lunge() -> void:
	window = AtWindow.LUNGE
	_seen = 0.0
	_shout(SCREAM, SCREAM_DB, PIANO_DB)
	_glow.visible = true
	noted.emit("o jogador viu quem espiava")


func _time_in_lunge(delta: float) -> void:
	_seen += delta
	var there := minf(_seen / LUNGE_IN, 1.0)
	var eyes := _mirrored(SPY_EYES.lerp(LUNGE_EYES, there), _left)
	var shiver := Vector3(0.0, sin(_seen * 95.0), sin(_seen * 71.0)) * 0.006
	_stand(_body, eyes + shiver, _eyes_here())
	_glow.position = eyes + (_eyes_here() - eyes).normalized() * 0.3 + Vector3(0.0, -0.14, 0.0)
	_glow.light_energy = 1.1 + 0.5 * sin(_seen * 60.0)
	if _walker.eyes.current:
		var way := to_global(eyes) - _walker.eyes.global_position
		if not _walker.seated:
			var share := 1.0 - exp(-22.0 * delta)
			_walker.angles = Vector2(
				lerpf(_walker.angles.x, atan2(way.y, Vector2(way.x, way.z).length()), share),
				lerp_angle(_walker.angles.y, atan2(-way.x, -way.z), share)
			)
		var close := rad_to_deg(2.0 * atan(PUNCH_TALL * 0.5 / maxf(way.length(), 0.1)))
		_walker.eyes.fov = lerpf(_walker.eyes.fov, minf(close, _walker.eyes.fov), there)
	if _seen >= LUNGE_SECONDS:
		_take_away()
		window = AtWindow.DARK
		_seen = 0.0
		_carriage.set(&"blackout", true)
		_carriage.set(&"dimmed", true)
		# The carriage has already drawn its light for this frame.
		_carriage.call(&"_process", 0.0)


func _end_the_window() -> void:
	_take_away()
	if window == AtWindow.DARK:
		_carriage.set(&"blackout", false)
		_carriage.set(&"dimmed", false)
	window = AtWindow.NOBODY


func _take_away() -> void:
	_glow.visible = false
	if _body != null:
		_body.queue_free()
		_body = null


## The next look through the lens at a stop finds a face against it.
func meet_at_the_lens(visitor_id: StringName) -> void:
	if not on or not allowed or lens != Lens.UNUSED or not _view.periscope_up:
		return
	var camera := _view.get_viewport().get_camera_3d()
	_who = visitor_id if window == AtWindow.NOBODY else _who
	_lens_body = _make_body(camera)
	if _lens_body == null:
		return
	lens = Lens.BLACK
	_lens_time = 0.0
	camera.add_child(_lens_black)
	_lens_black.position = Vector3(0.0, 0.0, -0.09)
	_lens_body.visible = false
	noted.emit("alguém está encostado no periscópio")


func _at_the_lens(delta: float) -> void:
	if lens != Lens.BLACK and lens != Lens.FACE:
		return
	if not _view.periscope_up:
		_end_the_lens()
		return
	_lens_time += delta
	if lens == Lens.BLACK and _lens_time >= LENS_BLACK:
		lens = Lens.FACE
		_lens_time = 0.0
		_lens_black.visible = false
		_lens_body.visible = true
		_shout(VIOLIN, VIOLIN_DB, PIANO_UNDER_VIOLIN_DB)
		_glow.reparent(_lens_body.get_parent(), false)
		_glow.visible = true
		noted.emit("o rosto se afastou da lente")
	if lens == Lens.FACE:
		var back := lerpf(LENS_NEAR, LENS_FAR, minf(_lens_time / LENS_BACK_IN, 1.0))
		_stand(_lens_body, Vector3(sin(_lens_time * 83.0) * 0.003, 0.0, -back), Vector3.ZERO)
		_glow.position = Vector3(0.05, -0.12, 0.18 - back)
		_glow.light_energy = 0.8 + 0.4 * sin(_lens_time * 60.0)
		if _lens_time >= LENS_FACE:
			_end_the_lens()


func _end_the_lens() -> void:
	lens = Lens.SPENT
	_glow.visible = false
	if _glow.get_parent() != self:
		_glow.reparent(self, false)
	if _lens_black.get_parent() != null:
		_lens_black.get_parent().remove_child(_lens_black)
	if _lens_body != null:
		_lens_body.queue_free()
		_lens_body = null


func _exit_tree() -> void:
	if not _lens_black.is_inside_tree():
		_lens_black.free()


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
