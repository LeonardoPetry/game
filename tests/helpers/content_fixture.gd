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
const REGION := &"region.test"
const STAGE := &"stage.test"
const GATE := &"map_node.test.gate"
const NEAR := &"map_node.test.near"
const FAR := &"map_node.test.far"
const SIDE := &"map_node.test.side"
const GATE_NEAR := &"road.test.gate_near"
const NEAR_FAR := &"road.test.near_far"
const GATE_SIDE := &"road.test.gate_side"
const RUMOR_FAR := &"rumor.test.far"
const RUMOR_SIDE := &"rumor.test.side"
const PERISCOPE := &"investigation.periscope"
const STOP := &"stop.test.near"
const FIND_PLAIN := &"find.plain"
const FIND_DARK := &"find.dark"
const FIND_FLASH := &"find.flash"
const FIND_ABSENT := &"find.absent"
const FIND_TOLD := &"find.told"
const FIND_LIED := &"find.lied"
const RUMOR_NEAR := &"rumor.test.near"
const RUMOR_NEAR_LIE := &"rumor.test.near_lie"


## A run with the first visitor, in id order, already knocking: what the tests of
## the door begin from. A run of the game begins with nobody at it (card #134).
static func start_at_the_door(content: ContentDB, run_seed: int) -> RunRules:
	var rules := RunRules.start(content, run_seed)
	Knocks.first(rules)
	return rules


## The same for the run the scenes read.
static func start_game_at_the_door(run_seed: int) -> void:
	Game.start_run(run_seed)
	Knocks.first(Game.rules)
	Game.state_changed.emit()


static func visitor(id: StringName, impostor_chance: float = 0.5) -> VisitorDef:
	var def := VisitorDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.held_line_key = "%s.held" % id
	def.impostor_chance = impostor_chance
	return def


# What they say as they keep watch on the road behind (card #162).
static func with_lookout(def: VisitorDef) -> VisitorDef:
	def.lookout_answer_key = "%s.lookout.answer" % def.id
	def.lookout_nobody_key = "%s.lookout.nobody" % def.id
	def.lookout_someone_key = "%s.lookout.someone" % def.id
	def.lookout_near_key = "%s.lookout.near" % def.id
	return def


# What the others tell of them at the refuge's fire (card #130).
static func with_rumors(def: VisitorDef) -> VisitorDef:
	def.quirk_rumor_key = "%s.quirk" % def.id
	def.sore_rumor_key = "%s.sore" % def.id
	def.lie_rumor_key = "%s.lie" % def.id
	return def


static func investigation(id: StringName, patience_cost: int = 1) -> InvestigationDef:
	var def := InvestigationDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.patience_cost = patience_cost
	return def


# A line of the conversation (card #89): one page per key, then the choices.
static func line(page_keys: Array[String], choices: Array[ChoiceDef] = []) -> LineDef:
	var def := LineDef.new()
	def.page_keys = page_keys
	def.choices = choices
	return def


# An option of the conversation, a line to say by default, costing 1.
static func choice(
	id: StringName, next: LineDef = null, tone: StringName = ChoiceDef.NEUTRAL,
	effect: StringName = ChoiceDef.SAY, patience_cost: int = 1
) -> ChoiceDef:
	var def := ChoiceDef.new()
	def.id = id
	def.text_key = "%s.text" % id
	def.tone = tone
	def.effect = effect
	def.patience_cost = patience_cost
	def.next = next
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
	# No road brings a knock unless the test asks for one (card #94): a knock
	# drawn on the way would change what the stop and the door tests look at.
	def.knock_chance = 0.0
	def.knock_chance_per_strain = 0.0
	# Nobody is lost from the step and no impostor harms on the road unless the
	# test asks (card #96), for the same reason.
	def.step_loss_chance = 0.0
	def.step_loss_per_length = 0.0
	def.step_loss_per_strain = 0.0
	def.mischief_chance = 0.0
	# The time burns no oil and strains nothing unless the test asks (card #92):
	# the time a test passes for a lightning or a knock would change the flame.
	def.seconds_per_oil = 0.0
	def.strain_per_minute = 0.0
	# Whoever is ignored just leaves unless the test asks (card #98): one who
	# waits would knock again, and one at the window would wear a grudge, in the
	# middle of what the other tests look at.
	def.ignored_wait_weight = 0
	def.ignored_window_weight = 0
	def.ignored_later_weight = 0
	# Nobody pursues the carriage unless the test asks (card #157): he would record
	# facts and draw in the middle of any second expedition.
	def.pursuit_start_seconds = 0.0
	# The run sets out as often as the test asks (card #97): the tests that go
	# out and back again over many expeditions are not about the run's end.
	def.expeditions = 99
	return def


# The smallest door a catalog needs: asking reveals that the visitor does not
# breathe, the lantern that the eyes shine, and every impostor shows at least
# one of the two.
static func door() -> Array[Resource]:
	var ask := investigation(ASK)
	ask.choice_effect = ChoiceDef.SAY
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


# A silent murmur of a second that repeats (card #111): enough for the catalog
# and for the door, whose tests never need to hear it.
static func voice() -> VoiceDef:
	var murmur := AudioStreamWAV.new()
	murmur.format = AudioStreamWAV.FORMAT_16_BITS
	murmur.mix_rate = 24000
	var silence := PackedByteArray()
	silence.resize(48000)
	murmur.data = silence
	murmur.loop_mode = AudioStreamWAV.LOOP_FORWARD
	murmur.loop_end = 24000
	var def := VoiceDef.new()
	def.murmur = murmur
	return def


static func image_texture(width: int, height: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(width, height, false, Image.FORMAT_RGBA8))


static func map_node(id: StringName, position: Vector2i = Vector2i(10, 10)) -> MapNodeDef:
	var def := MapNodeDef.new()
	def.id = id
	def.name_key = "%s.name" % id
	def.position = position
	return def


static func road(id: StringName, from: MapNodeDef, to: MapNodeDef) -> RoadDef:
	var def := RoadDef.new()
	def.id = id
	def.from = from
	def.to = to
	# Short, for the tests that are not about the time on it (card #156).
	def.seconds = 1
	return def


static func rumor(id: StringName, node: MapNodeDef, true_chance: float = 0.5) -> RumorDef:
	var def := RumorDef.new()
	def.id = id
	def.note_key = "%s.note" % id
	def.node = node
	def.true_chance = true_chance
	return def


# A small region: the gate is the entry, the near point and the side point are
# a road away from it, and the far point is a road past the near one, so it
# stays in the fog until the carriage reaches the near point. One rumor is
# always true, about the far point, and one never is, about the side point.
static func region() -> Array[Resource]:
	var gate := map_node(GATE, Vector2i(20, 200))
	var near := map_node(NEAR, Vector2i(120, 150))
	var far := map_node(FAR, Vector2i(300, 60))
	var side := map_node(SIDE, Vector2i(200, 220))
	var gate_near := road(GATE_NEAR, gate, near)
	var near_far := road(NEAR_FAR, near, far)
	var gate_side := road(GATE_SIDE, gate, side)
	var map := MapDef.new()
	map.id = &"map.test"
	map.entry = gate
	map.nodes = [gate, near, far, side]
	map.roads = [gate_near, near_far, gate_side]
	var def := RegionDef.new()
	def.id = REGION
	def.name_key = "region.test.name"
	def.map = map
	def.stage = stage()
	return [
		def, map, def.stage, gate, near, far, side, gate_near, near_far, gate_side,
		rumor(RUMOR_FAR, far, 1.0), rumor(RUMOR_SIDE, side, 0.0),
	]


# The region above with a stop at its near point (card #55), and the door, whose
# lantern searches it too. One find lies in plain sight; the lantern shows one
# and the lightning's flash another (card #90); one is never there. The last two
# are tied to rumors and their own chance says the opposite, so only the rumor
# can decide them.
static func region_with_stop() -> Array[Resource]:
	var defs := region()
	defs.append_array(door())
	var lantern := find(defs, LANTERN) as InvestigationDef
	var periscope := investigation(PERISCOPE)
	periscope.post = RunState.POST_PERISCOPE
	for action: InvestigationDef in [lantern, periscope]:
		action.searches_stop = true
	var near := find(defs, NEAR) as MapNodeDef
	var told := rumor(RUMOR_NEAR, near, 1.0)
	var lie := rumor(RUMOR_NEAR_LIE, near, 0.0)
	var stop := StopDef.new()
	stop.id = STOP
	stop.layers = [stage().layers[0]]
	stop.earth_height = 1.0
	stop.ground_color = Color(0.3, 0.2, 0.1)
	stop.finds = [
		stop_find(FIND_PLAIN, periscope, 1.0),
		stop_find(FIND_DARK, lantern, 1.0),
		stop_find(FIND_FLASH, null, 1.0),
		stop_find(FIND_ABSENT, lantern, 0.0),
		stop_find(FIND_TOLD, lantern, 0.0),
		stop_find(FIND_LIED, lantern, 1.0),
	]
	told.find = stop.finds[4].find
	lie.find = stop.finds[5].find
	stop.finds[0].in_plain_sight = true
	near.stop = stop
	defs.append_array([periscope, told, lie, stop])
	for entry: StopFindDef in stop.finds:
		defs.append(entry.find)
	return defs


static func stop_find(id: StringName, revealed_by: InvestigationDef, chance: float) -> StopFindDef:
	var found := FindDef.new()
	found.id = id
	found.texture = image_texture(16, 16)
	var def := StopFindDef.new()
	def.find = found
	def.at = Vector2i(300, 240)
	def.chance = chance
	# No search: the lightning's flash shows it (card #90).
	if revealed_by == null:
		def.shown_by_lightning = true
	else:
		def.revealed_by = [revealed_by]
	return def


## The small region, with a view of the refuge too (card #127): one layer.
static func with_refuge_stage() -> Array[Resource]:
	var defs := region()
	var refuge := stage()
	refuge.id = ContentDB.REFUGE_STAGE
	refuge.layers.resize(1)
	defs.append(refuge)
	return defs


# A stage of two layers, a near one and a far one, with images of the size the
# art pipeline gives a scenery layer (630×270) and no pixels to load.
static func stage() -> StageDef:
	var def := StageDef.new()
	def.id = STAGE
	def.sky = scenery_image()
	def.fog_begin = 5.0
	def.fog_end = 40.0
	for at: Vector2 in [Vector2(4.0, 5.0), Vector2(20.0, 25.0)]:
		var layer := StageLayerDef.new()
		layer.texture = scenery_image()
		layer.distance = at.x
		layer.height = at.y
		def.layers.append(layer)
	return def


static func scenery_image() -> Texture2D:
	var image := PlaceholderTexture2D.new()
	image.size = Vector2(630, 270)
	return image


## The definition with this id among defs, or null.
static func find(defs: Array[Resource], id: StringName) -> Resource:
	for def: Resource in defs:
		if def.get(&"id") == id:
			return def
	return null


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


# Every page and option of the visitor's conversation, translated.
static func add_dialogue_keys(visitor: VisitorDef, translation: Translation) -> void:
	for said: LineDef in ContentDB.lines_of(visitor):
		for key: String in said.page_keys + said.slip_page_keys:
			translation.add_message(key, "fala")
		for option: ChoiceDef in said.choices:
			if option != null:
				translation.add_message(option.text_key, "opção")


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
			translation.add_message((def as VisitorDef).held_line_key, "fala")
			var told := def as VisitorDef
			for key: String in told.fire_lines + told.lookout_keys() + told.again_keys() + [told.morning_key, told.quirk_rumor_key, told.sore_rumor_key, told.lie_rumor_key]:
				if key != "":
					translation.add_message(key, "fala")
			add_dialogue_keys(def as VisitorDef, translation)
		elif def is InvestigationDef:
			translation.add_message((def as InvestigationDef).name_key, "ação")
		elif def is TellDef and (def as TellDef).told_key != "":
			translation.add_message((def as TellDef).told_key, "mania")
			if (def as TellDef).beside_key != "":
				translation.add_message((def as TellDef).beside_key, "mania")
		elif def is RegionDef:
			translation.add_message((def as RegionDef).name_key, "região")
		elif def is MapNodeDef:
			translation.add_message((def as MapNodeDef).name_key, "ponto")
		elif def is RumorDef:
			translation.add_message((def as RumorDef).note_key, "rumor")
	return ContentDB.from_defs(all, translation)


## Puts these defs' road in 3D (card #184): the stop gets a model, and every find a
## place on it.
static func stand_in_3d(defs: Array[Resource]) -> void:
	var scene := load("res://assets/graphics/finds/page.glb") as PackedScene
	var piece := StopPieceDef.new()
	piece.model = scene
	var stop := find(defs, STOP) as StopDef
	# As near as the Feira's: farther off, the lens finds the ground by itself.
	stop.layers[0].distance = 8.0
	stop.layers[0].height = 7.0
	stop.model = StopModelDef.new()
	stop.model.pieces = [piece]
	for entry: StopFindDef in stop.finds:
		entry.model_at = Vector2.ZERO
		entry.find.model = scene
	(find(defs, REGION) as RegionDef).stage.in_3d = true
