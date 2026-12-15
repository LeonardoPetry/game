# The run save (docs/arquitetura.md, section 8): the RunState as Godot text
# (var_to_str of primitives) in user://, with a save_version. Not JSON, because
# Godot's JSON reads every number as a float and would lose the 64-bit seed.
#
# Reading treats the file as outside input: anything that is not a save of a
# known version, with the shape RunState writes, gives null instead of a run.
# The profile file (endings gallery, lore journal) is left out on purpose: the
# prototype has neither (docs/prototipo.md).
class_name RunSave
extends RefCounted

## Raise it whenever RunState.to_dict changes, and teach migrate() the step.
const SAVE_VERSION := 1
const PATH := "user://run.save"

# str_to_var builds objects from text such as Object(Node, ...) or
# Resource("res://..."), seen on Godot 4.7.2. A save only holds primitives, so
# text with any of these constructors is refused before it is parsed.
const OBJECT_CONSTRUCTORS: Array[String] = ["Object(", "Resource("]


static func to_text(state: RunState) -> String:
	return var_to_str({"save_version": SAVE_VERSION, "run": state.to_dict()})


static func from_text(text: String) -> RunState:
	for constructor: String in OBJECT_CONSTRUCTORS:
		if text.contains(constructor):
			push_warning("save refused: it builds objects")
			return null
	var data: Variant = str_to_var(text)
	if not data is Dictionary or not (data as Dictionary).get("save_version") is int:
		push_warning("save refused: no save_version")
		return null
	var version: int = data["save_version"]
	if version > SAVE_VERSION or version < 1:
		push_warning("save refused: version %d, this game reads up to %d" % [version, SAVE_VERSION])
		return null
	var run: Variant = migrate(version, data.get("run"))
	if not _is_run(run):
		push_warning("save refused: the run is not in the shape RunState writes")
		return null
	return RunState.from_dict(run)


static func write(state: RunState, path: String = PATH) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(to_text(state))
	file.close()
	return file.get_error()


static func read(path: String = PATH) -> RunState:
	if not FileAccess.file_exists(path):
		return null
	return from_text(FileAccess.get_file_as_string(path))


## Brings a run saved by an older version up to SAVE_VERSION, one step at a
## time. Version 1 is the first, so there is no step yet.
static func migrate(_version: int, run: Variant) -> Variant:
	return run


static func _is_run(run: Variant) -> bool:
	if not run is Dictionary:
		return false
	var data: Dictionary = run
	if not (data.get("run_seed") is int and data.get("day") is int):
		return false
	var rngs: Variant = data.get("rngs")
	if not rngs is Dictionary:
		return false
	for system: StringName in RunRngs.SYSTEMS:
		if not (rngs as Dictionary).get(String(system)) is int:
			return false
	var visitors: Variant = data.get("visitors")
	if not visitors is Dictionary:
		return false
	for id: Variant in visitors:
		var visitor: Variant = visitors[id]
		if not (id is String and visitor is Dictionary and _has_strings(visitor, ["visitor_id", "nature", "place"])):
			return false
	var facts: Variant = data.get("facts")
	if not facts is Array:
		return false
	for fact: Variant in facts:
		if not (fact is Dictionary and _has_strings(fact, ["type"])):
			return false
		if not ((fact as Dictionary).get("day") is int and (fact as Dictionary).get("args") is Dictionary):
			return false
	return true


static func _has_strings(data: Dictionary, keys: Array[String]) -> bool:
	for key: String in keys:
		if not data.get(key) is String:
			return false
	return true
