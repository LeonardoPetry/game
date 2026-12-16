# Builds content definitions in memory for the core tests, so each test states
# the visitors and rules it needs instead of depending on the files in content/.
# Not a test script: GUT only runs files that start with test_, and this one
# is named for the class it holds.
class_name ContentFixture
extends RefCounted


const ASK := &"investigation.ask"
const LANTERN := &"investigation.lantern"
const NO_BREATH := &"tell.no_breath"
const EYE_SHINE := &"tell.eye_shine"


static func visitor(id: StringName, impostor_chance: float = 0.5) -> VisitorDef:
	var def := VisitorDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.greeting_key = "%s.greeting" % id
	def.impostor_chance = impostor_chance
	return def


static func investigation(id: StringName, patience_cost: int = 1) -> InvestigationDef:
	var def := InvestigationDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.patience_cost = patience_cost
	return def


static func tell(id: StringName, revealed_by: Array[InvestigationDef]) -> TellDef:
	var def := TellDef.new()
	def.id = id
	def.revealed_by = revealed_by
	return def


static func balance(impostor_tells: Array[TellDef], min_tells: int = 1, max_false: int = 1) -> BalanceDef:
	var def := BalanceDef.new()
	def.id = &"balance.door"
	def.impostor_tells = impostor_tells
	def.impostor_min_tells = min_tells
	def.human_max_false_tells = max_false
	return def


# The smallest door a catalog needs: asking reveals that the visitor does not
# breathe, the lantern that the eyes shine, and every impostor shows at least
# one of the two.
static func door() -> Array[Resource]:
	var ask := investigation(ASK)
	var lantern := investigation(LANTERN, 2)
	var no_breath := tell(NO_BREATH, [ask])
	var eye_shine := tell(EYE_SHINE, [lantern])
	return [ask, lantern, no_breath, eye_shine, balance([no_breath, eye_shine])]


# A portrait whose three images line up, with the eyes in the top of a 20×30
# figure.
static func portrait(id: StringName = &"portrait.a") -> PortraitDef:
	var def := PortraitDef.new()
	def.id = id
	def.texture = image_texture(20, 30)
	def.eyes_closed = image_texture(20, 30)
	def.normal_map = image_texture(20, 30)
	def.eye_rect = Rect2i(5, 6, 10, 2)
	def.eye_points = PackedVector2Array([Vector2(7, 7), Vector2(12, 7)])
	return def


static func image_texture(width: int, height: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(width, height, false, Image.FORMAT_RGBA8))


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


# A catalog whose translation has every key the given definitions use, so only
# the problem a test plants shows up in its errors. Without a balance in defs,
# the door() set joins them, since every catalog needs one.
static func db(defs: Array[Resource]) -> ContentDB:
	var all: Array[Resource] = defs.duplicate()
	if not defs.any(func(def: Resource) -> bool: return def is BalanceDef):
		all.append_array(door())
	var translation := Translation.new()
	translation.locale = "pt_BR"
	for def: Resource in all:
		if def is VisitorDef:
			translation.add_message((def as VisitorDef).name_key, "nome")
			translation.add_message((def as VisitorDef).greeting_key, "fala")
		elif def is InvestigationDef:
			translation.add_message((def as InvestigationDef).name_key, "ação")
	return ContentDB.from_defs(all, translation)
