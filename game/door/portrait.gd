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
# The lightning flashes once, when the core records the lightning action of
# this encounter, also when it is the action that sends the visitor away.
# Any action that spends the last patience holds the visitor in view while what
# it showed is seen (card #86, decided by Matheus on 18/12, the same for a
# human and an impostor): the tells it revealed, the answer spelled and read,
# the lightning's flash to its end (#74). Only then the door moves on. Breathing, the
# blinking rhythm and the flash are decoration (section 6): their own
# generator, never a rule.
#
# Left out on purpose: the tells the portrait does not carry (rain that does not
# wet, the voice ones), which come with the rain and the voice (#46); the
# visitor seen from above through the periscope, which for now only searches the
# stops (#55); the flash lighting the cabin through the gap.
extends Node3D

const NO_BREATH := &"tell.no_breath"
const BLINK_RHYTHM := &"tell.blink_rhythm"
const EYE_SHINE := &"tell.eye_shine"
const NO_SHADOW := &"tell.no_shadow_in_lightning"
const LANTERN := &"investigation.lantern"
const LIGHTNING := &"investigation.lightning"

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
## Seconds a departing visitor stays once their last words are spelled, for the
## player to read them and see what the last action showed (card #86).
const READ_SECONDS := 1.5

var breathing := true
var blinks_fast := false
var eyes_shine := false
var casts_shadow := true
## The lightning's light now, from 0 to 1.
var flash := 0.0

var _visitor := &""
## The visitor whose patience an action ended stays in view for
## departure_seconds; the door catches up with the core after that (#74, #86).
var _leaving := false
var _leaving_left := 0.0
var _struck := false
var _since_strike := INF
var _breath_time := 0.0
var _until_blink := 0.0
var _blink_left := 0.0
var _rng := RandomNumberGenerator.new()

@onready var _figure: MeshInstance3D = $Figure
@onready var _shadow: MeshInstance3D = $Shadow
@onready var _figure_material: ShaderMaterial = _figure.material_override
@onready var _shadow_material: ShaderMaterial = _shadow.material_override
@onready var _backdrop_material: ShaderMaterial = ($Backdrop as MeshInstance3D).material_override


func _ready() -> void:
	_rng.randomize()
	Game.state_changed.connect(_refresh)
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
	var visitor := rules.visitor_at_door() if rules != null else &""
	var def: VisitorDef = Game.content.visitor(visitor) if visitor != &"" else null
	var struck := def != null and rules.investigated_this_encounter(visitor, LIGHTNING)
	if visitor != _visitor and not gone and departure_seconds(rules, _visitor) > 0.0:
		_go(rules)
		return
	if visitor != _visitor:
		_visitor = visitor
		_show(def.portrait if def != null else null)
		# A lightning the next visitor took while the one before still
		# flashed strikes once the door shows them.
		if gone and struck:
			_strike()
	elif struck and not _struck:
		_strike()
	_struck = struck
	var seen: Array[StringName] = []
	if def != null:
		seen = rules.seen_tells(visitor)
	breathing = not seen.has(NO_BREATH)
	_blink_fast(seen.has(BLINK_RHYTHM))
	eyes_shine = seen.has(EYE_SHINE) and rules.investigated_this_encounter(visitor, LANTERN)
	casts_shadow = not seen.has(NO_SHADOW)
	_apply()


## Whether this visitor, just gone from the door, goes in a flash: the lightning
## ended their patience, so their portrait strikes as they go (card #74).
static func goes_in_a_flash(rules: RunRules, visitor_id: StringName) -> bool:
	return rules != null and visitor_id != &"" and rules.action_that_sent_away(visitor_id) == LIGHTNING


## How long this visitor, just gone from the door, stays in view: 0 unless an
## action spent their last patience. Then their answer to it is spelled and
## read, and a lightning flashes to its end (cards #74 and #86). The door plaque
## and the cabin ask it too, so no choice answers whoever comes next before the
## player has seen this one go.
static func departure_seconds(rules: RunRules, visitor_id: StringName) -> float:
	if rules == null or visitor_id == &"":
		return 0.0
	var action := rules.action_that_sent_away(visitor_id)
	if action == &"":
		return 0.0
	var seconds := READ_SECONDS
	var question := Game.content.question(rules.question_that_sent_away(visitor_id))
	if question != null:
		seconds += LETTER_TIME * TranslationServer.translate(question.answer_key).length()
	if action == LIGHTNING:
		seconds = maxf(seconds, FLASH_STEPS[-1].x)
	return seconds


# An action ended the patience: the core recorded what it showed as the visitor
# went, so their portrait holds with the tells now seen, and strikes for the
# lightning, before the door shows whoever comes next. The encounter's queries
# stop at the door, so the shine keeps the lantern raised before, or comes with
# the lantern that sent them away.
func _go(rules: RunRules) -> void:
	_leaving = true
	_leaving_left = departure_seconds(rules, _visitor)
	var seen := rules.seen_tells(_visitor)
	breathing = not seen.has(NO_BREATH)
	_blink_fast(seen.has(BLINK_RHYTHM))
	eyes_shine = seen.has(EYE_SHINE) and (eyes_shine or rules.action_that_sent_away(_visitor) == LANTERN)
	casts_shadow = not seen.has(NO_SHADOW)
	if goes_in_a_flash(rules, _visitor):
		_strike()
	_apply()


func _strike() -> void:
	_since_strike = 0.0
	flash = flash_at(0.0)


func _show(portrait: PortraitDef) -> void:
	# The game logs catalog errors and carries on, so a portrait the catalog
	# rejected can still knock: shown, it would break the scene halfway.
	if portrait != null:
		var problems := ContentDB.check_portrait(portrait)
		if not problems.is_empty():
			push_error("; ".join(problems))
			portrait = null
	_figure.visible = portrait != null
	_shadow.visible = portrait != null
	_since_strike = INF
	flash = 0.0
	if portrait == null:
		return
	var size := portrait.texture.get_size()
	for material: ShaderMaterial in [_figure_material, _shadow_material]:
		material.set_shader_parameter(&"portrait", portrait.texture)
		material.set_shader_parameter(&"size", size)
		material.set_shader_parameter(&"headroom", HEADROOM)
	_figure_material.set_shader_parameter(&"eyes_closed", portrait.eyes_closed)
	_figure_material.set_shader_parameter(&"relief", portrait.normal_map)
	_figure_material.set_shader_parameter(&"eye_rect", Vector4(
		portrait.eye_rect.position.x, portrait.eye_rect.position.y, portrait.eye_rect.size.x, portrait.eye_rect.size.y
	))
	var eyes := portrait.eye_points
	_figure_material.set_shader_parameter(&"eye_points", Vector4(eyes[0].x, eyes[0].y, eyes[1].x, eyes[1].y))
	_figure_material.set_shader_parameter(&"shoulders", portrait.shoulders)
	# The quads grow from the waist, at this node's origin, so every portrait
	# stands at the same height whatever its width.
	var quad_size := Vector2(size.x, size.y + HEADROOM) * PIXEL_SIZE
	for mesh_instance: MeshInstance3D in [_figure, _shadow]:
		(mesh_instance.mesh as QuadMesh).size = quad_size
		mesh_instance.position.y = quad_size.y / 2.0
	# A new visitor starts at their own point of the breath and the blink.
	_breath_time = _rng.randf() * BREATH_PERIOD
	_until_blink = _next_blink_gap()
	_blink_left = 0.0


func _apply() -> void:
	var rise := BREATH_RISE * (0.5 - 0.5 * cos(TAU * _breath_time / BREATH_PERIOD)) if breathing else 0.0
	_figure_material.set_shader_parameter(&"rise", rise)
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
