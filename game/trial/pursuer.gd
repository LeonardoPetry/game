# Where the Apresentador is behind the carriage (card #153, a Proposta on trial).
# He comes on with the time; seen through the gap he stops and bows, for less
# time at each look, and the bow ends even while he is watched. The dark hurries
# him, and so does losing the mask, for good. It knows nothing
# of the screen: game/trial/trial.gd gives it the time and the looks.
# Left out on purpose: the core. If the stretch passes its test (card #155), the
# rule goes to core/run with facts, a generator and the save (card #157), and
# this file goes with the branch.
class_name Pursuer
extends RefCounted

## Seconds until he reaches the carriage.
var distance: float
## How many bows he made since the carriage last left.
var bows_given := 0
## The mask was taken from him.
var angry := false
## How loud the player is, from 0 to 1.
var noise := 0.0

var _tuning: PursuitTuning
var _bow_left := 0.0
var _was_looking := false


func _init(tuning: PursuitTuning) -> void:
	_tuning = tuning
	distance = tuning.start_seconds


func advance(delta: float, looking: bool, dark := false) -> void:
	if looking and not _was_looking and not bowing() and bows_given < _tuning.bow_seconds.size():
		_bow_left = _tuning.bow_seconds[bows_given] * (_tuning.bow_in_anger if angry else 1.0)
		bows_given += 1
	elif not looking and _tuning.bow_only_while_watched:
		_bow_left = 0.0
	_was_looking = looking
	var walked := maxf(delta - _bow_left, 0.0)
	_bow_left = maxf(_bow_left - delta, 0.0)
	distance = maxf(distance - walked * haste(dark), 0.0)


## How fast he comes, against his usual walk.
func haste(dark: bool) -> float:
	return 1.0 + (_tuning.haste_in_the_dark if dark else 0.0) + (_tuning.haste_in_anger if angry else 0.0) + _tuning.haste_in_noise * noise


func bowing() -> bool:
	# Steps of a tenth leave a dust of floats behind.
	return _bow_left > 0.0001


func arrived() -> bool:
	return distance <= 0.0


## How near he is, from 0 at the start of his way to 1 at the door.
func nearness() -> float:
	return clampf(1.0 - distance / _tuning.start_seconds, 0.0, 1.0)


## INF while he bows: his hands are busy, and the silence tells it.
func seconds_between_claps() -> float:
	return INF if bowing() else lerpf(_tuning.clap_far, _tuning.clap_near, nearness())


## The carriage rode on: it gains some road on him, and he may bow anew.
func left_behind() -> void:
	distance = minf(distance + _tuning.lead_on_leaving, _tuning.start_seconds)
	bows_given = 0
	_bow_left = 0.0


## The rope pulled back is heard: he is that much nearer, but not yet at the door.
func heard_the_yank() -> void:
	distance = maxf(distance - _tuning.yank_seconds, minf(distance, 1.0))


func took_someone() -> void:
	distance = _tuning.start_seconds
	_bow_left = 0.0
