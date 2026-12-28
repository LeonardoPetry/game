# Keeps the run in its file as it is played (card #227; docs/arquitetura.md,
# section 8), so whoever closes the game, or loses it to a crash, goes on from
# there: every few seconds, when the run is not as it was last written, and at once
# when the player leaves or closes the window. It looks at the run itself and not at
# Game.state_changed, which says nothing of the time that passes alone. A run that
# ended has nothing to go on with, so its file is erased. What the disk refuses is
# tried again as long as this lasts.
#
# A window asked to close with the run refused by the disk stays open once, for the
# scene to say so (not_closed); asked again, it closes. That state never outlives
# this node, so nothing can leave the game impossible to close.
#
# It keeps nothing until the start screen calls keep(): the tests and the capture
# tools open game/main.tscn straight, and must not write over the run of whoever
# runs them.
# Left out on purpose: several saves, and going back to an earlier one, which would
# undo the decisions the game is about.
class_name RunKeeper
extends Node

## The window was asked to close, and stays open because the run could not be kept.
signal not_closed

## Seconds between two writings, and between two tries: the run is a few kilobytes,
## but it changes at every tick of the clock.
const EVERY := 5.0
## How long what says the run is lost takes no answer: more than the half second
## between the two presses of a double click on Windows.
const GUARD_SECONDS := 0.6

## Where the run is kept; empty while nobody asked to keep it.
static var path := ""

var _since := EVERY
# The run as it is in the file, by its hash; null while nothing of it is there.
var _kept: Variant = null
var _saw_end := false
var _warned := false
# When not_closed was told, in the engine's milliseconds; 0 when it has not been.
var _told_at := 0


static func keep(file: String = RunSave.PATH) -> void:
	path = file


static func keeps() -> bool:
	return path != ""


## Whether there was time to read what was said at this moment, in the engine's
## milliseconds; 0 is nothing said.
static func was_read(told_at: int) -> bool:
	return told_at == 0 or Time.get_ticks_msec() - told_at >= GUARD_SECONDS * 1000.0


func _init() -> void:
	# The night ends with the tree stopped (game/refuge/morning.gd).
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_process(keeps())


func _process(delta: float) -> void:
	_since += delta
	# The end does not wait: its first try is on the spot.
	if _since < EVERY and _ended() == _saw_end:
		return
	_saw_end = _ended()
	_since = 0.0
	if _saw_end or _kept != _run_now():
		write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_close_asked()


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true


## The player went back to the run after being told: the next time tells again.
func play_on() -> void:
	_told_at = 0


# The engine looks at auto_accept_quit right after this notification.
func _on_close_asked() -> void:
	var lost := write() != OK
	get_tree().auto_accept_quit = not lost or (_told_at > 0 and was_read(_told_at))
	if lost and _told_at == 0:
		_told_at = Time.get_ticks_msec()
		not_closed.emit()


## Writes the run as it is now, or erases the file of one that ended.
func write() -> Error:
	if not keeps() or Game.rules == null:
		return OK
	_since = 0.0
	var error := RunSave.erase(path) if _ended() else RunSave.write(Game.rules.state, path)
	if error == OK:
		_kept = null if _ended() else _run_now()
	elif not _warned:
		push_warning("run not kept: %s" % error_string(error))
	_warned = error != OK
	return error


func _run_now() -> Variant:
	return Game.rules.state.to_dict().hash() if Game.rules != null else null


func _ended() -> bool:
	return Game.rules != null and Game.rules.run_ended()
