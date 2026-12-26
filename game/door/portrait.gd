# The visitor at the door, seen through the gap (card #44; docs/arquitetura.md,
# sections 2 and 9): the portrait of the VisitorDef, moved by its shader
# (portrait.gdshader), on what is behind it outside.
#
# It only shows what the core decided. A tell appears once the core has
# recorded it as seen (RunRules.seen_tells), so the scene never decides what a
# visitor gives away, and never asks the nature. How each tell looks:
# - tell.no_breath: the portrait stops breathing;
# - tell.blink_rhythm: it blinks too often, also a human quirk (decided by
#   Matheus on 16/12: "pisca demais", not "never blinks");
# - tell.eye_shine: the eyes shine while the lantern is raised at them;
# - tell.no_shadow_in_lightning: the flash shows no shadow behind them.
# The lightning is the weather (card #90): it flashes the visitor the core says
# it showed (through the open gap or from the periscope), and the shadow goes
# once the core has seen the tell. A flash the core did not count lights no one:
# lit, an impostor it did not see would cast a shadow, a false sign of a human
# (review of #90).
# Any action that spends the last patience holds the visitor in view while what
# it showed is seen (card #86, decided by Matheus on 18/12, the same for a
# human and an impostor): the tells it revealed, the answer spelled and read,
# and then what became of them (card #113).
# Only then the door moves on. Since card #94 every answer at the door holds
# them too, for ANSWER_SECONDS and what came of it (farewell_key), and they go
# as the answer says: up onto the step (let climb), or aside out of the gap
# (held, ignored, gone). Aside, since the backdrop stands just behind them: there
# is no depth to walk back into. Whoever goes in (opened, or forced) stands still
# until the dark takes them from the doorway (card #215, leave_the_doorway).
# Breathing and the blinking rhythm are decoration
# (section 6): their own generator, never a rule.
# The same scene shows the face of an ignored visitor at the right window
# (card #98) when at_window is on: it shows RunRules.face_at_window instead of
# the visitor at the door, with no backdrop, since the window shows what is
# behind them, and it simply goes when the core says they went, since nothing
# was answered to hold them for. The lantern is never raised at the window, so
# the eyes there never shine.
#
# The door captions rain passing through a face. Voice effects live in
# VisitorVoice. The flash lighting the cabin through the gap is still pending.
extends Node3D

const NO_BREATH := &"tell.no_breath"
const BLINK_RHYTHM := &"tell.blink_rhythm"
const EYE_SHINE := &"tell.eye_shine"
const NO_SHADOW := &"tell.no_shadow_in_lightning"
const LANTERN := &"investigation.lantern"

## The render layer the roof's lens over the door sees (layer 5).
const VISITOR_LAYER := 1 << 4
## Metres per pixel of the art: a portrait cut at the waist, 160 px tall, is a
## person about 0.9 m from the waist up.
const PIXEL_SIZE := 0.0056
## Pixels of room above the head, for it to rise with each breath.
const HEADROOM := 4.0
const BREATH_PERIOD := 4.2
## Pixels the head and shoulders rise at the top of a breath.
const BREATH_RISE := 2.0
## Seconds between two blinks, at random in this range.
const BLINK_GAP := Vector2(2.5, 5.0)
const FAST_BLINK_GAP := Vector2(0.25, 0.6)
const BLINK_TIME := 0.12
## The lightning's light over time: a strike, a short dark, a weaker second
## strike, then it fades (docs/brainstorm.md: the palette lights up for 2 or 3
## frames). Pairs of seconds since the strike and light.
const FLASH_STEPS: Array[Vector2] = [
	Vector2(0.0, 1.0), Vector2(0.08, 0.0), Vector2(0.16, 0.6), Vector2(0.24, 0.3), Vector2(0.4, 0.0),
]
## Seconds per letter of what a visitor says: the door spells it at this pace,
## and a departure waits for it (card #86).
const LETTER_TIME := 0.03
## Seconds the answer to the action that ended the patience stands once spelled,
## for the player to read it before the door says what became of them (cards #86
## and #113).
const READ_SECONDS := 1.5
## Seconds a departing visitor stays in view once what became of them is spelled,
## answered by the door (card #94) or out of patience (card #113): long enough to
## read it and watch them go.
const ANSWER_SECONDS := 3.0
## Where each way of going takes the figure by the end of the departure, in
## metres. The camera is on +z, through the door.
const GO_UP := Vector3(0.0, 0.45, 0.0)
const GO_ASIDE := Vector3(-0.9, 0.0, 0.0)
## The share of the departure spent before they start to move: first the line
## is read.
const MOVE_FROM := 0.35

## Shows the face at the window instead of the visitor at the door (card #98).
@export var at_window := false
## Whether this shows the other of two who knock together (card #196), beside the gap:
## RunRules.visitor_beside. They come and go at once, as the one at the window.
@export var beside := false

var breathing := true
var blinks_fast := false
var eyes_shine := false
var casts_shadow := true
## The lightning's light now, from 0 to 1.
var flash := 0.0

## Whoever went in has left the doorway, though the visit still holds the door.
var gone_in := false

var _visitor := &""
## The visitor whose patience an action ended stays in view for
## departure_seconds; the door catches up with the core after that (#74, #86).
var _leaving := false
var _leaving_left := 0.0
var _leaving_total := 0.0
# The share of this departure before they move: MOVE_FROM, or their answer read.
var _moves_from := MOVE_FROM
var _going := Vector3.ZERO
# Where the figure stands at rest, set for each portrait's height.
var _figure_rest := Vector3.ZERO
var _shadow_rest := Vector3.ZERO
var _since_strike := INF
var _breath_time := 0.0
var _until_blink := 0.0
var _blink_left := 0.0
var _rng := RandomNumberGenerator.new()

@onready var _figure: MeshInstance3D = $Figure
@onready var _shadow: MeshInstance3D = $Shadow
@onready var _figure_material: ShaderMaterial = _figure.material_override
@onready var _shadow_material: ShaderMaterial = _shadow.material_override
# Keeps the red of what is lit behind them, the refuge's fire, off their face
# (card #97).
@onready var _cover: MeshInstance3D = WorldView.cover_accent(_figure)
@onready var _cover_material: ShaderMaterial = _cover.material_override
@onready var _backdrop_material: ShaderMaterial = ($Backdrop as MeshInstance3D).material_override


## How far the visitor going has moved from where they stood (card #94).
func leave_offset() -> Vector3:
	if not _leaving or _leaving_total <= 0.0:
		return Vector3.ZERO
	return _going * smoothstep(_moves_from, 1.0, 1.0 - _leaving_left / _leaving_total)


func _ready() -> void:
	_rng.randomize()
	_figure_rest = _figure.position
	_shadow_rest = _shadow.position
	# The roof's lens over the door sees only the visitor's render layer (5,
	# game/carriage/carriage.gd): the face at the window is not theirs to see, and from up
	# there the one beside would float over the head of the one at the gap (card #196).
	if at_window or beside:
		for mesh: MeshInstance3D in [$Backdrop, _shadow, _figure]:
			mesh.layers &= ~VISITOR_LAYER
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	# Nobody yet: _refresh only shows a portrait when the visitor changes, and
	# with the door empty from the start it would not, leaving the scene's
	# empty quad on screen.
	_show(null)
	_refresh()
	_apply()


func _process(delta: float) -> void:
	if breathing:
		_breath_time += delta
	if _blink_left > 0.0:
		_blink_left -= delta
	else:
		_until_blink -= delta
		if _until_blink <= 0.0:
			_blink_left = BLINK_TIME
			_until_blink = _next_blink_gap()
	_since_strike += delta
	flash = flash_at(_since_strike)
	if _leaving:
		_leaving_left -= delta
		if _leaving_left <= 0.0:
			_leaving = false
			_refresh(true)
	_apply()


## Whoever is going in is no longer at the door, though the visit still holds it
## for its line to be read. Called when nobody sees it (card #215).
func leave_the_doorway() -> void:
	if not _leaving:
		return
	_show(null)
	gone_in = true
	eyes_shine = false


## Whether the eyes catch the lantern now, from where the visitor stood at the
## door: they shine, are not in a blink, and the visitor has not walked off.
func eyes_glint() -> bool:
	return eyes_shine and _blink_left <= 0.0 and leave_offset() == Vector3.ZERO


## The lightning's light `seconds` after the strike.
static func flash_at(seconds: float) -> float:
	if seconds < 0.0 or seconds >= FLASH_STEPS[-1].x:
		return 0.0
	for i: int in range(FLASH_STEPS.size() - 1, -1, -1):
		if seconds >= FLASH_STEPS[i].x:
			return FLASH_STEPS[i].y
	return 0.0


# After a visitor sent away is gone, `gone` lets the door move on to whoever
# comes next instead of holding that same departure again.
func _refresh(gone := false) -> void:
	if _leaving:
		return
	var rules := Game.rules
	var visitor := &""
	if rules != null:
		visitor = rules.face_at_window() if at_window else rules.visitor_beside() if beside else rules.visitor_at_door()
	var def: VisitorDef = Game.content.visitor(visitor) if visitor != &"" else null
	if visitor != _visitor and not gone and not at_window and not beside and departure_seconds(rules, _visitor) > 0.0:
		_go(rules)
		return
	if visitor != _visitor:
		_visitor = visitor
		_show(def.portrait if def != null else null)
	var seen: Array[StringName] = []
	if def != null:
		seen = rules.seen_tells(visitor)
	breathing = not seen.has(NO_BREATH)
	_blink_fast(seen.has(BLINK_RHYTHM))
	eyes_shine = seen.has(EYE_SHINE) and not at_window and not beside and rules.investigated_this_encounter(visitor, LANTERN)
	# The shadow is told of the one at the gap alone.
	casts_shadow = not beside and not seen.has(NO_SHADOW)
	_apply()


## How long this visitor, just gone from the door, stays in view; 0 for one
## still there. Their answer to the option that spent their last patience is
## spelled and read first (cards #74 and #86), and then what became of them
## (farewell_key, card #113). The door plaque and the cabin ask it too, so no
## choice answers whoever comes next before the player has seen this one go.
static func departure_seconds(rules: RunRules, visitor_id: StringName) -> float:
	if rules == null or visitor_id == &"":
		return 0.0
	var answer := answer_seconds(rules, visitor_id)
	# Who went with the oil only says their own line (parting_text).
	var said := parting_text(rules, visitor_id) if answer <= 0.0 else ""
	var text: String = said if said != "" else String(TranslationServer.translate(farewell_key(rules, visitor_id)))
	if text == "":
		return 0.0
	return answer + ANSWER_SECONDS + LETTER_TIME * text.length()


## How long the answer to the option that spent the last patience stands before
## the plaque says what became of the visitor (card #113); 0 for one who went
## with no answer to it.
static func answer_seconds(rules: RunRules, visitor_id: StringName) -> float:
	if rules == null or rules.action_that_sent_away(visitor_id) == &"":
		return 0.0
	var said := parting_text(rules, visitor_id)
	return READ_SECONDS + LETTER_TIME * said.length() if said != "" else 0.0


## What this visitor said as they went, when an option of the dialogue sent
## them (card #89): its next line whole, every page translated and joined, since
## there is no click left to page through a departure; "" when none did, or the
## option has no line. The door spells it, and the departure waits for it to be
## read. Pages are whole sentences, so joining them builds no phrase by pieces
## (docs/arquitetura.md, section 10).
static func parting_text(rules: RunRules, visitor_id: StringName) -> String:
	var option := Game.content.choice(rules.choice_that_sent_away(visitor_id)) if rules != null else null
	if option == null or option.next == null:
		return ""
	var pages := PackedStringArray()
	for key: String in rules.pages_of(option.next, visitor_id):
		pages.append(TranslationServer.translate(key))
	return " ".join(pages)


## What the door shows of how this visitor's encounter ended (card #94), as a
## translation key: who went in, who climbed, the line of who was held, the
## knocks that stop, and since card #113 who ran out of patience and left and who
## forced the door, apart from who was ignored or let in. "" while they knock,
## or for one the run never saw.
static func farewell_key(rules: RunRules, visitor_id: StringName) -> String:
	var end := rules.encounter_end(visitor_id) if rules != null else &""
	if end == FactTypes.DOOR_FORCED:
		return "ui.door.forced_in"
	if RunRules.WENT_IN.has(end):
		return "ui.door.went_in"
	if end == FactTypes.VISITOR_CLIMBED:
		return "ui.door.climbed"
	if end == FactTypes.DOOR_HELD:
		var def := Game.content.visitor(visitor_id)
		return def.held_line_key if def != null else ""
	# A visitor only leaves on their own when the patience ends (RunRules).
	if end == FactTypes.VISITOR_LEFT:
		return "ui.door.lost_patience"
	if end == FactTypes.VISITOR_IGNORED:
		return "ui.door.knocks_stop"
	# Who went with the oil says their own line as they go (parting_text); this
	# is only for one whose gift has none.
	if RunRules.SENT_OFF.has(end):
		return "ui.door.knocks_stop"
	return ""


# An action ended the patience: the core recorded what it showed as the visitor
# went, so their portrait holds with the tells now seen before the door shows
# whoever comes next. The encounter's queries
# stop at the door, so the shine keeps the lantern raised before, or comes with
# the lantern that sent them away.
func _go(rules: RunRules) -> void:
	_leaving = true
	_leaving_left = departure_seconds(rules, _visitor)
	_leaving_total = _leaving_left
	_moves_from = maxf(MOVE_FROM, answer_seconds(rules, _visitor) / _leaving_total)
	var end := rules.encounter_end(_visitor)
	if RunRules.WENT_IN.has(end):
		_going = Vector3.ZERO
	elif end == FactTypes.VISITOR_CLIMBED:
		_going = GO_UP
	else:
		_going = GO_ASIDE
	var seen := rules.seen_tells(_visitor)
	breathing = not seen.has(NO_BREATH)
	_blink_fast(seen.has(BLINK_RHYTHM))
	eyes_shine = seen.has(EYE_SHINE) and (eyes_shine or rules.action_that_sent_away(_visitor) == LANTERN)
	casts_shadow = not seen.has(NO_SHADOW)
	_apply()


# Only the visitor shown, not one going: the core saw them by the lightning or
# not, and whether it shows their shadow is the core's (_refresh).
func _on_fact(fact: Fact) -> void:
	if fact.type != FactTypes.LIGHTNING_STRUCK:
		return
	# The facts of a step come before its state_changed: whoever came in the
	# same step as the lightning (a knock, the face at the window, which the core
	# takes first so the flash lights it) is shown before the flash is matched.
	_refresh()
	# The one beside is lit by the flash on the other: dark, they would read as the shadow.
	var lit := Game.rules.visitor_at_door() if beside else _visitor
	if not _leaving and _visitor != &"" and StringName(fact.args["visitor"]) == lit:
		_strike()


func _strike() -> void:
	_since_strike = 0.0
	flash = flash_at(0.0)


func _show(portrait: PortraitDef) -> void:
	gone_in = false
	# The game logs catalog errors and carries on, so a portrait the catalog
	# rejected can still knock: shown, it would break the scene halfway.
	if portrait != null:
		var problems := ContentDB.check_portrait(portrait)
		if not problems.is_empty():
			push_error("; ".join(problems))
			portrait = null
	_figure.visible = portrait != null
	_shadow.visible = portrait != null
	# With nobody there it would stand, in a lightning, before the road the player
	# watches (card #158).
	($Backdrop as MeshInstance3D).visible = portrait != null and not at_window and not beside
	_since_strike = INF
	flash = 0.0
	if portrait == null:
		return
	var size := portrait.texture.get_size()
	for material: ShaderMaterial in [_figure_material, _shadow_material]:
		material.set_shader_parameter(&"portrait", portrait.texture)
		material.set_shader_parameter(&"size", size)
		material.set_shader_parameter(&"headroom", HEADROOM)
	_cover_material.set_shader_parameter(&"cut_out", true)
	_cover_material.set_shader_parameter(&"cutout", portrait.texture)
	_cover_material.set_shader_parameter(&"size", size)
	_cover_material.set_shader_parameter(&"headroom", HEADROOM)
	_cover_material.set_shader_parameter(&"shoulders", portrait.shoulders)
	_figure_material.set_shader_parameter(&"eyes_closed", portrait.eyes_closed)
	_figure_material.set_shader_parameter(&"relief", portrait.normal_map)
	_figure_material.set_shader_parameter(&"eye_rect", Vector4(
		portrait.eye_rect.position.x, portrait.eye_rect.position.y, portrait.eye_rect.size.x, portrait.eye_rect.size.y
	))
	var eyes := portrait.eye_points
	_figure_material.set_shader_parameter(&"eye_points", Vector4(eyes[0].x, eyes[0].y, eyes[1].x, eyes[1].y))
	_figure_material.set_shader_parameter(&"shoulders", portrait.shoulders)
	# The quads grow from the waist, at this node's origin, so every portrait
	# stands at the same height whatever its width. The gravedigger's is cut lower,
	# at her shovel, and taller to make up for it (tools/art_pipeline/moldes.toml).
	var quad_size := Vector2(size.x, size.y + HEADROOM) * PIXEL_SIZE
	for mesh_instance: MeshInstance3D in [_figure, _shadow]:
		(mesh_instance.mesh as QuadMesh).size = quad_size
	_figure_rest.y = quad_size.y / 2.0
	_shadow_rest.y = quad_size.y / 2.0
	# A new visitor starts at their own point of the breath and the blink.
	_breath_time = _rng.randf() * BREATH_PERIOD
	_until_blink = _next_blink_gap()
	_blink_left = 0.0


func _apply() -> void:
	var going := leave_offset()
	_figure.position = _figure_rest + going
	_shadow.position = _shadow_rest + going
	var rise := BREATH_RISE * (0.5 - 0.5 * cos(TAU * _breath_time / BREATH_PERIOD)) if breathing else 0.0
	_figure_material.set_shader_parameter(&"rise", rise)
	_cover_material.set_shader_parameter(&"rise", rise)
	_figure_material.set_shader_parameter(&"eyes_shut", 1.0 if _blink_left > 0.0 else 0.0)
	_figure_material.set_shader_parameter(&"shine", 1.0 if eyes_shine else 0.0)
	_figure_material.set_shader_parameter(&"flash", flash)
	_shadow_material.set_shader_parameter(&"strength", flash if casts_shadow else 0.0)
	_backdrop_material.set_shader_parameter(&"flash", flash)


# The fast rhythm shows at once: the slow gap left would outlast a departure
# (review of #86, finding 1).
func _blink_fast(fast: bool) -> void:
	var was_fast := blinks_fast
	blinks_fast = fast
	if blinks_fast and not was_fast:
		_until_blink = minf(_until_blink, _next_blink_gap())


func _next_blink_gap() -> float:
	var gap := FAST_BLINK_GAP if blinks_fast else BLINK_GAP
	return _rng.randf_range(gap.x, gap.y)
