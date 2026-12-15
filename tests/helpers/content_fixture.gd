# Builds content definitions in memory for the core tests, so each test states
# the visitors and rules it needs instead of depending on the files in content/.
# Not a test script: GUT only runs files that start with test_, and this one
# is named for the class it holds.
class_name ContentFixture
extends RefCounted


static func visitor(id: StringName, impostor_chance: float = 0.5) -> VisitorDef:
	var def := VisitorDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.greeting_key = "%s.greeting" % id
	def.impostor_chance = impostor_chance
	return def


static func rule(id: StringName, checkpoint: StringName, condition: ConditionDef) -> ConsequenceRuleDef:
	var def := ConsequenceRuleDef.new()
	def.id = id
	def.checkpoint = checkpoint
	def.condition = condition
	return def


static func fact_count(
	type: StringName,
	comparison: FactCountDef.Comparison = FactCountDef.Comparison.AT_LEAST,
	count: int = 1,
	filter: Dictionary = {}
) -> FactCountDef:
	var def := FactCountDef.new()
	def.fact_type = type
	def.comparison = comparison
	def.count = count
	def.filter = filter
	return def


# A catalog whose translation has every key the given visitors use, so only the
# problem a test plants shows up in its errors.
static func db(defs: Array[Resource]) -> ContentDB:
	var translation := Translation.new()
	translation.locale = "pt_BR"
	for def: Resource in defs:
		if def is VisitorDef:
			translation.add_message((def as VisitorDef).name_key, "nome")
			translation.add_message((def as VisitorDef).greeting_key, "fala")
	return ContentDB.from_defs(defs, translation)
