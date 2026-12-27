# A small text file that a crash, a full disk or a power cut in the middle of
# writing does not lose (card #227): the run's save and the options.
#
# The text goes to a temporary beside the file, is read back, and only then takes
# its place. On Windows Godot's rename erases the old file before it moves the new
# one (drivers/windows/dir_access_windows.cpp), so a game that goes down between
# the two leaves only the temporary, whole by then: whoever reads asks standing()
# which of the two is there.
# Left out on purpose: an older copy to go back to, which would undo the decisions
# the game is about (game/flow/run_keeper.gd).
class_name SafeFile
extends RefCounted

const TEMPORARY := ".tmp"


static func write(path: String, text: String) -> Error:
	var error := clear_the_way(path)
	if error != OK:
		return error
	var temporary := path + TEMPORARY
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_string(text)
	file.close()
	# The disk may only fail as the file closes, which says nothing.
	if not stored or FileAccess.get_file_as_string(temporary) != text:
		DirAccess.remove_absolute(temporary)
		return ERR_FILE_CORRUPT if stored else ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(temporary, path)


## The one to read: the file, or the temporary when the swap was cut short; empty
## when there is neither.
static func standing(path: String) -> String:
	for file: String in [path, path + TEMPORARY]:
		if FileAccess.file_exists(file):
			return file
	return ""


## Both of them; the temporary first, or it would stand for the file erased.
static func erase(path: String) -> Error:
	for file: String in [path + TEMPORARY, path]:
		if FileAccess.file_exists(file):
			var error := DirAccess.remove_absolute(file)
			if error != OK:
				return error
	return OK


## Ends the swap that was cut short, since writing begins by emptying the
## temporary, which would be the only copy.
static func clear_the_way(path: String) -> Error:
	if standing(path) != path + TEMPORARY:
		return OK
	return DirAccess.rename_absolute(path + TEMPORARY, path)
