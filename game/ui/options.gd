# What the player set, kept between sessions (card #227): the volume of the mix
# and of the music, the tremble of the sight and the whole screen. One small file
# in user://, apart from the run's save (docs/arquitetura.md, section 8): a run
# that ends erases its save, and must not take the volume with it.
#
# The values live where they act (the audio buses, Nerves.trembles,
# GameWindow.fullscreen) and nowhere else: load_kept() hands them out and save()
# reads them back, so there is no second copy to disagree.
#
# Nothing is read or written until the start screen calls keep(): the tests and
# the capture tools open game/main.tscn straight, and must neither hear the
# volume of whoever runs them nor write over it.
#
# Reading treats the file as outside input. No file, one that does not parse, or
# one of another version leaves every value as the game ships it; one bad value
# leaves only that one. JSON, which builds no object as it parses; the run's save
# is Godot text only for its 64-bit seed.
# Left out on purpose: a migration, until there is a second version; the keys,
# until some screen changes them.
class_name Options
extends RefCounted

const VERSION := 1
const PATH := "user://options.json"
const MASTER := &"Master"
const MUSIC := &"Music"
## The most a slider gives: twice the mix.
const LOUDEST := 2.0
const MAX_BYTES := 4096

## Where the options are kept; empty while nobody asked to keep them.
static var path := ""
## Whether what was set is still to be written: since a change, or since the disk
## refused it. Whoever shows the options tries again (game/ui/option_rows.gd).
static var pending := false
static var _warned := false


## From here on the options are read from this file and written to it. What is still
## to be written is newer than the file.
static func keep(file: String = PATH) -> void:
	path = file
	if not pending:
		load_kept()


static func load_kept() -> void:
	if path == "":
		return
	for file: String in SafeFile.copies(path):
		var values := read(file)
		if not values.is_empty():
			_apply(values)
			return
		SafeFile.refuse(file)


## A crash in the middle leaves the last ones or these, whole (SafeFile).
static func save() -> Error:
	if path == "":
		pending = false
		return OK
	var error := SafeFile.write(path, JSON.stringify({
		"version": VERSION,
		"volume": volume(MASTER),
		"music": volume(MUSIC),
		"tremble": Nerves.trembles,
		"fullscreen": GameWindow.fullscreen,
	}, "\t"))
	if error != OK and not _warned:
		push_warning("options not written: %s" % error_string(error))
	_warned = error != OK
	pending = error != OK
	return error


## The good values of this file, by name; empty when it is not one of ours.
static func read(file: String) -> Dictionary:
	var opened := FileAccess.open(file, FileAccess.READ)
	if opened == null or opened.get_length() > MAX_BYTES:
		push_warning("options refused: unreadable or too large")
		return {}
	var json := JSON.new()
	# Not get_as_text(), which reports bytes that are no text as an engine error.
	if json.parse(opened.get_buffer(opened.get_length()).get_string_from_ascii()) != OK or not json.data is Dictionary:
		push_warning("options refused: not what this game writes")
		return {}
	var data: Dictionary = json.data
	# JSON reads every number as a float.
	if not data.get("version") is float or data["version"] != float(VERSION):
		push_warning("options refused: of another version")
		return {}
	var good := {}
	for name: String in ["volume", "music"]:
		if data.get(name) is float and data[name] >= 0.0 and data[name] <= LOUDEST:
			good[name] = data[name]
	for name: String in ["tremble", "fullscreen"]:
		if data.get(name) is bool:
			good[name] = data[name]
	return good


static func volume(bus: StringName) -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))


static func set_volume(bus: StringName, value: float) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), value)


static func _apply(values: Dictionary) -> void:
	if values.has("volume"):
		set_volume(MASTER, values["volume"])
	if values.has("music"):
		set_volume(MUSIC, values["music"])
	Nerves.trembles = values.get("tremble", Nerves.trembles)
	GameWindow.fullscreen = values.get("fullscreen", GameWindow.fullscreen)
