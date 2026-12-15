# The content catalog (docs/arquitetura.md, section 5): loads every definition
# under content/, indexes it by its stable id and validates it. The same
# validation runs in CI (tests/content/), so a broken id, reference or
# translation key fails the PR instead of the game. Errors are collected, not
# raised, so one run lists every problem at once.
class_name ContentDB
extends RefCounted

const ROOT := "res://content"
const SOURCE_TRANSLATION := "res://i18n/pt_BR.po"

# Every Def class and the prefix its ids carry. A Def class that is not listed
# here is reported, so a new type cannot skip the id rules.
const ID_PREFIXES := {
	&"VisitorDef": "visitor.",
	&"ConsequenceRuleDef": "rule.",
}

## Lowercase words joined by dots, at least two: visitor.hat_man, stop.feira.well.
const ID_PATTERN := "^[a-z][a-z0-9_]*(\\.[a-z0-9_]+)+$"

var errors := PackedStringArray()
var _by_id: Dictionary[StringName, Resource] = {}
# Sorted once: the catalog never changes after it is built.
var _ids_in_order: Array[StringName] = []


## Loads every .tres under root and checks translation keys against pt_BR, the
## source language (section 10).
static func load_dir(root: String = ROOT) -> ContentDB:
	var defs: Array[Resource] = []
	var problems := PackedStringArray()
	for path: String in _resource_paths(root):
		var resource := load(path)
		if resource == null:
			problems.append("%s: cannot be loaded" % path)
		else:
			defs.append(resource)
	var translation: Translation = null
	if ResourceLoader.exists(SOURCE_TRANSLATION):
		translation = load(SOURCE_TRANSLATION) as Translation
	var db := from_defs(defs, translation)
	db.errors = problems + db.errors
	return db


## Indexes every definition first and checks them after, so a condition can
## name an id defined in any file.
static func from_defs(defs: Array[Resource], translation: Translation) -> ContentDB:
	var db := ContentDB.new()
	if translation == null:
		db.errors.append("%s: the pt_BR translation cannot be loaded" % SOURCE_TRANSLATION)
	var regex := RegEx.create_from_string(ID_PATTERN)
	for def: Resource in defs:
		var type := _type_of(def)
		if not ID_PREFIXES.has(type):
			db.errors.append("%s: not a content definition" % _describe(def))
			continue
		var id: StringName = def.get(&"id")
		if regex.search(String(id)) == null or not String(id).begins_with(ID_PREFIXES[type]):
			db.errors.append("%s: id must be lowercase and start with %s" % [id, ID_PREFIXES[type]])
		if db._by_id.has(id):
			db.errors.append("%s: id is used twice" % id)
			continue
		db._by_id[id] = def
	db._ids_in_order.assign(db._by_id.keys())
	db._ids_in_order.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in db._ids_in_order:
		db.errors.append_array(db._check(db._by_id[id], translation))
	return db


func visitor(id: StringName) -> VisitorDef:
	return _by_id.get(id) as VisitorDef


## Every visitor, in id order.
func visitors() -> Array[VisitorDef]:
	var found: Array[VisitorDef] = []
	for id: StringName in _ids_in_order:
		if _by_id[id] is VisitorDef:
			found.append(_by_id[id])
	return found


## The rules checked at this checkpoint, in id order, so they fire the same way
## on every PC and in the simulator.
func rules_at(checkpoint: StringName) -> Array[ConsequenceRuleDef]:
	var found: Array[ConsequenceRuleDef] = []
	for id: StringName in _ids_in_order:
		var rule := _by_id[id] as ConsequenceRuleDef
		if rule != null and rule.checkpoint == checkpoint:
			found.append(rule)
	return found


func _check(def: Resource, translation: Translation) -> PackedStringArray:
	var problems := PackedStringArray()
	if def is VisitorDef:
		var visitor_def := def as VisitorDef
		for key: String in [visitor_def.name_key, visitor_def.greeting_key]:
			if key.is_empty() or (translation != null and translation.get_message(key) == &""):
				problems.append("%s: translation key '%s' is missing in pt_BR" % [visitor_def.id, key])
	elif def is ConsequenceRuleDef:
		var rule := def as ConsequenceRuleDef
		if not Checkpoints.is_known(rule.checkpoint):
			problems.append("%s: unknown checkpoint '%s'" % [rule.id, rule.checkpoint])
		problems.append_array(_check_condition(rule.id, rule.condition))
	return problems


func _check_condition(rule_id: StringName, condition: ConditionDef) -> PackedStringArray:
	var problems := PackedStringArray()
	if condition == null:
		problems.append("%s: a condition is missing" % rule_id)
	elif condition is FactCountDef:
		var count := condition as FactCountDef
		if not FactTypes.is_known(count.fact_type):
			problems.append("%s: unknown fact type '%s'" % [rule_id, count.fact_type])
		else:
			problems.append_array(_check_filter(rule_id, count))
		if count.count < 0:
			problems.append("%s: fact count below zero" % rule_id)
	elif condition is AllOfDef or condition is AnyOfDef:
		var children: Array[ConditionDef] = condition.get(&"conditions")
		if children.is_empty():
			problems.append("%s: AllOf/AnyOf without conditions" % rule_id)
		for child: ConditionDef in children:
			problems.append_array(_check_condition(rule_id, child))
	elif condition is NotDef:
		problems.append_array(_check_condition(rule_id, (condition as NotDef).condition))
	else:
		problems.append("%s: unknown condition %s" % [rule_id, _describe(condition)])
	return problems


# A filter key must be an arg the fact type carries, and a value that looks like
# an id (it has a known prefix) must be in the catalog: either typo would make
# the rule never fire, with nothing in the log.
func _check_filter(rule_id: StringName, count: FactCountDef) -> PackedStringArray:
	var problems := PackedStringArray()
	var carried: Array = FactTypes.ARGS[count.fact_type]
	for key: Variant in count.filter:
		if not carried.has(str(key)):
			problems.append("%s: %s facts carry no arg '%s'" % [rule_id, count.fact_type, key])
		var value := str(count.filter[key])
		for prefix: String in ID_PREFIXES.values():
			if value.begins_with(prefix) and not _by_id.has(StringName(value)):
				problems.append("%s: filter names '%s', which is not in the catalog" % [rule_id, value])
	return problems


static func _type_of(def: Resource) -> StringName:
	var script := def.get_script() as Script
	return script.get_global_name() if script != null else &""


static func _describe(resource: Resource) -> String:
	return resource.resource_path if not resource.resource_path.is_empty() else str(resource)


# ResourceLoader.list_directory lists resources as load() sees them, so the
# .remap files of an exported game come back under their original names.
# Directories end with "/".
static func _resource_paths(root: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for entry: String in ResourceLoader.list_directory(root):
		if entry.ends_with("/"):
			paths.append_array(_resource_paths(root.path_join(entry.trim_suffix("/"))))
		elif entry.ends_with(".tres") or entry.ends_with(".res"):
			paths.append(root.path_join(entry))
	return paths
