# What is heard on the road (card #96; docs/brainstorm.md, "O que o jogador fica
# sabendo"): a scream when someone falls from the step, as a caption low in the
# middle of the screen, above every plaque and the map, since the scream reaches
# the cabin whatever the player looks at. It shows only what the fact says
# happened (visitor_fell), and not who: the player hears a scream, not a name.
# Since card #98 it also carries what an ignored visitor says through the glass
# once they see the player at the uncovered window (visitor_at_window): the
# line they say when held off (VisitorDef.held_line_key), as the brainstorm has
# it ("reage como na cena do Segurar"). Their face is there to see who it is.
# Since card #49 it also says the crowd closed in when the Feira's siege begins
# (siege_began): the hands on the walls are heard from anywhere in the cabin.
# Since card #99 it says the noise a stowaway makes (stowaway_heard), and never
# who: that somebody climbed (stowaway_climbed) shows nowhere.
# Since card #160 it says whom the Apresentador took, once the light is back
# (game/ui/point_out.gd tells it when): without it the dark read as the player's
# own end.
# Since card #211 it says the wind dragged a paper in at a stop: with the player
# away from the window, or playing without sound, nothing told that it came.
# Since card #199 it says fingers tap on a window's frame, and which one: who plays
# without sound would not know to look (game/scares/scares.gd).
# Since card #162 it says what the one who keeps watch answers and tells of the road
# (lookout_asked, lookout_told). It takes the place of an aside of the bench and is
# read over the map too, since it is there that the player does not look; it waits
# for a caption already on, and gives way for good to a knock, the capture and the
# other dangers that silence an aside: told after them it would be old. Setting off,
# the map and the paper silence an aside, and not this.
# Since card #179 it carries the last line of the show, as the player reads it aloud at the
# theater.
# Left out on purpose: an impostor who lets go (visitor_fled) shows nothing,
# since noticing the silence is the clue, and the sound itself
# (game/sound/game_sounds.gd); the caption stays for who plays without sound.
class_name JourneyCaption
extends Label

const SCREAM_KEY := "ui.journey.scream"
const TAKEN_KEY := "ui.journey.taken"
const SIEGE_KEY := "ui.journey.siege"
const PAPER_KEY := "ui.journey.paper"
const SHOW_HOLDS_KEY := "ui.journey.show_holds"
const LAST_LINE_KEY := "ui.journey.last_line"
const HELD_KEY := "ui.map.piece_holds"
const ARM_LEFT_KEY := "ui.journey.arm_left"
const ARM_RIGHT_KEY := "ui.journey.arm_right"
const ROOF_KEY := "ui.journey.roof"
const HATCH_KEY := "ui.journey.hatch"
const CALL_KEY := "ui.journey.call"
const TAPS_LEFT_KEY := "ui.journey.taps_left"
const TAPS_RIGHT_KEY := "ui.journey.taps_right"
const NOISE_KEYS: Dictionary[StringName, String] = {
	RunState.NOISE_STEPS: "ui.journey.noise_steps",
	RunState.NOISE_LEAN: "ui.journey.noise_lean",
	RunState.NOISE_BREATH: "ui.journey.noise_breath",
}
## Seconds the caption stays whole, then how long it takes to fade.
const SHOWN_SECONDS := 3.0
const FADE_SECONDS := 1.0
# Its box from its anchor: the middle of the bottom, or the upper right corner.
const LOW := Rect2(-120.0, -44.0, 240.0, 16.0)
const OVER_MAP := Rect2(-346.0, 3.0, 340.0, 16.0)
# From the lower right corner: between the door's choices and "[R] Levantar",
# right of its opening. Low in the middle it fell on the visitor's lines.
const BY_THE_DOOR := Rect2(-142.0, -68.0, 132.0, 38.0)

## The door's screen (game/door/door.gd), whose words the caption steps aside for.
@export var door: Control
## The view of the stop, which tells of what the wind brings.
@export var view: StopView

var _left := 0.0
var _map_open := false
var _was_at_the_door := false
# What was heard while another caption showed, to read once it fades: a fall on
# the road into the siege comes in the same step as the crowd.
var _waiting: Array[String] = []

# One aside per rider per run. A quiet road is a chance, never a queue:
# the first sign of trouble gives the space back to the road immediately.
const BENCH_DELAY := 1.8
var _bench_delay := 0.0
var _bench_voice: VisitorVoice
var _speaking := false
# Whether what the bench says now is about the road, and what it has still to say of
# it, with the run it is from.
var _of_the_road := false
var _untold: Array = []
# The run in which the Apresentador waits, with every caption held until he has gone.
var _held_in: RunRules
var _heard: Array[StringName] = []
var _run: RunRules


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	Game.fact_recorded.connect(_on_fact)
	if view != null:
		view.find_blew_in.connect(_on_find_blew_in)


func _process(delta: float) -> void:
	# The door's screen comes and goes with the post, the visitor and the map.
	if _at_the_door() != _was_at_the_door:
		_was_at_the_door = not _was_at_the_door
		_place()
	wear(delta)


## Lets this much time pass for the caption: the test drives it by hand.
func wear(seconds: float) -> void:
	if _bench_delay > 0.0:
		_bench_delay -= seconds
		if _bench_delay <= 0.0:
			_try_aside()
			return
	if not visible:
		# Left behind by a word that was silenced instead of ending.
		if not _waiting.is_empty() and not _held():
			_show(_waiting.pop_front())
		return
	_left -= seconds
	if _left <= 0.0:
		_speaking = false
		_of_the_road = false
		visible = false
		if not _waiting.is_empty():
			_show(_waiting.pop_front())
		elif not _untold.is_empty() and _still_watches(_untold[0]):
			_tell_of_the_road(_untold[0], _untold[1], _untold[2])
		return
	modulate.a = clampf(_left / FADE_SECONDS, 0.0, 1.0)


## With the map open the caption is read over it, in the dark above the sheet:
## low in the middle it fell on the drawing of the camp (card #137). With the
## door's words on the screen it is read beside them (review of #99).
func step_aside(map_open: bool) -> void:
	_map_open = map_open
	if map_open:
		_stop_chatter()
	_place()


## He waits to be pointed whom he takes, in a list where this one is read: what it
## was saying and what comes meanwhile are read once somebody went.
func wait_for_him() -> void:
	_stop_aside()
	if visible:
		visible = false
		_waiting.push_front(text)
	_held_in = Game.rules


## Says who went with the Apresentador, before anything else that waits to be read.
func tell_taken(visitor_id: StringName) -> void:
	_held_in = null
	var def := Game.content.visitor(visitor_id) if Game.content != null else null
	if def != null:
		visible = false
		_show(tr(TAKEN_KEY).format({"who": tr(def.name_key)}))


func _at_the_door() -> bool:
	return door != null and (door.get_node("%Plaque") as Control).is_visible_in_tree()


func _place() -> void:
	var by_the_door := not _map_open and _at_the_door()
	set_anchors_preset(PRESET_TOP_RIGHT if _map_open else PRESET_BOTTOM_RIGHT if by_the_door else PRESET_CENTER_BOTTOM)
	grow_vertical = GROW_DIRECTION_END if _map_open else GROW_DIRECTION_BEGIN
	var place := OVER_MAP if _map_open else BY_THE_DOOR if by_the_door else LOW
	offset_left = place.position.x
	offset_top = place.position.y
	offset_right = place.end.x
	offset_bottom = place.end.y


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.ARM_KEPT:
		_show(tr("graft.kept") % fact.args["amount"])
		return
	if fact.type == FactTypes.RUN_ENDED:
		_waiting.clear()
	if fact.type == FactTypes.ROAD_TAKEN:
		_stop_chatter()
		if _run != Game.rules:
			_run = Game.rules
			_heard.clear()
		if not visible:
			_bench_delay = BENCH_DELAY
	if fact.type == FactTypes.ROAD_TAKEN or fact.type == FactTypes.REFUGE_RETURNED:
		# What the wind brought stays at the stop the carriage left.
		_waiting.erase(PAPER_KEY)
		# Nor does the carriage stand still any more.
		_waiting.erase(HELD_KEY)
		if visible and text == HELD_KEY:
			_left = minf(_left, FADE_SECONDS)
	if fact.type == FactTypes.ROAD_TAKEN:
		return
	# Not the oil taken: nothing tells of it, and a word cut short would.
	if fact.type in [FactTypes.VISITOR_KNOCKED, FactTypes.REFUGE_RETURNED, FactTypes.RUN_ENDED,
			FactTypes.LANTERN_SNUFFED, FactTypes.VISITOR_FELL,
			FactTypes.SIEGE_BEGAN, FactTypes.STOWAWAY_HEARD, FactTypes.VISITOR_AT_WINDOW,
			FactTypes.RINGMASTER_REACHED]:
		_stop_aside()
	if fact.type == FactTypes.LOOKOUT_ASKED or fact.type == FactTypes.LOOKOUT_TOLD:
		var rider := Game.content.visitor(StringName(fact.args["visitor"])) if Game.content != null else null
		if rider != null:
			_tell_of_the_road(rider, _words_of(rider, StringName(fact.args.get("sight", ""))), Game.rules)
	if fact.type == FactTypes.PIECE_SET and StringName(fact.args["piece"]) == &"page":
		_stop_chatter()
		_show(LAST_LINE_KEY)
	if fact.type == FactTypes.VISITOR_FELL:
		_show(SCREAM_KEY)
	elif fact.type == FactTypes.SIEGE_BEGAN:
		_show(SIEGE_KEY)
	elif fact.type == FactTypes.STOWAWAY_HEARD:
		_show(NOISE_KEYS[StringName(fact.args["noise"])])
	elif fact.type == FactTypes.VISITOR_AT_WINDOW:
		var def := Game.content.visitor(StringName(fact.args["visitor"])) if Game.content != null else null
		if def != null and def.held_line_key != "":
			_show(def.held_line_key)


## A piece of the show still to be taken here holds the carriage (card #170).
## Pulled again and again, the rope says it once.
func tell_held() -> void:
	_say_once(HELD_KEY)


## With the three pieces at the theater the show holds it (card #179).
func tell_show_holds() -> void:
	_say_once(SHOW_HOLDS_KEY)


func _say_once(key: String) -> void:
	if (visible and text == key) or _waiting.has(key):
		return
	_stop_chatter()
	_show(key)


## Something comes in by the left window, or the right (card #201).
func tell_arm(left: bool) -> void:
	_stop_chatter()
	_show(ARM_LEFT_KEY if left else ARM_RIGHT_KEY)


## Someone walks along the roof (card #200).
func tell_roof() -> void:
	_stop_chatter()
	_show(ROOF_KEY)


## And forces the hatch: what to do about it is said, since nothing else teaches it.
func tell_hatch() -> void:
	_stop_chatter()
	_show(HATCH_KEY)


## Whoever was left at the door calls from outside (card #204), or whoever knocks there,
## to a player who does not answer (card #181).
func tell_call() -> void:
	_stop_chatter()
	_show(CALL_KEY)


## Fingers on the frame of the left window, or the right.
func tell_taps(left: bool) -> void:
	_stop_chatter()
	_show(TAPS_LEFT_KEY if left else TAPS_RIGHT_KEY)


func _on_find_blew_in(_at: Vector3) -> void:
	_stop_chatter()
	_show(PAPER_KEY)


func _try_aside() -> void:
	if _run == null or _run != Game.rules or visible or _map_open or _at_the_door():
		return
	if _run.visitor_at_door() != &"" or _run.siege_active() or _run.held_by() != &"":
		return
	# Even silence must not predict a knock. React only when it happens.
	for id: StringName in _run.travellers(VisitorInstance.INSIDE):
		var visitor := Game.content.visitor(id)
		if visitor == null or visitor.bench_line_key.is_empty() or _heard.has(id):
			continue
		_heard.append(id)
		_say(visitor, visitor.bench_line_key)
		return


func _say(visitor: VisitorDef, key: String) -> void:
	if _bench_voice == null:
		_bench_voice = VisitorVoice.new()
		_bench_voice.bus = &"Interior"
		add_child(_bench_voice)
	var words := tr(key)
	_bench_voice.say(words, visitor.voice, 0.048)
	_speaking = true
	_show("%s — %s" % [tr(visitor.name_key), words])
	_left = maxf(_left, words.length() * 0.06 + FADE_SECONDS)


static func _words_of(visitor: VisitorDef, sight: StringName) -> String:
	match sight:
		Lookout.NOBODY:
			return visitor.lookout_nobody_key
		Lookout.SOMEONE:
			return visitor.lookout_someone_key
		Lookout.NEAR:
			return visitor.lookout_near_key
	return visitor.lookout_answer_key


func _tell_of_the_road(visitor: VisitorDef, key: String, run: RunRules) -> void:
	_untold.clear()
	if run != Game.rules or key.is_empty():
		return
	# The newest word is the one that holds.
	_stop_aside()
	if visible:
		_untold = [visitor, key, run]
		return
	_say(visitor, key)
	_of_the_road = true


# Whoever was relieved with a word still to say keeps it.
func _still_watches(visitor: VisitorDef) -> bool:
	return Game.rules != null and Game.rules.lookout() == visitor.id


# Only what the bench says to pass the time.
func _stop_chatter() -> void:
	if not _of_the_road:
		var untold := _untold
		_stop_aside()
		_untold = untold


func _stop_aside() -> void:
	_bench_delay = 0.0
	_untold = []
	_of_the_road = false
	if _speaking:
		_bench_voice.hush()
		_speaking = false
		visible = false


func _held() -> bool:
	return _held_in != null and _held_in == Game.rules


func _show(key: String) -> void:
	if visible or _held():
		_waiting.append(key)
		return
	text = key
	_left = SHOWN_SECONDS + FADE_SECONDS
	modulate.a = 1.0
	visible = true
