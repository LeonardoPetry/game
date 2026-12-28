# A small text file that a crash, a full disk or a power cut does not lose (card
# #227): the run's save and the options.
#
# The text goes to a temporary beside the file, is read back, and only then takes
# its place, and the one that was there stays as the older until the next writing.
# On Windows Godot's rename erases the file it lands on before it moves
# (drivers/windows/dir_access_windows.cpp), and closing a file does not send it to
# the disk: a power cut may leave the last one with its name and nothing inside.
# So whoever reads goes through copies(), from the newest, to the first that is
# whole, and tells refuse() of each that is not.
# A refused file is never erased for a new one: it goes aside, and never over the
# older, which may be the good one it was passed over for.
# Left out on purpose: letting the player choose the older one, which would undo
# the decisions the game is about (game/flow/run_keeper.gd); and forcing the disk,
# which Godot has no call for, so two writings seconds before a power cut may both
# be lost.
class_name SafeFile
extends RefCounted

const TEMPORARY := ".tmp"
const OLDER := ".old"
const REFUSED := ".refused"

# The files whoever read them could not use.
static var _refused: Dictionary[String, bool] = {}


static func write(path: String, text: String) -> Error:
	var temporary := path + TEMPORARY
	var error := _clear_the_way(path)
	if error != OK:
		return error
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_string(text)
	file.close()
	# The disk may only fail as the file closes, which says nothing.
	if not stored or FileAccess.get_file_as_string(temporary) != text:
		DirAccess.remove_absolute(temporary)
		return ERR_FILE_CORRUPT if stored else ERR_FILE_CANT_WRITE
	if FileAccess.file_exists(path):
		error = DirAccess.rename_absolute(path, path + OLDER)
		if error != OK:
			return error
	return DirAccess.rename_absolute(temporary, path)


## What there is to read, from the newest to the oldest: the file, the one that was
## about to take its place, the one before it.
static func copies(path: String) -> Array[String]:
	var there: Array[String] = []
	for file: String in [path, path + TEMPORARY, path + OLDER]:
		# Judged again by whoever asks.
		_refused.erase(file)
		if FileAccess.file_exists(file):
			there.append(file)
	return there


## This copy is not one of ours, or not whole.
static func refuse(file: String) -> void:
	_refused[file] = true


## Every copy; the file itself last, for none of the others to stand for it.
static func erase(path: String) -> Error:
	for file: String in [path + OLDER, path + TEMPORARY, path + REFUSED, path]:
		_refused.erase(file)
		if FileAccess.file_exists(file):
			var error := DirAccess.remove_absolute(file)
			if error != OK:
				return error
	return OK


# Before writing, which begins by emptying the temporary: a refused file goes
# aside, and a swap that was cut short ends, for the temporary may be the best copy.
static func _clear_the_way(path: String) -> Error:
	var temporary := path + TEMPORARY
	for file: String in [path, temporary]:
		if _refused.has(file) and FileAccess.file_exists(file):
			var error := DirAccess.rename_absolute(file, path + REFUSED)
			if error != OK:
				return error
		_refused.erase(file)
	if FileAccess.file_exists(temporary) and not FileAccess.file_exists(path):
		return DirAccess.rename_absolute(temporary, path)
	return OK
