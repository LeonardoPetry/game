# Who spies on the player in the trial stretch (card #199, Matheus's idea from The
# Mortuary Assistant), to feel in the hand whether it frightens. Throwaway, as the
# whole of game/trial.
# At the window: someone stands at the edge of the glass, put there only while the
# player does not look. Unnoticed, they tap on it. Seen, they
# slip away behind the frame. No leap at the player: Matheus had it out (24/12), what
# frightens there is having been watched.
# At the periscope, once: the lens goes up on a face, which goes.
# In both the face is large, lit and still: small and quick it was only a stain
# (Matheus, 24/12). It leaves the player's heart racing for some seconds (startled).
# The only sound is the player's own: a breath caught at the sight. A scream and strings
# were tried first, and frightened, but were not of this game (Matheus, 24/12).
# It is never the Apresentador: a look holds him, and drives this one away. It says
# nothing of who is an impostor, and nothing of it is in the core.
#   F5 brings the next one at the window now; -- --sem-sustos plays without any.
# Left out on purpose: anything that harms the player, and sanity (card #25).
class_name Scares
extends Node3D

signal noted(what: String)

enum AtWindow { NOBODY, WAITING, SPYING, LEAVING }
enum Lens { UNUSED, CLEAR, FACE, SPENT }

const GASP := preload("res://assets/audio/trial/gasp.wav")
const GASP_DB := 0.0
## How long his claps and the music leave the gasp alone.
const HUSH := 0.8
## How long the fright stays in the player's body, before it begins to pass.
const STARTLED_FOR := 6.0
## The right window, in the cabin's space: the left one mirrors it.
const GLASS := Vector3(1.225, 1.15, 0.175)
const GLASS_HALF := Vector2(0.29, 0.28)
## Where the eyes of whoever spies are: at the glass, by its edge, and where
## they slip away to, behind the wall.
const SPY_EYES := Vector3(1.4, 1.2, 0.12)
const GONE_EYES := Vector3(1.5, 1.05, -0.8)
## Larger than anyone is.
const SPY_SIZE := 1.5
## Seen, the head goes slowly over to one side: from, to, and in how long.
const SPY_TILT := deg_to_rad(4.0)
const SEEN_TILT := deg_to_rad(30.0)
const TILTS_IN := 0.7
## The night behind them, in metres from their eyes: against the lit Feira they were
## one more brown thing.
const NIGHT_BEHIND := 0.55
## How much their paint shows by itself, without the lantern.
const PALE := 0.95
const PALE_AT_LENS := 0.5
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
const STAYS := 0.75
const SLIPS_IN := 0.18
## How much light their face has, so it is a face and not a stain.
const SPY_GLOW := 0.9
## At the lens: how soon the face is there, how long it stays, and how it goes.
const LENS_CLEAR := 0.12
const LENS_FACE := 0.85
const LENS_DOWN_IN := 0.14
const LENS_AT := 0.56
const LENS_BELOW := 0.45
const LENS_TILT := deg_to_rad(12.0)
const TALL_TO_EYES := 0.92

## Off: nobody comes.
var on := not "--sem-sustos" in OS.get_cmdline_user_args()
## Whether the moment allows one: nobody at the door, no scene, no map.
var allowed := false
var window := AtWindow.NOBODY
var lens := Lens.UNUSED
## Seconds left of the fright at its worst.
var startled := 0.0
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
var _night := MeshInstance3D.new()
var _lens_body: Node3D
var _lens_time := 0.0
var _breath := AudioStreamPlayer.new()
var _walker: CabinWalker
var _view: StopView
var _sounds: GameSounds


func _init(walker: CabinWalker, view: StopView, sounds: GameSounds) -> void:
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
	_glow.shadow_enabled = false
	_glow.visible = false
	add_child(_glow)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.albedo_color = Color(0.006, 0.006, 0.007)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(6.0, 4.0)
	_night.mesh = sheet
	_night.material_override = black
	_night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_night.rotation.y = PI * 0.5
	_night.visible = false
	add_child(_night)


## This one will spy by a window as soon as the player looks away from one.
func send(visitor_id: StringName) -> void:
	if not on or window != AtWindow.NOBODY:
		return
	_who = visitor_id
	window = AtWindow.WAITING


func advance(delta: float) -> void:
	hush = maxf(hush - delta, 0.0)
	startled = maxf(startled - delta, 0.0)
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
			_stand(_body, eyes + Vector3(0.0, 0.012 * sin(_time * 1.7), 0.02 * sin(_time * 0.9)), _eyes_here(), SPY_TILT * (-1.0 if _left else 1.0), SPY_SIZE)
			var looks := _walker.eyes.current and _angle_to(eyes) < SEEN_WITHIN and through_the_glass(_eyes_here(), eyes, _left)
			_seen = _seen + delta if looks else 0.0
			if _seen >= SEEN_AFTER:
				window = AtWindow.LEAVING
				_seen = 0.0
				_gasp()
				noted.emit("o jogador viu quem espiava")
				return
			_until_tap -= delta
			if _until_tap <= 0.0 and _walker.eyes.current:
				_until_tap = TAPS_EVERY
				_sounds.play(GameSounds.SIEGE_HAND, _mirrored(GLASS, _left), TAPS_DB)
		AtWindow.LEAVING:
			_seen += delta
			var away := clampf((_seen - STAYS) / SLIPS_IN, 0.0, 1.0)
			_stand(_body, _mirrored(SPY_EYES.lerp(GONE_EYES, away * away), _left), _eyes_here(), lerpf(SPY_TILT, SEEN_TILT, smoothstep(0.0, TILTS_IN, _seen)) * (-1.0 if _left else 1.0), SPY_SIZE)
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
	_stand(_body, _mirrored(SPY_EYES, left), _eyes_here(), SPY_TILT * (-1.0 if _left else 1.0), SPY_SIZE)
	_glow.position = _mirrored(SPY_EYES + Vector3(-0.12, -0.12, 0.3), left)
	_glow.light_energy = SPY_GLOW
	_glow.visible = true
	_night.position = _mirrored(SPY_EYES + Vector3(NIGHT_BEHIND, 0.0, 0.0), left)
	_night.visible = true
	noted.emit("alguém espia pela janela %s: %s" % ["esquerda" if left else "direita", _who])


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
		_gasp()
		_glow.reparent(_lens_body.get_parent(), false)
		_glow.position = Vector3(0.03, -0.2, 0.3 - LENS_AT)
		_glow.light_energy = 1.0
		_glow.visible = true
		noted.emit("um rosto apareceu no periscópio")
	if lens == Lens.FACE:
		var up := 1.0 - clampf((_lens_time - LENS_FACE) / LENS_DOWN_IN, 0.0, 1.0)
		_stand(_lens_body, Vector3(0.0, -LENS_BELOW * (1.0 - up), -LENS_AT), Vector3(0.0, -LENS_BELOW * (1.0 - up), 0.0), LENS_TILT)
		if _lens_time >= LENS_FACE + LENS_DOWN_IN:
			_end_the_lens()


func _end_the_lens() -> void:
	lens = Lens.SPENT
	_glow.visible = false
	if _glow.get_parent() != self:
		_glow.reparent(self, false)
	if _lens_body != null:
		_lens_body.queue_free()
		_lens_body = null


func _gasp() -> void:
	hush = HUSH
	startled = STARTLED_FOR
	_breath.play()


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
	var paint := StandardMaterial3D.new()
	paint.emission_enabled = true
	paint.emission_texture = def.albedo
	paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	paint.emission = Color.WHITE
	paint.emission_energy_multiplier = PALE if under == self else PALE_AT_LENS
	var body := Crowd.body_in(def, paint, Color(0.62, 0.6, 0.6))
	_tall = 0.0
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		# Only the cabin's own light, as the siege's faces at the window.
		mesh.layers = 1
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tall = maxf(_tall, mesh.get_aabb().end.y)
	under.add_child(body)
	# Only in the tree: put off, it would come after a body already sent away.
	Crowd.pose_arms(body, 1)
	# Hands behind: hanging, the bride's flowers came in through the wall.
	for bones: Skeleton3D in body.find_children("*", "Skeleton3D", true, false):
		for side: String in ["L", "R"]:
			Crowd._aim_bone(bones, "upperarm." + side, "forearm." + side, Vector3(0.0, -1.0, 0.6))
			Crowd._aim_bone(bones, "forearm." + side, "hand." + side, Vector3(0.0, -1.0, 0.8))
	return body


# With its eyes at this spot, its face to that one. The models face -Z.
func _stand(body: Node3D, eyes: Vector3, toward: Vector3, tilt := 0.0, large := 1.0) -> void:
	var way := toward - eyes
	body.basis = Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.BACK, tilt).scaled(Vector3.ONE * large)
	body.position = eyes - body.basis * Vector3(0.0, _tall * TALL_TO_EYES, 0.0)
