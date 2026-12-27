# Lowering the theater's curtain (card #179; docs/run.md, section 6): through the same
# hatch and with the same winch as the hook (hook_view.gd), the player winds the rope that
# was put on the stage, with their back to the door, while the applause comes nearer.
# Holding the button winds; let go, the ratchet keeps what was won, and leave_post gets the
# player up to go and look behind.
# The screen measures the winding and hands the core each tooth of it (LowerCurtain), which
# keeps how far down the curtain is: put away and taken up again, it goes on from there.
# The rope pulled back too hard gives some back (YankRope), as with the hook.
# When the last tooth is in, the run is over, and this stays open for the scene of the
# show's end (game/refuge/curtain_call.gd) to close.
# Left out on purpose: the curtain itself and who watches (show_stage.gd), and the sounds
# (game/sound/game_sounds.gd).
class_name CurtainView
extends Node3D

## It opened, closed or was pulled back.
signal changed
## A tooth of the ratchet went by, with the crank going this fast (0 to 1).
signal clicked(speed: float)
## The rope was pulled back.
signal yanked

## How far the lens looks around the stage, either way (pitch on x, yaw on y).
const LOOK := Vector2(0.09, 0.17)
## What the lens looks at to begin with, in the booth's space: the mouth and the row.
const LOOK_AT := Vector3(0.0, 2.02, 0.9)

## Under the map nothing moves and the player looks from the seat.
var covered := false:
	set(value):
		covered = value
		_look()

var _view: StopView
var _out := false
var _winch := Winch.new()
var _pulling := false
# A controller trigger reports itself pressed at every twitch.
var _let_up := true
var _loud := 0.0
var _clock := 0.0
var _rope := RopeLine.new()
var _model := HookModel.new()

@onready var _lens: SeatedCamera = $Lens


func _ready() -> void:
	_lens.turn_speed = StopView.PERISCOPE_TURN_SPEED
	add_child(_rope)
	_lens.add_child(_model)
	# After the lens turns, as the hook's.
	process_priority = 1
	_winch.yanked.connect(_on_yanked)
	Game.state_changed.connect(_refresh)


func serve(view: StopView) -> void:
	_view = view


func is_out() -> bool:
	return _out


## Whether the player looks through it now: under the map they do not, and once the curtain
## is down nothing takes them from it but its own scene.
func looked_through() -> bool:
	return _out and (not covered or (Game.rules != null and Game.rules.curtain_fell()))


## How fast the crank goes, from 0 to 1.
func speed() -> float:
	return _winch.speed if _out and not Game.rules.run_ended() else 0.0


func strain() -> float:
	return _winch.strain if _out else 0.0


func take_out() -> void:
	if _out or not _view.halted() or not Game.rules.can_lower_curtain():
		return
	_view.lower_periscope()
	_winch.length = _ropes()
	_winch.begin(Game.rules.curtain_share())
	_pulling = false
	_loud = 0.0
	var ahead := _view.angles_to_world(_view.show_stage().global_transform * LOOK_AT)
	_lens.angles = ahead
	_lens.limits = Rect2(ahead - LOOK, LOOK * 2.0)
	_out = true
	_look()
	_draw()
	changed.emit()


## Lets go of the winch: the ratchet keeps what is wound.
func stop() -> void:
	if not _out:
		return
	_out = false
	_winch.stop()
	_pulling = false
	_rope.clear()
	_model.hide()
	_look()
	changed.emit()


## The button went down: it winds while it is held.
func pull() -> void:
	if _out and not covered and _let_up:
		_let_up = false
		_pulling = true


func _process(delta: float) -> void:
	_let_up = _let_up or not Input.is_action_pressed(&"hook_pull")
	if not looked_through() or Game.rules == null or Game.rules.ringmaster_waits():
		return
	_clock += delta
	if not Game.rules.run_ended():
		_wind(delta)
	# The scene of the end goes on for seconds, with nobody at the crank any more.
	if Game.rules.run_ended():
		_winch.stop()
	if _out:
		_draw()


func _wind(delta: float) -> void:
	var numbers := Game.content.balance()
	_pulling = _pulling and Input.is_action_pressed(&"hook_pull")
	_winch.step(delta, _pulling, numbers)
	if not _out or Game.rules.run_ended():
		return
	_loud += _winch.noise(numbers) * minf(delta, Winch.LONGEST_STEP) * PassTime.STEPS_PER_SECOND
	if _loud >= Winch.PARCEL:
		_loud -= Winch.PARCEL
		Game.submit(RattleWinch.new(Winch.PARCEL))
	var teeth := Winch.teeth_in(_winch.progress, numbers.curtain_teeth) - Game.rules.state.curtain
	if teeth > 0:
		clicked.emit(_winch.speed)
		Game.submit(LowerCurtain.new(teeth))


# How long the rope is, in ropes of the hook.
func _ropes() -> float:
	return Game.content.balance().curtain_teeth / float(Winch.TEETH)


# The core says how much was lost.
func _on_yanked() -> void:
	_pulling = false
	Game.submit(YankRope.new())
	_winch.progress = Game.rules.curtain_share()
	yanked.emit()
	changed.emit()


# The run was swapped, or the pieces are not there any more. Ended by the curtain, it stays
# for the scene of the end, which the player no longer turns.
func _refresh() -> void:
	_lens.still = Game.rules != null and Game.rules.curtain_fell()
	if _out and (Game.rules == null or not (Game.rules.can_lower_curtain() or Game.rules.curtain_fell())):
		stop()


func _look() -> void:
	if _view == null:
		return
	if looked_through():
		_lens.make_current()
	elif _lens.current:
		_view.look_from_seat(_lens)


func _draw() -> void:
	_rope.clear()
	var stage := _view.show_stage()
	if stage == null:
		return
	_model.show()
	_model.turn(_winch.angle(), _winch.noise(Game.content.balance()) * 0.4 + _winch.strain)
	var eye := _lens.global_position
	var from := _model.rope_from()
	var to := stage.pulley()
	_model.lay(to, from, eye, false, false)
	# About to be pulled back, it shivers.
	to += _lens.global_basis.y * (0.006 * _winch.strain * sin(_clock * 55.0)) * eye.distance_to(to)
	_rope.hang(from, to, 0.03 * (1.0 - _winch.speed), eye)
