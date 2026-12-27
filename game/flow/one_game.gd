# One game at a time over the same save (card #227): two open would write over each
# other, and the one left on the menu would bring an old run back.
#
# Whoever plays holds a file open beside the save for as long as the process lives.
# Windows refuses to erase a file somebody holds open, so another game that cannot
# erase it knows the first is there; and it lets go by itself when the process
# ends, however it ends, so a crash leaves nothing to clean.
# Elsewhere an open file can be erased and nobody is ever refused: the playtest
# goes out for Windows only (tools/exportar.sh).
# Left out on purpose: a local port, which another program may have taken; the
# number of the process, which the system gives to another one later; and two games
# opened within the same instant, between the erasing and the holding.
class_name OneGame
extends RefCounted

const BESIDE := ".open"

static var _held: FileAccess
static var _path := ""


## Whether this game may write there, held from now on. A folder that takes no
## file at all is no other game: the writing itself will tell.
static func take(save: String) -> bool:
	var path := save + BESIDE
	if _held != null and _path == path:
		return true
	let_go()
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		return false
	_held = FileAccess.open(path, FileAccess.WRITE)
	_path = path
	return true


## For the tests; the game holds it until its process ends.
static func let_go() -> void:
	_held = null
	if _path != "" and FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	_path = ""
