# Keeps the run in its file as it is played (card #227; docs/arquitetura.md,
# section 8), so whoever closes the game, or loses it to a crash, goes on from
# there: a few seconds after something changes in the run, and at once when the
# player leaves or closes the window. A run that ended has nothing to go on with,
# so its file is erased.
#
# It keeps nothing until the start screen calls keep(): the tests and the capture
# tools open game/main.tscn straight, and must not write over the run of whoever
# runs them.
# Left out on purpose: several saves, and going back to an earlier one, which would
# undo the decisions the game is about.
class_name RunKeeper
extends Node

## Seconds between two writings, at least: the run is a few kilobytes, but a
## conversation at the door changes it many times a second.
const EVERY := 5.0

## Where the run is kept; empty while nobody asked to keep it.
static var path := ""

var _changed := true
var _since := EVERY
var _warned := false


static func keep(file: String = RunSave.PATH) -> void:
	path = file


static func keeps() -> bool:
	return path != ""


func _init() -> void:
	# The night ends with the tree stopped (game/refuge/morning.gd).
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_process(keeps())
	Game.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	_since += delta
	if _changed and (_since >= EVERY or _ended()):
		write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		write()


## Writes the run as it is now, or erases the file of one that ended. The time
## that passed counts even when nothing else changed.
func write() -> Error:
	if not keeps() or Game.rules == null:
		return OK
	_changed = false
	_since = 0.0
	var error := OK
	if _ended():
		if FileAccess.file_exists(path):
			error = DirAccess.remove_absolute(path)
	else:
		error = RunSave.write(Game.rules.state, path)
	if error != OK and not _warned:
		_warned = true
		push_warning("run not kept: %s" % error_string(error))
	return error


func _on_state_changed() -> void:
	_changed = true


func _ended() -> bool:
	return Game.rules != null and Game.rules.run_ended()
