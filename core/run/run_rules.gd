# The rules of one run (docs/arquitetura.md, sections 2 to 4). The screen hands
# over commands; this checks them against the RunState, records the facts and
# fires the consequence rules at their checkpoints, then tells the screen by
# signal. It never touches a Node, input or the global random generator, so the
# tests and the simulator run it without the game.
class_name RunRules
extends RefCounted

## A fact was added to the log.
signal fact_recorded(fact: Fact)
## A command changed the state; the screen asks again what the player perceives.
signal state_changed

## How a visitor at the door bears the investigation, from the patience spent
## (BalanceDef thresholds). The player reads the patience only through this:
## the number itself is never shown (card #45, decided on 15/12).
const MOOD_CALM := &"calm"
const MOOD_UNEASY := &"uneasy"
const MOOD_IMPATIENT := &"impatient"
const MOOD_AT_LIMIT := &"at_limit"

const LANTERN := &"investigation.lantern"
## The visitor at the door is in view from the door's post once the gap is open
## (card #44): what the lightning needs to show their shadow (card #90).
const DOOR_GAP := &"investigation.door_gap"

## What is on the hook's rope with the find (cards #56 and #214), which the player
## reads on the rope: debris keeps it still, something alive tugs at it.
const SNAG := &"snag"
const ALIVE := &"alive"

## The pieces of the show in the order they go to the stage (card #179): the mask is put
## on, the last line read, and only then is there a rope to pull.
const STAGE_ORDER: Array[StringName] = [&"mask", &"page", &"rope"]

## How the lantern's flame burns (card #57): what the screen asks instead of
## the oil (docs/arquitetura.md, section 2).
const FLAME_FULL := &"full"
const FLAME_LOW := &"low"
const FLAME_DYING := &"dying"
const FLAME_OUT := &"out"

## What the impostor who does not know says at the fire (card #196), the same for
## whoever it is: as they notice, and before the last departure.
const NOTICES_KEYS: Array[String] = ["line.unaware.cold", "line.unaware.breath"]
const ASKS_KEY := "line.unaware.asks"
## What each of the two who knock together says of the other (card #196), before the mania.
const ACCUSES_KEY := "line.pair.accuses"

## The facts that end an encounter at the door (encounter_end).
const ENCOUNTER_ENDS: Array[StringName] = [
	FactTypes.DOOR_OPENED, FactTypes.VISITOR_CLIMBED, FactTypes.DOOR_HELD,
	FactTypes.VISITOR_IGNORED, FactTypes.VISITOR_LEFT, FactTypes.DOOR_FORCED,
	FactTypes.OIL_GIVEN, FactTypes.ITEM_GIVEN, FactTypes.LEFT_OUT,
]

## The ends of an encounter that put the visitor inside the carriage: the
## door, the portrait and the cabin all show them going in (card #94).
const WENT_IN: Array[StringName] = [FactTypes.DOOR_OPENED, FactTypes.DOOR_FORCED]

## The facts of a visitor turned away from the door: held, ignored or gone out
## of patience. They knock again only in a later expedition (card #94), and
## only they may follow the hook's rope.
const TURNED_AWAY: Array[StringName] = [
	FactTypes.DOOR_HELD, FactTypes.VISITOR_IGNORED, FactTypes.VISITOR_LEFT,
	FactTypes.VISITOR_ABANDONED, FactTypes.LEFT_OUT,
]

## The facts that say someone was at the door (card #134): a knock, or an answer.
## Not VISITOR_ABANDONED: the siege's crowd never got there.
const CAME_TO_THE_DOOR: Array[StringName] = [
	FactTypes.VISITOR_KNOCKED, FactTypes.DOOR_OPENED, FactTypes.DOOR_FORCED, FactTypes.VISITOR_CLIMBED,
	FactTypes.DOOR_HELD, FactTypes.VISITOR_IGNORED, FactTypes.VISITOR_LEFT, FactTypes.OIL_GIVEN, FactTypes.ITEM_GIVEN,
	FactTypes.LEFT_OUT,
]

## The facts that say somebody in here answered a visitor outside (card #196): whoever
## has one was not left at a silent door.
const ANSWERED: Array[StringName] = [
	FactTypes.INVESTIGATED, FactTypes.QUESTION_ASKED, FactTypes.DOOR_HELD, FactTypes.VISITOR_LEFT,
	FactTypes.LEFT_OUT,
]

## Who went off with oil (card #89) was not refused, so no rope brings them,
## but they too knock again only in a later expedition.
const SENT_OFF: Array[StringName] = [FactTypes.OIL_GIVEN, FactTypes.ITEM_GIVEN]

## What an investigation records after its investigated fact, before the
## visitor may leave: walking back from the leaving, these are skipped to
## reach the action (card #74; the questions of #79 added two).
const RECORDED_AFTER_INVESTIGATED: Array[StringName] = [
	FactTypes.QUESTION_ASKED, FactTypes.OPENED_UP, FactTypes.TELL_SEEN,
]

var state: RunState
var _content: ContentDB
## Rebuilt from the save's facts. No second mutable copy of the debt on disk.
var hunger: Fact
var graft: StringName
var _crossing := 0
var _eye_used := false
var eye_inward := false
# Time changed what the player perceives during the command being applied (a
# lightning fell, the visitor at the door sighed, turned another mood or left),
# so the screens repaint (submit).
var _perceived := false


func _init(content: ContentDB, run_state: RunState) -> void:
	_content = content
	state = run_state
	for fact: Fact in state.facts.entries():
		match fact.type:
			FactTypes.GRAFT_CHOSEN:
				graft = StringName(fact.args["token"])
			FactTypes.ROAD_TAKEN:
				_crossing += 1
				_eye_used = false
			FactTypes.EYE_WATCHED:
				_eye_used = true
				eye_inward = fact.args["gaze"] == "inside"
	if state.region == &"" and not run_ended():
		for fact: Fact in _facts_since(FactTypes.CARRIAGE_ATE):
			if fact.type == FactTypes.HUNGER_DUE:
				hunger = fact
				break
	_draw_tells_saved_before_them()
	for region_id: StringName in state.regions:
		_draw_world(region_id)
	_count_oil_saved_before_it()
	# A new run, and one saved before the weather (save version 5), have none yet.
	if state.weather == &"":
		_draw_weather()
	# The one beside is never alone at the door: the other may be gone from the catalog.
	if visitor_at_door() == &"" and visitor_beside() != &"":
		state.visitors[visitor_beside()].place = VisitorInstance.OUTSIDE
	# Saved with another number of teeth: down for good only by the last one, which has to
	# be won here, or the winch would find nothing more to wind and the run no end.
	if _content.balance() != null and state.curtain > 0:
		var teeth := _content.balance().curtain_teeth
		state.curtain = teeth if curtain_fell() else mini(state.curtain, teeth - 1)
	# Saved with one the catalog no longer has.
	if lookout() != &"" and not travellers(VisitorInstance.INSIDE).has(lookout()):
		_dismiss_lookout()


## A new run: at the refuge, which is a safe zone, with every visitor out in the
## world until a road brings them (card #94). The first road does, the prologue's
## knock (docs/prototipo.md, card #134), unless it ends in the siege, which
## holds the door (_besiege). The nature is drawn from the
## visitors generator and an impostor's tells from the tells one.
static func start(content: ContentDB, run_seed: int) -> RunRules:
	var run_state := RunState.new(run_seed)
	var rng := run_state.rngs.get_rng(RunRngs.VISITORS)
	var tells_rng := run_state.rngs.get_rng(RunRngs.TELLS)
	# Drawn in id order, so the result does not depend on the order the catalog
	# found the files in.
	for def: VisitorDef in content.visitors():
		var nature := nature_for(rng.randf(), def.impostor_chance)
		var visitor := VisitorInstance.new(def.id, nature, VisitorInstance.AWAY)
		# Drawn for humans too and thrown away, so the tells generator moves the
		# same whatever the natures came out (section 6).
		var tells := draw_tells(content.balance(), tells_rng)
		if nature == VisitorInstance.IMPOSTOR:
			visitor.tells = tells
		run_state.visitors[def.id] = visitor
	return RunRules.new(content, run_state)


## Guarantee N clues before adding weather and branch-specific replies.
static func draw_tells(balance: BalanceDef, rng: RandomNumberGenerator) -> Array[StringName]:
	if balance == null:
		return []
	var slots := balance.guaranteed_slots()
	var sought: Array[StringName] = []
	for key: StringName in _sorted(slots.keys()):
		var variants := _sorted(slots[key])
		sought.append(variants[0] if variants.size() == 1 else variants[rng.randi_range(0, variants.size() - 1)])
	var lucky := balance.impostor_tells.filter(func(tell: TellDef) -> bool: return tell != null and not tell.counts_for_minimum())
	var drawn := _draw_some(_sorted(sought), balance.impostor_min_tells, rng)
	drawn.append_array(_draw_some(ids_of(lucky), 0, rng))
	return drawn


# From `least` to all of the pool, each at most once, in the order drawn. A
# partial Fisher-Yates with the run's generator: Array.shuffle would use the
# global one, which no save or simulator can replay. The pool comes sorted, so
# the draw does not depend on the order in the .tres.
static func _draw_some(pool: Array[StringName], least: int, rng: RandomNumberGenerator) -> Array[StringName]:
	var size := rng.randi_range(mini(least, pool.size()), pool.size())
	for i: int in size:
		var j := rng.randi_range(i, pool.size() - 1)
		var picked := pool[j]
		pool[j] = pool[i]
		pool[i] = picked
	return pool.slice(0, size)


## The weather for a roll in [0, 1], by the chances of the balance: dry, then
## rain, and a storm for the rest. Dry with no balance.
static func weather_for(roll: float, balance: BalanceDef) -> StringName:
	if balance == null or chance_holds(roll, balance.dry_chance):
		return RunState.WEATHER_DRY
	if chance_holds(roll, balance.dry_chance + balance.rain_chance):
		return RunState.WEATHER_RAIN
	return RunState.WEATHER_STORM


## The nature for a roll in [0, 1]. randf() can return 1.0, so the top of the
## range is excluded by hand: a chance of 1.0 is always an impostor.
static func nature_for(roll: float, impostor_chance: float) -> StringName:
	if chance_holds(roll, impostor_chance):
		return VisitorInstance.IMPOSTOR
	return VisitorInstance.HUMAN


## Applies the command and returns true, or returns false and changes nothing
## when the command does not fit the state (a visitor who is not at the door).
func submit(command: Command) -> bool:
	# An ended run is only read (card #50): not even the time passes in it.
	if run_ended() or (ringmaster_waits() and not _taken_while_he_waits(command)):
		return false
	var applied := false
	_perceived = false
	if command is ChooseGraft:
		var token := (command as ChooseGraft).token
		if not can_graft() or not ChooseGraft.OPTIONS.has(token):
			return false
		graft = token
		_record(FactTypes.GRAFT_CHOSEN, {"token": token})
		applied = true
	elif command is FeedCarriage:
		applied = _feed(command as FeedCarriage)
	elif not state.incoming.is_empty():
		if not command is DropCargo:
			return false
		var slot := (command as DropCargo).slot
		if slot < -1 or slot >= state.cargo.size():
			return false
		if slot >= 0:
			state.cargo[slot] = state.incoming
		state.incoming = {}
		applied = true
	elif command is DropCargo:
		return false
	elif command is OpenDoor:
		applied = _answer_door((command as OpenDoor).visitor_id, FactTypes.DOOR_OPENED, VisitorInstance.INSIDE)
	elif command is LetClimb:
		applied = _answer_door((command as LetClimb).visitor_id, FactTypes.VISITOR_CLIMBED, VisitorInstance.ON_STEP)
	elif command is HoldDoor:
		applied = _hold_door((command as HoldDoor).visitor_id, (command as HoldDoor).presses)
	elif command is IgnoreVisitor:
		applied = _ignore((command as IgnoreVisitor).visitor_id)
	elif command is Investigate:
		applied = _investigate((command as Investigate).visitor_id, (command as Investigate).action_id)
	elif command is Choose:
		applied = _choose((command as Choose).visitor_id, (command as Choose).choice_id)
	elif command is StartNextDay:
		applied = _start_next_day()
	elif command is ReturnToRefuge:
		applied = _return_to_refuge()
	elif command is EnterRegion:
		applied = _enter_region((command as EnterRegion).region_id)
	elif command is TravelRoad:
		applied = _travel((command as TravelRoad).road_id)
	elif command is HearRumor:
		applied = _hear_rumor((command as HearRumor).rumor_id)
	elif command is SearchStop:
		applied = _search_stop((command as SearchStop).action_id)
	elif command is PullHook:
		applied = _pull_hook((command as PullHook).find_id, (command as PullHook).quality)
	elif command is WindIn:
		applied = _wind_in()
	elif command is YankRope:
		applied = _yank_rope()
	elif command is RattleWinch:
		applied = _rattle_winch((command as RattleWinch).steps)
	elif command is ReleaseHook:
		applied = _let_go()
	elif command is PassTime:
		applied = _pass_time((command as PassTime).steps)
	elif command is EnterPost:
		applied = _enter_post((command as EnterPost).post)
	elif command is LeavePost:
		applied = _leave_post()
	elif command is CoverWindow:
		applied = _cover_window(true, (command as CoverWindow).left)
	elif command is UncoverWindow:
		applied = _cover_window(false, (command as UncoverWindow).left)
	elif command is LightLantern:
		applied = _light_lantern()
	elif command is PutOutLantern:
		applied = _put_out_lantern()
	elif command is WatchRoad:
		applied = _watch_road()
	elif command is StopWatchingRoad:
		applied = _stop_watching_road()
	elif command is PointOut:
		applied = _point_out((command as PointOut).visitor_id)
	elif command is AskLookout:
		applied = _ask_lookout((command as AskLookout).visitor_id)
	elif command is DismissLookout:
		applied = _dismiss_lookout()
	elif command is TakeLanternDown:
		applied = _take_lantern_down()
	elif command is CallFromCrowd:
		applied = _call_from_crowd((command as CallFromCrowd).visitor_id)
	elif command is CallStowaway:
		applied = _call_stowaway((command as CallStowaway).visitor_id)
	elif command is ChooseTraveller:
		applied = _choose_traveller((command as ChooseTraveller).visitor_id, (command as ChooseTraveller).place)
	elif command is TurnTo:
		applied = _turn_to((command as TurnTo).visitor_id)
	elif command is DecideNight:
		applied = _decide_night((command as DecideNight).visitor_id, (command as DecideNight).choice)
	elif command is SetPiece:
		applied = _set_piece((command as SetPiece).piece)
	elif command is LowerCurtain:
		applied = _lower_curtain((command as LowerCurtain).teeth)
	elif command is SpendLastNight:
		applied = _spend_last_night()
	else:
		push_error("RunRules has no rule for command %s" % command)
	_drop_the_look()
	# Time passes ten times a second, and every screen repaints on
	# state_changed (the door rebuilds its plaques). The cards that make time
	# perceivable (patience, weather, oil) tell the screens when what the
	# player perceives changes: a lightning does (card #90), and so does a sigh,
	# a new mood, a visitor the time sent away (card #91), a knock (card #94) or
	# a flame that burned lower (card #92).
	# The winch's noise comes as often, and only his claps tell of it (card #214); so do
	# the teeth of the curtain, which its view follows by itself (card #179).
	if applied and (_perceived or not (command is PassTime or command is RattleWinch or command is LowerCurtain)):
		state_changed.emit()
	return applied


# While the Apresentador waits at the carriage (card #160). The last two only stop
# what the player was at: the screen sends them to put it away.
static func _taken_while_he_waits(command: Command) -> bool:
	return command is PassTime or command is PointOut or command is LeavePost or command is StopWatchingRoad


## The visitor knocking now, or &"" when nobody is: the first one outside in id
## order. Since the knocks come from the roads (card #94) only one knocks at a
## time; a run saved before them may still have several, who take their turn.
func visitor_at_door() -> StringName:
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.OUTSIDE:
			return def.id
	return &""


## Who knocks along with the one at the door (card #196), or &"" with only one. What the
## player sees beside the gap and may turn to (TurnTo).
func visitor_beside() -> StringName:
	for id: StringName in state.visitors:
		# A run saved with one the catalog no longer has: nobody the screen can show.
		if state.visitors[id].place == VisitorInstance.BESIDE and _content.visitor(id) != null:
			return id
	return &""


## The presses the player needs in the contest to keep this visitor out: 0 for
## one who does not force the door. The less patient, the harder they push.
func presses_to_hold(visitor_id: StringName) -> int:
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if def == null or balance == null or def.held_reaction != VisitorDef.HELD_FORCES:
		return 0
	var most := float(VisitorDef.MOST_PATIENCE)
	var temper := (most - clampf(def.patience, 1.0, most)) / (most - 1.0)
	var rate := lerpf(balance.hold_presses_per_second_least, balance.hold_presses_per_second_most, temper)
	return ceili(balance.hold_seconds * rate)


## Whether one more fits inside the carriage or on its step (card #94). Only
## the player's answer asks it: whoever forces the door is in all the same.
func has_room(place: StringName) -> bool:
	return travellers(place).size() < room(place)


## How many fit in this place: inside the carriage, or on its step; nobody
## anywhere else. The door's screen says it beside a choice out of room (card
## #103).
func room(place: StringName) -> int:
	var balance := _content.balance()
	if balance == null:
		return 0
	return balance.inside_room if place == VisitorInstance.INSIDE else balance.step_room if place == VisitorInstance.ON_STEP else 0


## Who travels in this place, inside or on the step, in id order: only who
## boarded at the door or was chosen at the fogueira (card #97) since the
## carriage was last at the refuge. Whoever came back stays there until the
## fogueira chooses them again. What the room counts, what a road may befall
## (card #96) and who the stop's view shows holding the step.
func travellers(place: StringName) -> Array[StringName]:
	var boarded := {}
	var since := _facts_since(FactTypes.REFUGE_RETURNED)
	# Oldest first, so the fogueira's last choice outweighs the ones before it.
	for i: int in range(since.size() - 1, -1, -1):
		var fact := since[i]
		if WENT_IN.has(fact.type) or fact.type == FactTypes.VISITOR_CLIMBED:
			boarded[fact.args.get("visitor")] = true
		elif fact.type == FactTypes.TRAVELLER_CHOSEN:
			boarded[fact.args.get("visitor")] = fact.args.get("place") != ChooseTraveller.STAYS
	var riding: Array[StringName] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == place and boarded.get(def.id, false):
			riding.append(def.id)
	return riding


## Who sits at the fogueira (card #97), in id order: at the refuge, everyone who
## went in at the door, inside or on the step, and was not lost since. Away
## from the refuge, nobody: the fire is the refuge's.
func at_fire() -> Array[StringName]:
	if state.region != &"":
		return []
	return _taken_in()


# Everyone who went in at the door and was not lost since, wherever the carriage is.
func _taken_in() -> Array[StringName]:
	var ids: Array[StringName] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and (visitor.place == VisitorInstance.INSIDE or visitor.place == VisitorInstance.ON_STEP):
			ids.append(def.id)
	return ids


## What one at the fogueira tells of somebody who may still knock (card #130;
## docs/brainstorm.md, "Rumores do refúgio"), as a translation key; "" with
## nobody to speak of. One rumor for each return to the refuge: whom it is about
## goes by the returns of the run, and whether it is about the mania or the sore
## point by the returns since they came in, never by the nature of who tells it.
## The first of each one is about the mania, so whoever comes in late still has a
## lie to tell. An impostor bends only the mania: if they never spoke of a sore
## point, hearing of one would prove a human.
## Nothing is drawn, so nothing is saved and asking again changes nothing.
func fire_rumor(teller: StringName) -> String:
	var seat := at_fire().find(teller)
	if seat < 0 or not _has_another_trip():
		return ""
	var coming: Array[VisitorDef] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.AWAY and def.has_rumors():
			coming.append(def)
	if coming.is_empty():
		return ""
	var returns := 0
	var returns_since_in := 0
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.REFUGE_RETURNED:
			returns += 1
			returns_since_in += 1
		elif (WENT_IN.has(fact.type) or fact.type == FactTypes.VISITOR_CLIMBED) and fact.args.get("visitor") == teller:
			returns_since_in = 0
	var about := coming[(maxi(0, returns - 1) + seat) % coming.size()]
	# The first return is odd. One let in at the refuge itself, which only an old
	# save has, waits with none, and starts with the mania all the same.
	if returns_since_in > 0 and returns_since_in % 2 == 0:
		return about.sore_rumor_key
	return about.lie_rumor_key if _harmful(state.visitors[teller]) else about.quirk_rumor_key


## What one at the fogueira says when talked to, in order, as translation keys. The one who
## does not know they are an impostor (card #196) begins to notice, and before the last
## departure asks the player to decide (who_asks): docs/run.md, section 8.
func fire_lines(visitor_id: StringName) -> Array[String]:
	var lines: Array[String] = []
	var def := _content.visitor(visitor_id)
	if def == null or not at_fire().has(visitor_id):
		return lines
	if _is_unaware(visitor_id):
		if _last_chance_to_ask():
			lines.append(ASKS_KEY)
		lines.append_array(NOTICES_KEYS)
	lines.append_array(def.fire_lines)
	return lines


## Who asks, before the last departure, that the player decide whether they stay (card
## #196); &"" with nobody to ask. A run ends at the theater (card #179), with no night at
## the refuge after it: only one saved before the show still asks before the last night.
func who_asks() -> StringName:
	if not _last_chance_to_ask():
		return &""
	for id: StringName in at_fire():
		if _is_unaware(id):
			return id
	return &""


func _last_chance_to_ask() -> bool:
	return can_spend_last_night() or (can_set_out() and expeditions_left() == 1)


## What was decided for who asks: DecideNight.STAYS until the player says otherwise.
func night_choice() -> StringName:
	var decided := _night_decided()
	return StringName(decided.args["choice"]) if decided != null else DecideNight.STAYS


func _night_decided() -> Fact:
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == FactTypes.NIGHT_DECIDED:
			return entries[i]
	return null


## Where one at the fogueira rides in the next expedition: VisitorInstance.INSIDE,
## VisitorInstance.ON_STEP or ChooseTraveller.STAYS; &"" for one not at it.
func travel_place(visitor_id: StringName) -> StringName:
	if not at_fire().has(visitor_id):
		return &""
	for place: StringName in [VisitorInstance.INSIDE, VisitorInstance.ON_STEP]:
		if travellers(place).has(visitor_id):
			return place
	return ChooseTraveller.STAYS


## Whether the fogueira can send this one to ride in this place now: they sit at
## it, the place is one to ride in (or staying), it is not where they ride
## already, and it has room.
func can_choose_traveller(visitor_id: StringName, place: StringName) -> bool:
	var current := travel_place(visitor_id)
	if current == &"" or current == place:
		return false
	if place == ChooseTraveller.STAYS:
		return true
	if who_asks() == visitor_id and night_choice() == DecideNight.GOES:
		return false
	return (place == VisitorInstance.INSIDE or place == VisitorInstance.ON_STEP) and has_room(place)


## How many expeditions the run still sets out on (BalanceDef.expeditions, card
## #97): each region entered is one.
func expeditions_left() -> int:
	var balance := _content.balance()
	if balance == null:
		return 0
	return maxi(0, balance.expeditions - state.facts.count(FactTypes.REGION_ENTERED))


## Whether the carriage can set out from the refuge: it is there, and the run
## has an expedition left. A catalog without a balance counts none, so a test
## of the map alone sets out freely.
func can_set_out() -> bool:
	return hunger == null and _has_another_trip()


func _has_another_trip() -> bool:
	return state.region == &"" and not run_ended() and (_content.balance() == null or expeditions_left() > 0)


## Whether the last night can come (card #50): the carriage is at the refuge and
## the run has no expedition left. A catalog without a balance counts none, so
## its run never ends.
func can_spend_last_night() -> bool:
	return hunger == null and state.region == &"" and _content.balance() != null and expeditions_left() == 0 and not run_ended()


## Whether the run is over, by the last night or by a defeat: it takes no command
## any more.
func run_ended() -> bool:
	# Always the last fact, and asked at every command: no walk through the log.
	var last := state.facts.last()
	return last != null and last.type == FactTypes.RUN_ENDED


## How the run ended, one of FactTypes.ENDINGS, or &"" while it goes on: which page
## the screen closes it on.
func ending() -> StringName:
	return StringName(state.facts.last().args["ending"]) if run_ended() else &""


## What the morning after the last night shows (card #50), and the page after the curtain
## (card #180), or [] with any other ending and before one: for
## each one the carriage took in, [id, fate], where the fate is the type of the
## fact that took them, or &"" for one still at the fire. First the impostors who
## were at the fire, each followed by whom they took; then who stayed; then who
## was sent off before the night (NIGHT_DECIDED, card #196), with no nature told; then who
## was lost on the roads or to the Apresentador. It is the first time a nature is told, and only of who
## slept at the refuge: whether one turned away was human stays unknown.
func morning() -> Array[Array]:
	var fates: Array[Array] = []
	if not ending() in [FactTypes.LAST_NIGHT, FactTypes.CURTAIN]:
		return fates
	# After the curtain (card #180), who was left at the refuge is told apart, with nothing
	# said of what they are: nobody was there to see.
	var aboard := within_his_reach()
	var lost: Array[Array] = []
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.IMPOSTOR_REVEALED or fact.type == FactTypes.VISITOR_TAKEN:
			fates.append([StringName(fact.args["visitor"]), fact.type])
		elif fact.type == FactTypes.CARRIAGE_ATE and fact.args["visitor"] != "":
			lost.append([StringName(fact.args["visitor"]), fact.type])
		elif fact.type in [FactTypes.VISITOR_FELL, FactTypes.VISITOR_FLED, FactTypes.RINGMASTER_TOOK]:
			lost.append([StringName(fact.args["visitor"]), fact.type])
	for id: StringName in _taken_in():
		fates.append([id, &"" if ending() == FactTypes.LAST_NIGHT or aboard.has(id) else FactTypes.TRAVELLER_CHOSEN])
	# Sent off before the night (card #196), with nothing said of what they were.
	if night_choice() == DecideNight.GOES:
		fates.append([StringName(_night_decided().args["visitor"]), FactTypes.NIGHT_DECIDED])
	fates.append_array(lost)
	return fates


## How the visitor's last encounter at the door ended, as the type of the fact
## that ended it: opened, climbed, held, ignored, left or forced. &"" while
## they knock, and for one the run does not have. What the door and the
## portrait show before anyone else knocks (card #94).
func encounter_end(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or [VisitorInstance.OUTSIDE, VisitorInstance.BESIDE].has(visitor.place):
		return &""
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact: Fact = entries[i]
		if ENCOUNTER_ENDS.has(fact.type) and fact.args.get("visitor") == visitor_id:
			return fact.type
	return &""


## The tells the player has seen on this visitor in the run, in the order
## seen. What the screen shows; the nature itself is never asked. A copy (card #196)
## starts with none: the mania seen on the human is not theirs, and shown it would lie.
func seen_tells(visitor_id: StringName) -> Array[StringName]:
	var seen: Array[StringName] = []
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.VISITOR_COPIED and fact.args["visitor"] == visitor_id:
			seen.clear()
		elif fact.type == FactTypes.TELL_SEEN and fact.args.get("visitor") == visitor_id:
			seen.append(StringName(fact.args["tell"]))
	return seen


## Whether this action was taken on a visitor outside in their current
## encounter: what the screen keeps showing (the gap open, the lantern raised)
## until the visitor leaves the door. It answers for any visitor outside, so
## the screen asks it about visitor_at_door.
func investigated_this_encounter(visitor_id: StringName, action_id: StringName) -> bool:
	return _encounter_facts(visitor_id).count(FactTypes.INVESTIGATED, {"action": action_id}) > 0


## The investigation that spent the last of this visitor's patience, when that
## is how they last left the door; &"" while they knock or when the player
## answered. What it showed was seen as they went (_investigate), so the screen
## asks it to keep the visitor in view while that action shows (cards #74, #86).
func action_that_sent_away(visitor_id: StringName) -> StringName:
	var at := _investigation_that_sent_away(visitor_id)
	return StringName(state.facts.entries()[at].args["action"]) if at >= 0 else &""


## The option of the talk that ended this visitor's last encounter, whose next
## line they said as they went; &"" while they knock, or when no option ended
## it. Either the option that spent their last patience (card #86) or the oil
## given to them (card #89). The talk's queries (line_pages) stop at the door,
## so the screen asks this one to show the line while the visitor is still in
## view.
func choice_that_sent_away(visitor_id: StringName) -> StringName:
	var entries := state.facts.entries()
	if SENT_OFF.has(encounter_end(visitor_id)):
		for i: int in range(entries.size() - 1, -1, -1):
			if SENT_OFF.has(entries[i].type) and entries[i].args.get("visitor") == visitor_id:
				return StringName(entries[i].args["choice"])
	var at := _investigation_that_sent_away(visitor_id)
	if at < 0:
		return &""
	for i: int in range(at + 1, entries.size()):
		var fact := entries[i]
		if fact.type == FactTypes.QUESTION_ASKED and fact.args.get("visitor") == visitor_id:
			return StringName(fact.args["question"])
	return &""


# Where in the log the investigation that sent this visitor away is, or -1.
func _investigation_that_sent_away(visitor_id: StringName) -> int:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or [VisitorInstance.OUTSIDE, VisitorInstance.BESIDE].has(visitor.place):
		return -1
	var sent_away := false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if fact.args.get("visitor") != visitor_id or RECORDED_AFTER_INVESTIGATED.has(fact.type):
			continue
		if not sent_away:
			if fact.type != FactTypes.VISITOR_LEFT and fact.type != FactTypes.DOOR_FORCED:
				return -1
			sent_away = true
		elif fact.type == FactTypes.INVESTIGATED:
			return i
		else:
			return -1
	return -1


## The patience this action would take now from a visitor outside, or -1 when
## the action cannot happen. Never shown to the player, who reads it from the
## visitor's mood instead (visitor_mood). The first
## free_actions of an encounter cost their own price; each one after costs
## insistence_step more than the last; the visitor's sore point doubles the
## price, not the insistence. An action taken in the dialogue
## (taken_in_dialogue) costs -1 here: its options cost (choice_cost).
func action_cost(visitor_id: StringName, action_id: StringName) -> int:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var action := _content.investigation(action_id)
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or action == null or def == null or balance == null:
		return -1
	if taken_in_dialogue(visitor_id, action_id):
		return -1
	return _price(def, action, action.patience_cost, visitor.actions_taken + 1, balance)


## Whether this action is taken through the options of the dialogue with this
## visitor (card #89), so the door offers no plaque of its own for it: asking,
## with a visitor who talks; waiting, while the dialogue still offers options,
## since its "…" is the wait. Once nothing is left to choose, waiting is a
## plaque again: each wait is another chance (card #90), and ending the
## dialogue does not take it away. Asking ends with the dialogue.
func taken_in_dialogue(visitor_id: StringName, action_id: StringName) -> bool:
	var def := _content.visitor(visitor_id)
	var action := _content.investigation(action_id)
	if def == null or def.greeting == null or action == null or action.choice_effect == &"":
		return false
	return action.choice_effect != ChoiceDef.WAIT or not choices_offered(visitor_id).is_empty()


# What an action costs as the nth of an encounter, before the opening's
# discount: its price (the action's own, or that of the option taking it),
# doubled on the sore point, and the insistence. One place for the actions, the
# options, the reserve the time leaves (card #91) and the mood that warns of the
# last one (card #113).
static func _price(def: VisitorDef, action: InvestigationDef, cost: int, nth: int, balance: BalanceDef) -> int:
	var insistence := maxi(0, nth - balance.free_actions) * balance.insistence_step
	if def.sore_point != null and def.sore_point.id == action.id:
		cost *= 2
	return cost + insistence


## What the visitor at the door said last in this encounter's talk, page by
## page, as translation keys: the greeting before any option, then the next
## line of each option chosen. A silence with no line of its own leaves the last
## one standing. Empty once the talk ended, for a visitor away from the door and
## for one who does not talk.
func line_pages(visitor_id: StringName) -> Array[String]:
	var said := _line_now(visitor_id)
	var pages: Array[String] = []
	if said != null:
		pages.assign(pages_of(said, visitor_id))
		var again := memory_of(visitor_id)
		if said == _content.visitor(visitor_id).greeting:
			if again != "":
				pages.push_front(again)
			pages.append_array(_against_the_other(visitor_id))
	return pages


## What the visitor at the door says first of the last time, when the player turned them
## away or sent them off with something in an earlier expedition, as a translation key; "" with nothing to remember. A
## copy says nothing: that it does not is the clue (card #196).
func memory_of(visitor_id: StringName) -> String:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var def := _content.visitor(visitor_id)
	if def == null or visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return ""
	match _memory(visitor_id):
		&"":
			return ""
		LANTERN:
			return def.again_lantern_key
		FactTypes.OIL_GIVEN:
			return def.again_given_key
		FactTypes.VISITOR_IGNORED:
			return def.again_ignored_key
	return def.again_refused_key


## A line as this visitor says it: with the slip in its place for an impostor
## whose draw holds the slip's tell (card #192). A human's quirk never slips.
func pages_of(said: LineDef, visitor_id: StringName) -> Array[String]:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if said.slip_tell != null and not said.slip_page_keys.is_empty() and visitor != null and visitor.tells.has(said.slip_tell.id):
		return said.slip_page_keys
	if said.bench_page_keys.is_empty() and not said.tells_mania:
		return said.page_keys
	var pages := said.page_keys.duplicate()
	var accused := accused_by(visitor_id)
	if accused != &"":
		pages.append_array(said.bench_page_keys)
		if said.tells_mania:
			var errs := said.slip_tell != null and visitor != null and visitor.tells.has(said.slip_tell.id)
			pages.append(_mania_told(accused, errs))
	return pages


## Whom a visitor at the door may say they already buried (card #194): someone who
## rides on the bench and has a mania to tell of, the first in id order; an impostor
## goes for a human when there is one. &"" with nobody to accuse. It never says
## what the accused is. Whoever the Apresentador took since this visitor knocked still
## counts (card #160): the accused does not change in the middle of a talk.
func accused_by(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var riding := travellers(VisitorInstance.INSIDE)
	if visitor != null and visitor.place == VisitorInstance.OUTSIDE and visitor.encounter_from != VisitorInstance.NOT_YET:
		var entries := state.facts.entries()
		for i: int in range(visitor.encounter_from, entries.size()):
			if entries[i].type == FactTypes.RINGMASTER_TOOK and entries[i].matches({"place": VisitorInstance.INSIDE}):
				riding.append(StringName(entries[i].args["visitor"]))
		riding.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	riding = riding.filter(func(id: StringName) -> bool: return id != visitor_id and _mania_told(id, false) != "")
	if riding.is_empty():
		return &""
	if visitor != null and _harmful(visitor):
		for id: StringName in riding:
			if state.visitors[id].nature == VisitorInstance.HUMAN:
				return id
	return riding[0]


# What each of the two at the door says of the other once greeted (card #196), as the
# rumors do: a human tells their mania, and an impostor who means it another one. With no
# mania to tell, only not to let them in.
func _against_the_other(visitor_id: StringName) -> Array[String]:
	var beside := visitor_beside()
	var pages: Array[String] = []
	if beside == &"" or beside == visitor_id:
		return pages
	pages.append(ACCUSES_KEY)
	var told := _mania_told(beside, _harmful(state.visitors[visitor_id]), &"beside_key")
	if told != "":
		pages.append(told)
	return pages


# The mania of this visitor as it is told, or the next one of the catalog's that is
# not theirs. The same each time it is asked, so nobody hears two versions. The words are
# the ones of this field of TellDef: of someone buried, or of someone standing beside.
func _mania_told(visitor_id: StringName, wrong: bool, words := &"told_key") -> String:
	var known: Array[String] = []
	for def: VisitorDef in _content.visitors():
		for quirk: TellDef in def.quirks:
			var told: String = quirk.get(words)
			if told != "" and not known.has(told):
				known.append(told)
	known.sort()
	var own := ""
	for quirk: TellDef in _content.visitor(visitor_id).quirks:
		if own == "":
			own = quirk.get(words)
	return known[(known.find(own) + 1) % known.size()] if wrong and own != "" else own


## The options of the dialogue the player can choose now, in the line's order:
## those whose condition holds over the encounter (the opening comes and goes
## with no sign, card #79), and the oil only while the lantern has it. One
## already chosen in the encounter is not offered again, but the silence (the
## wait of card #90, another chance each time); the opening never twice.
func choices_offered(visitor_id: StringName) -> Array[StringName]:
	var offered: Array[StringName] = []
	var encounter := _encounter_facts(visitor_id)
	var said := _line_now(visitor_id, encounter)
	if said == null:
		return offered
	var balance := _content.balance()
	for option: ChoiceDef in said.choices:
		if option == null or offered.has(option.id):
			continue
		var effect := StringName(option.effect)
		var again := effect == ChoiceDef.WAIT and not option.opening
		if not again and encounter.count(FactTypes.QUESTION_ASKED, {"question": option.id}) > 0:
			continue
		if option.condition != null and not Conditions.holds(option.condition, encounter):
			continue
		if option.about_bench and accused_by(visitor_id) == &"":
			continue
		if effect == ChoiceDef.GIVE_OIL and (balance == null or oil_left() < option.oil):
			continue
		offered.append(option.id)
	var prop := offered_prop(visitor_id)
	if prop != null and investigated_this_encounter(visitor_id, DOOR_GAP):
		if prop.find.show_piece == &"page":
			for item: Dictionary in state.cargo:
				var carried := _content.find(StringName(item["find"]))
				if carried != null and carried.page_trade != null and not offered.has(carried.page_trade.id):
					offered.push_front(carried.page_trade.id)
		if oil_left() >= prop.trade.oil:
			offered.push_front(prop.trade.id)
	return offered


## The patience this option would take now, or -1 when it is not offered.
## Never shown, like action_cost. An option that costs patience is the action
## of its effect, priced like it with its own cost, and the opening costs
## opening_discount less, off the insistence too (card #79). Free talk, ending
## the talk and giving oil cost nothing and are no action.
func choice_cost(visitor_id: StringName, choice_id: StringName) -> int:
	if not choices_offered(visitor_id).has(choice_id):
		return -1
	var option := _content.choice(choice_id)
	var action := _action_of(option)
	if action == null:
		return 0
	var balance := _content.balance()
	if balance == null:
		return -1
	var price := _price(_content.visitor(visitor_id), action, option.patience_cost, state.visitors[visitor_id].actions_taken + 1, balance)
	if option.opening:
		return maxi(0, price - balance.opening_discount)
	return price


## How many options the player chose in this encounter's dialogue: what the
## visitor said moves on when it grows (last_choice says whether the line did).
func dialogue_turn(visitor_id: StringName) -> int:
	return _encounter_facts(visitor_id).count(FactTypes.QUESTION_ASKED)


## Whether the last option chosen in this encounter left the visitor's line as
## it was: a silence with no line of its own (_line_now walks it the same way).
## The screen keeps the page then, instead of reading the rule itself.
func last_choice_kept_the_line(visitor_id: StringName) -> bool:
	var option := _content.choice(last_choice(visitor_id))
	return option != null and StringName(option.effect) == ChoiceDef.WAIT and option.next == null


## The last option chosen in this encounter's dialogue, or &"" before any.
func last_choice(visitor_id: StringName) -> StringName:
	var entries := _encounter_facts(visitor_id).entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == FactTypes.QUESTION_ASKED:
			return StringName(entries[i].args["question"])
	return &""


## The mood of a visitor outside, or &"" for one away from the door. It counts
## the patience spent in the whole run, by actions and by the time (card #91),
## so whoever was left knocking comes back as impatient as they left. At the
## limit too once even the cheapest action would be the last (card #113), except
## for one still calm: with the insistence, who has little patience went from
## impatient to gone, with no warning.
func visitor_mood(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or def == null or balance == null:
		return &""
	# The time alone weighs much less than an action (docs/brainstorm.md, "A
	# paciência por tempo"): calm lasts until its first sigh.
	if visitor.patience_spent <= 0 and visitor_sighs(visitor_id) <= 0:
		return MOOD_CALM
	var per_point := _steps_per_point(def)
	var spent := float(visitor.patience_spent) / def.patience
	if per_point > 0:
		spent = float(visitor.patience_spent * per_point + visitor.worn_steps) / (def.patience * per_point)
	if spent >= balance.at_limit_from or _next_action_is_the_last(visitor, def, balance):
		return MOOD_AT_LIMIT
	if spent >= balance.impatient_from:
		return MOOD_IMPATIENT
	return MOOD_UNEASY


# Whether even the cheapest action there is would spend the patience left. Read
# from the catalog, the actions taken and the patience, never the nature, so a
# human and an impostor warn alike. An opening may still cost less (choice_cost).
func _next_action_is_the_last(visitor: VisitorInstance, def: VisitorDef, balance: BalanceDef) -> bool:
	var cheapest := -1
	for action: InvestigationDef in _content.investigations():
		var price := _price(def, action, action.patience_cost, visitor.actions_taken + 1, balance)
		cheapest = price if cheapest < 0 else mini(cheapest, price)
	if cheapest < 0:
		return false
	var per_point := _steps_per_point(def)
	if per_point <= 0:
		return visitor.patience_spent + cheapest >= def.patience
	return (visitor.patience_spent + cheapest) * per_point + visitor.worn_steps >= def.patience * per_point


## How many times the time made this visitor sigh in the run (card #91): one
## sigh each BalanceDef.sigh_every of a point worn. The screen shows a sigh when
## it grows, never the patience; 0 for a visitor the time does not wear.
func visitor_sighs(visitor_id: StringName) -> int:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var def := _content.visitor(visitor_id)
	var balance := _content.balance()
	if visitor == null or def == null or balance == null:
		return 0
	var per_sigh := roundi(balance.sigh_every * _steps_per_point(def))
	return visitor.worn_steps / per_sigh if per_sigh > 0 else 0


## Whether the last action of this encounter hit the visitor's sore point:
## the screen shows a sharper reaction to it, the only clue to the doubled price.
func last_action_hit_sore_point(visitor_id: StringName) -> bool:
	var def := _content.visitor(visitor_id)
	if def == null or def.sore_point == null:
		return false
	var last := _last_action_this_encounter(visitor_id)
	return last != &"" and last == def.sore_point.id


## The region the carriage is in, or &"" at the refuge.
func current_region() -> StringName:
	return state.region


## The point of the map where the carriage stands, or &"" at the refuge. On a
## road, the point it left.
func carriage_node() -> StringName:
	return state.map_node


## Whether the carriage is on a road, between two points (card #156).
func on_road() -> bool:
	return state.road != &""


## The point the road under way leads to, or &"" while the carriage stands.
func road_destination() -> StringName:
	return state.road_to


## How long the road under way takes, how long is left of it, in seconds, and the
## share of it behind the carriage. The screens' ride follows them.
func road_seconds() -> float:
	return state.road_steps / float(PassTime.STEPS_PER_SECOND)


func road_seconds_left() -> float:
	return state.road_left / float(PassTime.STEPS_PER_SECOND)


func road_progress() -> float:
	return 1.0 - state.road_left / float(state.road_steps) if on_road() else 0.0


## The seconds left until someone knocks, or INF with nobody to: drawn for the road, or
## one ignored who only waits to knock again. The carriage feels them come (card #203);
## no screen says it in so many words. As the time they count, they stop with it.
func seconds_to_knock() -> float:
	if visitor_at_door() != &"" or siege_active():
		return INF
	var left := INF
	if state.next_knock != RunState.NO_KNOCK and not _can_knock().is_empty():
		left = state.next_knock - state.time_of_day
	var ignored: VisitorInstance = state.visitors.get(state.ignored)
	if state.ignored_plan == RunState.IGNORED_WAIT and state.region != &"" and ignored != null and ignored.place == VisitorInstance.AWAY:
		left = minf(left, state.ignored_due - state.time_of_day)
	return maxf(left, 0.0) / PassTime.STEPS_PER_SECOND


## The stop outside: where the carriage stands or, on a road, the one it is
## riding to, which comes into view before anything can be done there. Only for
## the screen that shows it; every rule asks current_stop.
func stop_in_view() -> StringName:
	var stop := _stop_at(state.road_to) if on_road() else _stop_here()
	return stop.id if stop != null else &""


## The finds painted in plain sight at the stop in view, in id order: like
## finds_in_plain_sight, and also from the road. None behind a crowd.
func plain_finds_in_view() -> Array[StringName]:
	if not on_road():
		return finds_in_plain_sight()
	if siege_ahead():
		return []
	# What somebody will bring to the door is not lying there yet (card #173).
	var stop := _stop_at(state.road_to)
	var brought := _unoffered_prop(stop)
	return _ids_of_finds(_finds_at(stop).filter(func(entry: StopFindDef) -> bool: return entry.in_plain_sight and entry != brought))


## Whether the road under way ends in the siege: its crowd is seen from afar.
func siege_ahead() -> bool:
	return on_road() and _would_besiege(_stop_at(state.road_to))


## The named visitors in the crowd in view: the siege's, or the one ahead.
func crowd_in_view() -> Array[StringName]:
	return _waiting_outside() if siege_ahead() else crowd()


## Whether the carriage can go back to the refuge now: from the refuge itself,
## or from the entry of the map, since the way back is the known way, road by
## road (docs/brainstorm.md, "Pressão"). A region or a point gone from the
## catalog lets it go back from anywhere, so a run saved there is never
## stranded with no road (review of #54). Never from the middle of a road. Where the map
## goes only forward, no road leaves a point twice, so back at one it already left the
## expedition is over: the entry, or any other in a run saved on roads that went both ways.
func can_return_to_refuge() -> bool:
	if on_road() or hunger != null:
		return false
	var map := _map_of(state.region)
	if state.region == &"" or map == null or map.entry == null:
		return true
	if map.forward_only and _left_in_this_trip(state.map_node):
		return true
	if map.entry.id == state.map_node:
		return not map.forward_only
	return not map.nodes.any(func(node: MapNodeDef) -> bool: return node != null and node.id == state.map_node)


## The map the player holds of this region: of the expedition out in it, or of the next
## one from the refuge (card #167).
func map_shown(region_id: StringName) -> MapDef:
	return _map_of(region_id)


## The points of this region's map the player has seen, in id order: the
## entry, every point the carriage reached and those a road away from it (the
## carriage passed near them), and the points of the rumors heard. The rest is
## fog (docs/brainstorm.md, "Mapa"). A map that goes only forward has no fog: the player
## chooses between ways they can compare (docs/run.md, section 3).
func revealed_nodes(region_id: StringName) -> Array[StringName]:
	var map := _map_of(region_id)
	if map == null:
		return []
	var revealed := {}
	if map.forward_only:
		for node: MapNodeDef in map.nodes:
			if node != null:
				revealed[node.id] = true
	if map.entry != null:
		revealed[map.entry.id] = true
	var reached := _reached_nodes(region_id, map)
	for road: RoadDef in _roads_of(map):
		if reached.has(road.from.id) or reached.has(road.to.id):
			revealed[road.from.id] = true
			revealed[road.to.id] = true
	for rumor_id: StringName in heard_rumors(region_id):
		revealed[_content.rumor(rumor_id).node.id] = true
	return _sorted(revealed.keys())


## The points of this region the carriage has been at, in id order: drawn in ink
## on the map (card #137), where the others are only sketched.
func reached_nodes(region_id: StringName) -> Array[StringName]:
	var map := _map_of(region_id)
	if map == null:
		return []
	var reached := _reached_nodes(region_id, map)
	var here: Array[StringName] = []
	for node: MapNodeDef in map.nodes:
		if node != null and reached.has(node.id):
			here.append(node.id)
	return _sorted(here)


## The roads of this region's map the player knows, in id order: those leaving
## a point the carriage reached. A point seen only in a rumor shows without its
## roads. All of them, where the map goes only forward.
func known_roads(region_id: StringName) -> Array[StringName]:
	var map := _map_of(region_id)
	if map == null:
		return []
	var reached := _reached_nodes(region_id, map)
	var known: Array[StringName] = []
	for road: RoadDef in _roads_of(map):
		if map.forward_only or reached.has(road.from.id) or reached.has(road.to.id):
			known.append(road.id)
	return _sorted(known)


## The road from where the carriage stands to this point, or &"" when no road
## joins them: what the screen offers as the next stretch. None on a road.
func road_to(node_id: StringName) -> StringName:
	if node_id == state.map_node:
		return &""
	for road: RoadDef in _roads_of(_map_of(state.region)):
		if _far_end(road) == node_id and node_id != &"":
			return road.id
	return &""


## Whether the player sees to read (card #170): the cabin's flame, or the refuge's fire.
func light_to_read() -> bool:
	return current_region() == &"" or lantern_burns()


## The road the rope by this side window takes (card #168): at a crossroads the one that
## window shows, and with only one way ahead, that one by either. &"" when none is open.
func way_by(left: bool) -> StringName:
	var open: Array[StringName] = []
	var map := _map_of(state.region)
	if map != null:
		for road: RoadDef in map.roads:
			if road != null and _far_end(road) != &"":
				open.append(road.id)
	if open.is_empty():
		return &""
	return open[0] if left else open[mini(1, open.size() - 1)]


## The two roads that leave this point of the map, as the windows show them, the left one
## first: the order the map lists them in, so a run loaded there finds them on the same
## sides. None where there is no choice, nor at a point the expedition already left.
func crossroads_at(node_id: StringName) -> Array[StringName]:
	var sides: Array[StringName] = []
	var map := _map_of(state.region)
	if map == null or not map.forward_only or _left_in_this_trip(node_id):
		return sides
	for road: RoadDef in map.roads:
		if road != null and road.from != null and road.from.id == node_id:
			sides.append(road.id)
	if sides.size() != 2:
		sides.clear()
	return sides


# Where this road of the map takes the carriage from where it stands, or &"" when it
# cannot take it: forward only, where the map goes only forward, and never from a point
# already left in this expedition (card #167).
func _far_end(road: RoadDef) -> StringName:
	var map := _map_of(state.region)
	if on_road() or map == null or not map.roads.has(road) or road.from == null or road.to == null:
		return &""
	if not map.forward_only:
		return road.to.id if road.from.id == state.map_node else road.from.id if road.to.id == state.map_node else &""
	if road.from.id != state.map_node or _left_in_this_trip(state.map_node) \
			or piece_holds_the_carriage() or show_holds_the_carriage():
		return &""
	return road.to.id


func _left_in_this_trip(node_id: StringName) -> bool:
	return _facts_since(FactTypes.REGION_ENTERED).any(func(fact: Fact) -> bool:
		return fact.type == FactTypes.ROAD_TAKEN and StringName(fact.args["from"]) == node_id)


## Whether the carriage stands still for a piece of the show that lies here and that no
## other expedition brings back (MapDef.last_chance, card #171): the run cannot reach the
## theater without it. Only while there is a hook to take it with: a run saved before these
## maps may have lost it.
func piece_holds_the_carriage() -> bool:
	var map := _map_of(state.region)
	return map != null and map.last_chance and has_hook() and _finds_here().any(func(entry: StopFindDef) -> bool: return entry.find.show_piece != &"")


## The roads of the map of this expedition the carriage can no longer take, in id order:
## struck out on the sheet. None on a map whose roads run both ways.
func roads_left_behind(region_id: StringName) -> Array[StringName]:
	var left: Array[StringName] = []
	var map := _map_of(region_id)
	if map == null or not map.forward_only or state.region != region_id:
		return left
	var taken := {}
	var gone := {}
	for fact: Fact in _facts_since(FactTypes.REGION_ENTERED):
		if fact.type == FactTypes.ROAD_TAKEN:
			taken[StringName(fact.args["road"])] = true
			gone[StringName(fact.args["from"])] = true
	var ahead := {}
	var queue: Array[StringName] = [state.road_to if on_road() else state.map_node]
	while not queue.is_empty():
		var at: StringName = queue.pop_back()
		if gone.has(at):
			continue
		gone[at] = true
		for road: RoadDef in _roads_of(map):
			if road.from.id == at:
				ahead[road.id] = true
				queue.append(road.to.id)
	for road: RoadDef in _roads_of(map):
		if not taken.has(road.id) and not ahead.has(road.id):
			left.append(road.id)
	return _sorted(left)


## The roads the carriage took on the map now shown, in id order: this expedition's, where
## the map goes only forward, or the run's.
func roads_taken(region_id: StringName) -> Array[StringName]:
	var map := _map_of(region_id)
	var taken := {}
	var of_trip := map != null and map.forward_only
	if not of_trip or state.region == region_id:
		for fact: Fact in _facts_since(FactTypes.REGION_ENTERED) if of_trip else state.facts.entries():
			if fact.type == FactTypes.ROAD_TRAVELLED:
				taken[StringName(fact.args["road"])] = true
	return _sorted(taken.keys())


## The rumors heard about this region's points, in the order heard: the notes
## on its map. Whether each one is true is never asked here.
func heard_rumors(region_id: StringName) -> Array[StringName]:
	var heard: Array[StringName] = []
	var of_region := _content.rumors_of(region_id)
	for fact: Fact in state.facts.entries():
		if fact.type != FactTypes.RUMOR_HEARD:
			continue
		var rumor := _content.rumor(StringName(fact.args["rumor"]))
		if rumor != null and of_region.has(rumor):
			heard.append(rumor.id)
	return heard


# This visitor's facts since they last knocked (VisitorInstance.encounter_from).
# Empty for a visitor away from the door; one beside it (card #196) is still in theirs. What the opening is counted over, so
# a posture from another day never unlocks it, and where the talk stands.
func _encounter_facts(visitor_id: StringName) -> FactLog:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	var found: Array = []
	if visitor == null or not [VisitorInstance.OUTSIDE, VisitorInstance.BESIDE].has(visitor.place) or visitor.encounter_from == VisitorInstance.NOT_YET:
		return FactLog.from_array(found)
	var entries := state.facts.entries()
	for i: int in range(visitor.encounter_from, entries.size()):
		if entries[i].args.get("visitor") == visitor_id:
			found.append(entries[i].to_dict())
	return FactLog.from_array(found)


# The line the visitor said last in this encounter, walked from the greeting
# through the options chosen; null once the dialogue ended, or with none.
# Read from the facts, the one record of what was chosen: the state keeps no
# second copy of where the dialogue stands. The caller that has the encounter's
# facts already passes them, so the log is copied once.
func _line_now(visitor_id: StringName, encounter: FactLog = null) -> LineDef:
	var def := _content.visitor(visitor_id)
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if def == null or def.greeting == null or visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return null
	var said := def.greeting
	for fact: Fact in (encounter if encounter != null else _encounter_facts(visitor_id)).entries():
		if fact.type != FactTypes.QUESTION_ASKED:
			continue
		var option := _content.choice(StringName(fact.args["question"]))
		if option == null:
			continue
		if StringName(option.effect) == ChoiceDef.END:
			return null
		if option.next != null:
			said = option.next
	return said


# The investigation an option of the dialogue is, or null for one that is no
# action: free talk, ending and giving.
func _action_of(option: ChoiceDef) -> InvestigationDef:
	var effect := StringName(option.effect)
	if option.patience_cost <= 0 or (effect != ChoiceDef.SAY and effect != ChoiceDef.WAIT):
		return null
	return _content.action_of_effect(effect)


## The stop the carriage is at, or &"" at the refuge and at a point without one.
func current_stop() -> StringName:
	var stop := _stop_here()
	return stop.id if stop != null else &""


## Whether the player can look at the stop now, from the window or the
## periscope: a knock at the door interrupts it until it is answered
## (docs/arquitetura.md, section 7), and so does something holding the hook's
## rope. During the siege (card #49) it shows the crowd.
func can_watch_stop() -> bool:
	return _stop_here() != null and visitor_at_door() == &"" and held_by() == &""


## Whether the player can search the stop now: when it can be watched, unless
## the siege's crowd hides it (card #49).
func can_search_stop() -> bool:
	return can_watch_stop() and not siege_active()


## Whether the player can search the stop with this action now: the cloth over
## the window (card #98) stops the searches taken through it, not the periscope's.
func can_search_stop_with(action_id: StringName) -> bool:
	var action := _content.investigation(action_id)
	return can_search_stop() and action != null and action.searches_stop and not (state.window_covered and _through_window(action))


## Whether the cloth is down over the right window (card #98).
func window_covered() -> bool:
	return state.window_covered


## Whether the cloth is down over the left window (card #127). Nothing outside
## looks in there, and nothing is searched through it.
func left_window_covered() -> bool:
	return state.left_window_covered


## The visitor the player ignored who is looking in at the uncovered window now
## (card #98), or &"" when nobody is.
func face_at_window() -> StringName:
	return state.ignored if state.ignored_plan == RunState.IGNORED_AT_WINDOW else &""


## Whether the crowd besieges the carriage now (card #49): from its first
## arrival at the stop drawn for the siege until it leaves, by a road or back to
## the refuge. Coming in again to a siege at the region's entry starts a new
## visit, and the siege, once a run, does not come back.
func siege_active() -> bool:
	if _stop_here() == null:
		return false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == FactTypes.SIEGE_BEGAN:
			return true
		if _starts_a_visit(entries[i].type):
			return false
	return false


## The named visitors waiting in the siege's crowd, in id order: whoever is out
## in the world and was not turned away in this expedition, those a road could
## bring. Empty with no siege. The one called to the door is no longer in it.
func crowd() -> Array[StringName]:
	if not siege_active():
		return []
	return _waiting_outside()


func _waiting_outside() -> Array[StringName]:
	var waiting: Array[StringName] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.AWAY and not _turned_away_this_expedition(def.id):
			waiting.append(def.id)
	return waiting


## Whether the player can call someone out of the crowd now: from where they see
## it, the uncovered window or the periscope, with nobody at the door.
func can_call_from_crowd() -> bool:
	if not siege_active() or visitor_at_door() != &"" or crowd().is_empty():
		return false
	return state.post == RunState.POST_PERISCOPE or (state.post == RunState.POST_WINDOW and not state.window_covered)


## Who clings to the roof without the player knowing (card #99), or &"". Only
## for the rules and for a screen that shows the roof itself.
func stowaway() -> StringName:
	for id: StringName in state.visitors:
		if state.visitors[id].place == VisitorInstance.ON_ROOF:
			return id
	return &""


## Whether the player can call the stowaway to the door now: from where they see
## them, the periscope with the lantern burning, with nobody at the door. The
## siege's crowd is the only way to the door while it lasts (card #49), and with the mask
## on the show is all there is (card #179).
func can_call_stowaway() -> bool:
	return can_see_stowaway() and not is_piece_set(STAGE_ORDER[0])


## Whether the periscope shows whoever hides on the roof. With the show on (card #179)
## nobody is called down any more, but they are still there, and still heard.
func can_see_stowaway() -> bool:
	return stowaway() != &"" and state.post == RunState.POST_PERISCOPE and can_search_stop() and lantern_burns()


## What an ignored visitor does for a roll in [0, 1], by the weights of the
## balance in their order: leave, wait, window, later. randf() can return 1.0,
## which falls on the last weight that is not zero. No weight at all, or no
## balance: they leave, as before card #98.
static func ignored_plan_for(roll: float, balance: BalanceDef) -> StringName:
	if balance == null:
		return RunState.IGNORED_LEAVE
	var plans: Array[StringName] = [RunState.IGNORED_LEAVE, RunState.IGNORED_WAIT, RunState.IGNORED_WINDOW, RunState.IGNORED_LATER]
	var weights: Array[int] = [balance.ignored_leave_weight, balance.ignored_wait_weight, balance.ignored_window_weight, balance.ignored_later_weight]
	var total := 0
	for weight: int in weights:
		total += maxi(0, weight)
	if total <= 0:
		return RunState.IGNORED_LEAVE
	var point := roll * total
	var last := RunState.IGNORED_LEAVE
	for i: int in plans.size():
		if weights[i] <= 0:
			continue
		last = plans[i]
		if point < weights[i]:
			return plans[i]
		point -= weights[i]
	return last


## Whether this action has searched the stop since the carriage arrived, blind or
## not; whether it still serves is search_serves.
func searched_this_visit(action_id: StringName) -> bool:
	return _searched_since_arriving(action_id, false)


# The searches of a visit, newest first; with only_saw, those that had the light
# they need.
func _searched_since_arriving(action_id: StringName, only_saw: bool) -> bool:
	if _stop_here() == null:
		return false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if _starts_a_visit(fact.type):
			return false
		if fact.type != FactTypes.STOP_SEARCHED or fact.args.get("action") != action_id:
			continue
		if not only_saw or StringName(fact.args["saw"]) == FactTypes.SAW:
			return true
	return false


## Whether the lantern lights the stop from the window. One that is out lights
## nothing (card #57).
func lantern_lights_stop() -> bool:
	return lantern_hangs_at_window() and lantern_burns()


## Whether the lantern hangs at the window: from its search, which only a burning
## one hangs there, until the carriage leaves or the player takes it down (card
## #92), except while it is raised at a visitor. Burnt dry there, it stays.
func lantern_hangs_at_window() -> bool:
	if not state.lantern_at_window:
		return false
	var visitor := visitor_at_door()
	return visitor == &"" or not investigated_this_encounter(visitor, LANTERN)


## The finds of this stop painted in plain sight, in id order: there for anyone
## to see, even before a search makes them out.
func finds_in_plain_sight() -> Array[StringName]:
	return _ids_of_finds(_finds_here().filter(func(entry: StopFindDef) -> bool: return entry.in_plain_sight))


## The finds of this stop that go round with it, in id order (card #175).
func finds_that_turn() -> Array[StringName]:
	return _ids_of_finds(_finds_here().filter(func(entry: StopFindDef) -> bool: return entry.turns_in_the_dark))


## Whether the light keeps something here out of the hook's reach: the player sees
## it, and the lantern holds the stop still with it behind.
func light_holds_the_stop() -> bool:
	return can_search_stop() and lantern_burns() and not finds_that_turn().is_empty()


## How many PassTime steps a whole turn of this stop takes, or 0 when it stands.
func turn_length() -> int:
	var stop := _stop_here()
	return stop.turn_seconds * PassTime.STEPS_PER_SECOND if stop != null else 0


## How far round this stop is, from 0, at rest, to 1.
func turn_share() -> float:
	var whole := turn_length()
	return float(state.turn_steps % whole) / whole if whole > 0 else 0.0


## Whether searching the stop this way still serves in this visit (docs/hud.md,
## rule 2): each search once, and one made blind again when there is light (card
## #92). The lantern hangs at the window instead, and may be taken down and
## raised there again; one that will not light is raised once.
func search_serves(action_id: StringName) -> bool:
	if action_id == LANTERN and (lantern_burns() or can_light_lantern()):
		return not lantern_hangs_at_window()
	if not searched_this_visit(action_id):
		return true
	return search_sees(action_id) and not _searched_since_arriving(action_id, true)


## The finds this action shows at this stop, in id order, once it has searched
## it in this visit; before that, none, so the screen never learns of a find the
## player has not looked for. None either from a search made blind, with the
## lantern out (card #57). What it showed stays shown when the light goes later
## in the visit: the player saw it (card #92).
func finds_shown_by(action_id: StringName) -> Array[StringName]:
	if not _searched_since_arriving(action_id, true):
		return []
	return _ids_of_finds(_finds_here().filter(func(entry: StopFindDef) -> bool: return _shown_by(entry, action_id)))


## Whether a lightning lit this stop since the carriage arrived (card #90), from
## the window or the periscope: what it showed stays shown until it leaves.
func lightning_lit_this_visit() -> bool:
	var stop := current_stop()
	if stop == &"":
		return false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if _starts_a_visit(fact.type):
			return false
		if fact.type == FactTypes.LIGHTNING_STRUCK and fact.args.get("stop") == stop:
			return true
	return false


## The finds of this stop a lightning's flash shows, in id order, once one lit it
## in this visit; before that, none. It needs no oil: the flash is its own light.
func finds_shown_by_lightning() -> Array[StringName]:
	if not lightning_lit_this_visit():
		return []
	return _ids_of_finds(_finds_here().filter(func(entry: StopFindDef) -> bool: return entry.shown_by_lightning))


## Derive the playbill from the saved log, including a win against a snag.
func has_show_piece(id: StringName) -> bool:
	if id == &"":
		return false
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.FIND_COLLECTED:
			var item := _content.find(fact.args["find"])
			if item != null and item.show_piece == id:
				return true
	return false


func show_complete() -> bool:
	return has_show_piece(&"page") and has_show_piece(&"rope") and has_show_piece(&"mask")


## Whether the carriage halted where the show ends, with all its pieces (card #179): the
## road on stays shut, for there is nothing left to do but to lower the curtain. Not in a
## siege, which hides the stage until the carriage leaves: only a run saved on the maps
## before card #167 may have one here.
func show_holds_the_carriage() -> bool:
	var stop := _stop_here()
	return stop != null and stop.ends_the_show and show_complete() and not siege_active() and not run_ended()


## Whether this piece went from the playbill to the stage.
func is_piece_set(piece: StringName) -> bool:
	return state.facts.count(FactTypes.PIECE_SET, {"piece": piece}) > 0


## The next piece to go to the stage, or &"" when it is not the time for any: nobody may
## be at the door, nor anything on the hook's rope.
func piece_to_set() -> StringName:
	if not show_holds_the_carriage() or not can_search_stop() or ringmaster_waits():
		return &""
	for piece: StringName in STAGE_ORDER:
		if not is_piece_set(piece):
			return piece
	return &""


## Whether the rope on the winch is the curtain's: every piece is on the stage.
func can_lower_curtain() -> bool:
	return show_holds_the_carriage() and is_piece_set(STAGE_ORDER[-1]) and can_search_stop() and not ringmaster_waits() \
			and _content.balance() != null


# What works the curtain's rope is done at the hatch, with the back to the door: to look at
# the road is to let go of it.
func _winds_curtain() -> bool:
	return state.post == RunState.POST_HATCH and can_lower_curtain()


## Whether the run ended by the curtain, whoever was aboard.
func curtain_fell() -> bool:
	return ending() == FactTypes.CURTAIN or ending() == FactTypes.REPLACED


## How far down the curtain is, from 0 to 1.
func curtain_share() -> float:
	var balance := _content.balance()
	return clampf(state.curtain / float(balance.curtain_teeth), 0.0, 1.0) if balance != null else 0.0


## Who sits in the theater's first row (card #191), in the order they came to it: whoever
## the player let in or up and then lost, to the road, to the Apresentador or to the
## carriage. With nothing said of what each was.
func audience() -> Array[StringName]:
	var seated: Array[StringName] = []
	for fact: Fact in state.facts.entries():
		if fact.type in [FactTypes.VISITOR_FELL, FactTypes.VISITOR_FLED, FactTypes.RINGMASTER_TOOK, FactTypes.CARRIAGE_ATE] and fact.args["visitor"] != "":
			seated.append(StringName(fact.args["visitor"]))
	return seated


## The finds the player can throw the hook at now, in id order, once they have
## searched the stop in this visit or a lightning lit it: what those showed and
## what lies in plain sight, since the player sees it under the hook. What turns
## with the stop needs no search, but the dark (card #175). One of the
## lightning is among them after the flash, so it is hooked in the dark, from
## memory, as is what a search showed before the light went. A search made blind
## shows nothing in plain sight either. The piece of the show nobody at
## the door holds needs no search and no light, since the game tells of it as it comes to rest, and
## with light what lies in plain sight comes with it (card #212).
func finds_to_hook() -> Array[StringName]:
	var ids: Array[StringName] = []
	var shown: Array[StringName] = []
	for action: InvestigationDef in _content.investigations():
		if action.searches_stop and _searched_since_arriving(action.id, true):
			shown.append_array(finds_shown_by(action.id) + finds_in_plain_sight())
	if lightning_lit_this_visit():
		shown.append_array(finds_shown_by_lightning() + finds_in_plain_sight())
	var left_behind := _pieces_left_here()
	shown.append_array(left_behind)
	if not left_behind.is_empty() and lantern_burns():
		shown.append_array(finds_in_plain_sight())
	var turning := finds_that_turn()
	shown = shown.filter(func(id: StringName) -> bool: return not turning.has(id))
	if not lantern_burns():
		shown.append_array(turning)
	for id: StringName in shown:
		if not ids.has(id):
			ids.append(id)
	return _sorted(ids)


# The pieces of the show that lie here: left by who brought them to the door, or
# fallen with nobody to bring them (_knock); and those the carriage waits for, which with no
# oil no search would show.
func _pieces_left_here() -> Array[StringName]:
	var ids: Array[StringName] = []
	var held := piece_holds_the_carriage()
	for entry: StopFindDef in _finds_here():
		if entry.trade != null or (held and entry.find.show_piece != &""):
			ids.append(entry.find.id)
	return ids


func can_throw_hook() -> bool:
	# With the mask on nobody comes to the door any more, not even by the rope (_follow_rope).
	return can_search_stop() and not is_piece_set(STAGE_ORDER[0]) and has_hook() and not finds_to_hook().is_empty()


## The chance of something alive on the rope of the next catch at this stop: every
## throw made there in the run, missed or not, stirs the place. Never for
## the screen, which shows no chances (docs/arquitetura.md, section 2).
func hold_chance() -> float:
	var balance := _content.balance()
	var throws := state.facts.count(FactTypes.HOOK_THROWN, {"stop": current_stop()})
	return clampf(balance.hook_hold_chance + balance.hook_hold_step * throws, 0.0, 1.0)


## What is on the rope that is out (SNAG or ALIVE), or &"" when none is.
func held_by() -> StringName:
	var hold := _hold()
	return StringName(hold.args["by"]) if hold != null else &""


## The find on the rope that is out, or &"" when none is.
func held_find() -> StringName:
	var hold := _hold()
	return StringName(hold.args["find"]) if hold != null else &""


## Whether the carriage still has its hook: one torn away is replaced at the
## refuge.
func has_hook() -> bool:
	return not _since_refuge(FactTypes.HOOK_LOST)


## Whether the rope hurt the player's hand since the refuge, where it heals.
func hand_is_hurt() -> bool:
	return _since_refuge(FactTypes.HAND_HURT)


## The oil left in the lantern, which leaves the refuge full: each road burns its
## length both ways, each search of a stop its own oil (card #57), and the lit
## lantern burns it by the time out (card #92); an impostor riding inside may
## take some (card #96), and the player may give some at the door (card #89).
## The screen asks flame() instead.
func oil_left() -> int:
	return maxi(0, state.oil)


## How far, how long and how dark the expedition has been since the refuge (card
## #92): the length of its roads and the time out in the region, both counted
## RegionDef.dark_strain_factor times over with the lantern out. Never the oil
## burned: sparing it in the dark would lower what brings the knocks. What the
## knock of each road reads (card #94), not the screen.
func expedition_strain() -> float:
	var balance := _content.balance()
	if balance == null:
		return 0.0
	var region := _content.region(state.region)
	var dark := region.dark_strain_factor if region != null else 1.0
	var lengths := 0.0
	for fact: Fact in _facts_since(FactTypes.REFUGE_RETURNED):
		if fact.type == FactTypes.ROAD_TRAVELLED:
			# A road gone from the catalog was still a road, of one length.
			var road := _content.road(StringName(fact.args["road"]))
			var length := road.length if road != null else 1
			lengths += length * (dark if StringName(fact.args.get("lit", FactTypes.LIT)) == FactTypes.DARK else 1.0)
	var steps := state.steps_out - state.steps_dark + state.steps_dark * dark
	return lengths * balance.strain_per_length + steps / (60.0 * PassTime.STEPS_PER_SECOND) * balance.strain_per_minute


## Whether the lantern burns: while the player keeps it lit and it has oil, or
## the last drop of a search or a gift, which lights the rest of the visit. An
## impostor inside may put it out on the road: it stays out until the next one,
## whatever the player does (card #96).
func lantern_burns() -> bool:
	return state.lantern_lit and (state.oil > 0 or state.last_drop) and not _snuffed_this_visit()


## Whether the player can light the lantern now: it is out, holds oil, and no
## impostor's harm keeps it out until the next road.
func can_light_lantern() -> bool:
	return state.oil > 0 and not lantern_burns() and not _snuffed_this_visit()


## How the flame burns now, from the share of the lantern burned (BalanceDef
## thresholds). The last drop burning at a stop is a dying flame, not one out.
func flame() -> StringName:
	var balance := _content.balance()
	if balance == null or not lantern_burns():
		return FLAME_OUT
	var burned := float(balance.lantern_oil - oil_left()) / balance.lantern_oil
	if burned >= balance.flame_dying_from:
		return FLAME_DYING
	if burned >= balance.flame_low_from:
		return FLAME_LOW
	return FLAME_FULL


func _last_action_this_encounter(visitor_id: StringName) -> StringName:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE or visitor.actions_taken == 0:
		return &""
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if fact.type == FactTypes.INVESTIGATED and fact.args.get("visitor") == visitor_id:
			return StringName(fact.args["action"])
	return &""


func _answer_door(visitor_id: StringName, fact_type: StringName, new_place: StringName) -> bool:
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.OUTSIDE:
		return false
	if new_place != VisitorInstance.AWAY and not has_room(new_place):
		return false
	var gift := offered_prop(visitor_id) if new_place != VisitorInstance.AWAY else null
	visitor.place = new_place
	_record(fact_type, {"visitor": visitor_id})
	_leave_out(FactTypes.VISITOR_IGNORED if fact_type == FactTypes.VISITOR_IGNORED else FactTypes.LEFT_OUT)
	if gift != null:
		_collect_prop(gift)
	return true


# Ignoring is pretending nobody is in (card #98): the visitor decides alone,
# from the ignored generator (section 6), what to do. Two numbers each time,
# whatever comes out, so the generator moves the same. A newer plan takes the
# place of one still to come: one ignored visitor at a time, like the knocks.
func _ignore(visitor_id: StringName) -> bool:
	if not _answer_door(visitor_id, FactTypes.VISITOR_IGNORED, VisitorInstance.AWAY):
		return false
	var balance := _content.balance()
	var rng := state.rngs.get_rng(RunRngs.IGNORED)
	var plan := ignored_plan_for(rng.randf(), balance)
	var delay := rng.randf()
	_forget_ignored()
	match plan:
		RunState.IGNORED_WAIT, RunState.IGNORED_WINDOW:
			var seconds := lerpf(balance.ignored_return_least, balance.ignored_return_most, delay)
			_plan_ignored(visitor_id, plan, maxi(1, roundi(seconds * PassTime.STEPS_PER_SECOND)))
		RunState.IGNORED_LATER:
			_resent(state.visitors[visitor_id])
		RunState.IGNORED_LEAVE:
			_maybe_stow_away(visitor_id)
	return true


# Whoever would leave may climb onto the roof instead (card #99), human or
# impostor, from the stowaway generator (section 6). Two numbers each time,
# whatever comes out, so the generator moves the same. Not at the refuge, the
# safe zone (card #97); one at a time; and once found, not again in this
# expedition, or each holding would be another chance.
func _maybe_stow_away(visitor_id: StringName) -> void:
	var balance := _content.balance()
	var rng := state.rngs.get_rng(RunRngs.STOWAWAY)
	var roll := rng.randf()
	var delay := rng.randf()
	if balance == null or state.region == &"" or stowaway() != &"" or not chance_holds(roll, balance.stowaway_chance):
		return
	for fact: Fact in _facts_since(FactTypes.REGION_ENTERED):
		if fact.type == FactTypes.STOWAWAY_CLIMBED and fact.args.get("visitor") == visitor_id:
			return
	state.visitors[visitor_id].place = VisitorInstance.ON_ROOF
	state.next_noise = _noise_after(state.time_of_day, delay)
	_record(FactTypes.STOWAWAY_CLIMBED, {"visitor": visitor_id})


func _noise_after(time: int, roll: float) -> int:
	var balance := _content.balance()
	# With no balance to say how often, they keep quiet.
	if balance == null:
		return RunState.NO_NOISE
	return time + maxi(1, roundi(lerpf(balance.noise_least, balance.noise_most, roll) * PassTime.STEPS_PER_SECOND))


# The noise falls and the next one is drawn, from when this one fell and not
# from now, so a long step hears what many short ones hear.
func _make_noise() -> void:
	var rng := state.rngs.get_rng(RunRngs.STOWAWAY)
	var which := RunState.NOISES[rng.randi_range(0, RunState.NOISES.size() - 1)]
	state.next_noise = _noise_after(state.next_noise, rng.randf())
	_record(FactTypes.STOWAWAY_HEARD, {"visitor": stowaway(), "noise": which})


# The one called takes the place of a knock the road drew, as the rope's does:
# never two knocks without a road between them.
func _call_stowaway(visitor_id: StringName) -> bool:
	if not can_call_stowaway() or visitor_id != stowaway():
		return false
	state.next_noise = RunState.NO_NOISE
	state.next_knock = RunState.NO_KNOCK
	state.visitors[visitor_id].knock_again()
	_record(FactTypes.VISITOR_KNOCKED, {"visitor": visitor_id})
	return true


# The camp is the safe zone (card #97): they jump off before it, unseen, and are
# out in the world again.
func _lose_stowaway() -> void:
	state.next_noise = RunState.NO_NOISE
	if stowaway() != &"":
		state.visitors[stowaway()].place = VisitorInstance.AWAY


func _plan_ignored(visitor_id: StringName, plan: StringName, steps: int) -> void:
	state.ignored = visitor_id
	state.ignored_plan = plan
	state.ignored_due = state.time_of_day + steps


# The plan stays where the visitor was: whoever the carriage leaves, by a road,
# back to the refuge or into a new day, does nothing more today.
func _forget_ignored() -> void:
	state.ignored = &""
	state.ignored_plan = &""
	state.ignored_due = RunState.NOTHING_DUE


# The ignored plan's time came. One who waited knocks again, unless someone
# else took the door. One who went round to the window looks in: at a covered
# window they find nobody and go; at an uncovered one they see the player, the
# pretending falls, and they stay a while at the glass, resentful. The window
# is no way in (Decidido): they stay away.
func _ignored_due() -> void:
	var visitor_id := state.ignored
	var plan := state.ignored_plan
	_forget_ignored()
	var visitor: VisitorInstance = state.visitors.get(visitor_id)
	if visitor == null or visitor.place != VisitorInstance.AWAY:
		return
	# The refuge is the safe zone (card #97): the door stands open and the player
	# walks outside, so whoever was ignored there only leaves.
	if state.region == &"":
		return
	match plan:
		RunState.IGNORED_WAIT:
			# The siege's crowd is the only way to the door while it lasts (#49).
			if visitor_at_door() == &"" and not siege_active():
				visitor.knock_again()
				_record(FactTypes.VISITOR_KNOCKED, {"visitor": visitor_id})
				_perceived = true
		RunState.IGNORED_WINDOW:
			var balance := _content.balance()
			# With no balance to say how long a face stays, the visitor just leaves.
			if state.window_covered or balance == null:
				return
			_plan_ignored(visitor_id, RunState.IGNORED_AT_WINDOW, maxi(1, roundi(balance.window_face_seconds * PassTime.STEPS_PER_SECOND)))
			_record(FactTypes.VISITOR_AT_WINDOW, {"visitor": visitor_id})
			_resent(visitor)
			if state.post == RunState.POST_WINDOW:
				_look_at_face()
			_perceived = true
		RunState.IGNORED_AT_WINDOW:
			_perceived = true


# A deceived visitor holds it against the player (card #98): the grudge wears
# the patience as the time does away from the door, so never below what the
# actions of N still need in a new encounter (_wear). A visitor the time never
# wears bears none, and with no balance there is no grudge to bear.
func _resent(visitor: VisitorInstance) -> void:
	var def := _content.visitor(visitor.visitor_id)
	var balance := _content.balance()
	var per_point := _steps_per_point(def) if def != null else 0
	if per_point <= 0 or balance == null:
		return
	var left := def.patience * per_point - visitor.patience_spent * per_point - visitor.worn_steps
	visitor.worn_steps += clampi(left - _reserve_steps(def, 0) - 1, 0, balance.ignored_grudge * per_point)


# Looking at the face through the glass shows what the open gap shows (card
# #98), for nothing: the visitor is not answering, and the player only looks.
# The quirks of a human show the same way. Not part of the door's N/M (decided
# by Matheus on 18/12), as the silence of card #96 is not: it comes after the
# door.
func _look_at_face() -> void:
	var visitor_id := face_at_window()
	if visitor_id == &"":
		return
	for tell_id: StringName in _tells_of(state.visitors[visitor_id]):
		if _reveals(tell_id, DOOR_GAP) and _weather_shows(tell_id):
			_see_tell(visitor_id, tell_id)


# Letting the cloth down shuts out a face at the window: they no longer see the
# player, and go. The face is at the right window, so the left one's cloth (card
# #127) only goes up and down.
func _cover_window(covered: bool, left: bool) -> bool:
	if left:
		var changed := state.left_window_covered != covered
		state.left_window_covered = covered
		return changed
	if state.window_covered == covered:
		return false
	state.window_covered = covered
	if covered and face_at_window() != &"":
		_forget_ignored()
	return true


# Whether this search of a stop looks through the right window: one with no
# post of its own is taken where the stop is seen, the window (InvestigationDef.post).
static func _through_window(action: InvestigationDef) -> bool:
	return action.post == &"" or action.post == RunState.POST_WINDOW


# Held against one who forces it, the door gives if the player pressed too
# little: the visitor is in, with no room asked, as when the patience runs out.
func _hold_door(visitor_id: StringName, presses: int) -> bool:
	if presses < 0 or not _answer_door(visitor_id, FactTypes.DOOR_HELD, VisitorInstance.AWAY):
		return false
	if presses < presses_to_hold(visitor_id):
		state.visitors[visitor_id].place = VisitorInstance.INSIDE
		_record(FactTypes.DOOR_FORCED, {"visitor": visitor_id})
	else:
		_maybe_stow_away(visitor_id)
	return true


# The action happens even when it is the one that ends the patience: what it
# showed was seen as the visitor went.
func _investigate(visitor_id: StringName, action_id: StringName) -> bool:
	var cost := action_cost(visitor_id, action_id)
	if cost < 0:
		return false
	# Raised at the visitor it is a light, not a dark lantern (card #92); with none
	# to light it still reveals, so N holds (decided by Leonardo on 17/12).
	if action_id == LANTERN:
		_light_lantern()
	_take_action(visitor_id, action_id, cost)
	_reveal_and_bear(visitor_id, action_id)
	return true


# An option of the talk: one that costs patience is its action, recorded as
# that investigation first, so the walk back from a leaving finds it (card
# #74); then the option itself, with its tone, and what the action shows. The
# oil given sends the visitor away satisfied, human or impostor.
func _choose(visitor_id: StringName, choice_id: StringName) -> bool:
	var cost := choice_cost(visitor_id, choice_id)
	if cost < 0:
		return false
	var option := _content.choice(choice_id)
	if option.effect == ChoiceDef.GIVE_ITEM:
		var page := offered_prop(visitor_id)
		if page == null or page.find.show_piece != &"page" or not investigated_this_encounter(visitor_id, DOOR_GAP):
			return false
		for slot: int in state.cargo.size():
			var payment := _content.find(StringName(state.cargo[slot]["find"]))
			if payment == null or payment.page_trade != option:
				continue
			state.cargo.remove_at(slot)
			state.visitors[visitor_id].place = VisitorInstance.AWAY
			_record(FactTypes.QUESTION_ASKED, {"visitor": visitor_id, "question": choice_id, "tone": StringName(option.tone)})
			_record(FactTypes.ITEM_GIVEN, {"visitor": visitor_id, "choice": choice_id, "find": payment.id})
			_leave_out()
			_collect_prop(page)
			return true
		return false
	var action := _action_of(option)
	if action != null:
		_take_action(visitor_id, action.id, cost)
	_record(FactTypes.QUESTION_ASKED, {"visitor": visitor_id, "question": choice_id, "tone": StringName(option.tone)})
	var reply := option.next
	if reply != null and reply.slip_tell != null and reply.slip_tell.needs_dialogue_branch:
		var visitor: VisitorInstance = state.visitors[visitor_id]
		if visitor.tells.has(reply.slip_tell.id) and (not reply.slip_page_keys.is_empty() or (reply.tells_mania and accused_by(visitor_id) != &"")):
			_see_tell(visitor_id, reply.slip_tell.id)
	if option.opening:
		_record(FactTypes.OPENED_UP, {"visitor": visitor_id})
	if action != null:
		_reveal_and_bear(visitor_id, action.id)
	elif StringName(option.effect) == ChoiceDef.GIVE_OIL:
		var prop := offered_prop(visitor_id)
		state.visitors[visitor_id].place = VisitorInstance.AWAY
		_spend_oil(option.oil, true)
		_record(FactTypes.OIL_GIVEN, {"visitor": visitor_id, "choice": choice_id})
		_leave_out()
		if prop != null and prop.trade.id == choice_id:
			_collect_prop(prop)
	return true


# The two at the door are answered as one (card #196): whoever is let in, held, ignored,
# sent off or gone, the other stays outside, having seen it. With the one at the gap
# ignored, nobody answered either. After the fact that did it.
func _leave_out(how := FactTypes.LEFT_OUT) -> void:
	var beside := visitor_beside()
	if beside == &"":
		return
	state.visitors[beside].place = VisitorInstance.AWAY
	_record(how, {"visitor": beside})


# The patience is one for the two (card #196): what one spends, in points or in steps of
# the time, the other loses too. It never sends off the one beside, whom the player is not
# looking at, and leaves them what N needs (_reserve_steps), as the time does away from
# the door: turned to at last, they can still be judged.
func _share_patience(points: int, steps: int) -> void:
	var beside := visitor_beside()
	var def := _content.visitor(beside) if beside != &"" else null
	if def == null:
		return
	var visitor := state.visitors[beside]
	var per_point := _steps_per_point(def)
	if per_point <= 0 or _content.balance() == null:
		visitor.patience_spent += clampi(points, 0, maxi(0, def.patience - visitor.patience_spent - 1))
		return
	var left := def.patience * per_point - visitor.patience_spent * per_point - visitor.worn_steps
	var kept := _reserve_steps(def, visitor.actions_taken)
	visitor.worn_steps += clampi(points * per_point + steps, 0, maxi(0, left - kept - 1))


func _turn_to(visitor_id: StringName) -> bool:
	var at_door := visitor_at_door()
	if visitor_id == &"" or at_door == &"" or visitor_beside() != visitor_id:
		return false
	state.visitors[at_door].place = VisitorInstance.BESIDE
	state.visitors[visitor_id].place = VisitorInstance.OUTSIDE
	return true


func _take_action(visitor_id: StringName, action_id: StringName, cost: int) -> void:
	var visitor: VisitorInstance = state.visitors[visitor_id]
	visitor.actions_taken += 1
	visitor.patience_spent += cost
	_share_patience(cost, 0)
	_record(FactTypes.INVESTIGATED, {"visitor": visitor_id, "action": action_id})


# What the action shows, then the visitor leaves if it spent the last patience.
func _reveal_and_bear(visitor_id: StringName, action_id: StringName) -> void:
	var visitor: VisitorInstance = state.visitors[visitor_id]
	for tell_id: StringName in _tells_of(visitor):
		if _reveals(tell_id, action_id) and _weather_shows(tell_id):
			_see_tell(visitor_id, tell_id)
	if _out_of_patience(visitor, _content.visitor(visitor_id)):
		_send_away(visitor)


# Actions and time draw on the same patience (card #91): in steps of the
# visitor's pace when the time wears them, in points when it does not.
func _out_of_patience(visitor: VisitorInstance, def: VisitorDef) -> bool:
	var per_point := _steps_per_point(def)
	if per_point <= 0:
		return visitor.patience_spent >= def.patience
	return visitor.patience_spent * per_point + visitor.worn_steps >= def.patience * per_point


# A human leaves and an impostor forces the door, by an action or by the time; one who does
# not know they are one leaves too (card #196).
func _send_away(visitor: VisitorInstance) -> void:
	if _harmful(visitor):
		var prop := offered_prop(visitor.visitor_id)
		visitor.place = VisitorInstance.INSIDE
		_record(FactTypes.DOOR_FORCED, {"visitor": visitor.visitor_id})
		_leave_out()
		if prop != null:
			_collect_prop(prop)
	else:
		visitor.place = VisitorInstance.AWAY
		_record(FactTypes.VISITOR_LEFT, {"visitor": visitor.visitor_id})
		_leave_out()


# The PassTime steps that wear one point of this visitor's patience, or 0 when
# the time does not wear them.
static func _steps_per_point(def: VisitorDef) -> int:
	return maxi(0, roundi(def.seconds_per_patience * PassTime.STEPS_PER_SECOND))


# An impostor shows the creature tells drawn for it and does not copy the
# quirks of the person it imitates; a human shows only the quirks.
func _tells_of(visitor: VisitorInstance) -> Array[StringName]:
	if visitor.nature == VisitorInstance.IMPOSTOR:
		return visitor.tells
	# A visitor the catalog no longer has (a run saved before it changed) shows
	# nothing, rather than breaking whoever looks.
	var def := _content.visitor(visitor.visitor_id)
	return ids_of(def.quirks) if def != null else [] as Array[StringName]


## The ids of these definitions, each once, in id order. Empty references are
## catalog errors, which the game only logs, so they are skipped here.
static func ids_of(defs: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	for def: Resource in defs:
		if def != null and not ids.has(def.get(&"id")):
			ids.append(def.get(&"id"))
	return _sorted(ids)


# A tell is seen for the first time only once in the run.
func _see_tell(visitor_id: StringName, tell_id: StringName) -> void:
	if not seen_tells(visitor_id).has(tell_id):
		_record(FactTypes.TELL_SEEN, {"visitor": visitor_id, "tell": tell_id})


# Rain that does not wet needs rain to fall (card #90).
func _weather_shows(tell_id: StringName) -> bool:
	var tell := _content.tell(tell_id)
	return tell == null or not tell.needs_rain or state.weather != RunState.WEATHER_DRY


func _reveals(tell_id: StringName, action_id: StringName) -> bool:
	var tell := _content.tell(tell_id)
	if tell == null or tell.needs_dialogue_branch:
		return false
	for action: InvestigationDef in tell.revealed_by:
		if action != null and action.id == action_id:
			return true
	return false


# Back from the refuge too, as before the map existed, so the door's rules keep
# their fixed point while the flow card (#51) decides when the run is there.
func _return_to_refuge() -> bool:
	if not can_return_to_refuge():
		return false
	_let_go()
	var returned := state.region != &""
	# At the refuge already, the carriage goes nowhere: nobody is left behind.
	if returned:
		_leave_behind()
		_abandon_crowd()
	state.next_knock = RunState.NO_KNOCK
	_forget_ignored()
	_lose_stowaway()
	_end_bow()
	state.pursuit = Pursuit.new()
	state.lookout = Lookout.new()
	state.region = &""
	state.map_node = &""
	_fill_lantern()
	_record(FactTypes.REFUGE_RETURNED)
	_check_rules(Checkpoints.REFUGE_RETURN)
	if returned and not run_ended():
		_ask_for_food()
	return true


# REGION_ENTERED is already persistent and unique by ordinal. A return at
# the gate counts too: it spent the expedition, even without a road.
func _ask_for_food() -> void:
	var balance := _content.balance()
	var trip := _expedition()
	if trip == 0 or balance == null or balance.first_keepsake.is_empty():
		return
	var token := balance.first_keepsake if trip == 1 else ""
	var owner := ""
	var place := "camp" if has_show_piece(&"page") else "door"
	if trip > 1:
		for fact: Fact in _facts_since(FactTypes.REGION_ENTERED):
			if fact.type == FactTypes.RINGMASTER_TOOK:
				token = "hunger.button"
				owner = String(fact.args["visitor"])
				place = String(fact.args["place"])
				break
	_record(FactTypes.HUNGER_DUE, {"expedition": str(trip), "keepsake": token, "owner": owner, "place": place})
	hunger = state.facts.last()


## The lamp and glove are left beside the first meal. Both stay behind
## when the player chooses neither. They never displace cargo.
func can_graft() -> bool:
	return graft == &"" and can_set_out() and _expedition() == 1 \
			and state.facts.count(FactTypes.CARRIAGE_ATE, {"expedition": "1"}) == 1


## The first meal is scripted. A fallen belonging never occupies a cargo slot.
## The default is stable by category, then hold order or visitor id.
func meals() -> Array[String]:
	var offers: Array[String] = []
	if hunger == null:
		return offers
	var groups := {"keepsake": [], "cargo": [], "visitor": []}
	if hunger.args["keepsake"] != "":
		groups["keepsake"].append("keepsake")
	if hunger.args["expedition"] != "1":
		for slot: int in state.cargo.size():
			var found := _content.find(StringName(state.cargo[slot]["find"]))
			if found != null and found.feeds_carriage:
				groups["cargo"].append("cargo:" + str(slot))
		for id: StringName in at_fire():
			groups["visitor"].append("visitor:" + String(id))
	for category: String in _content.balance().meal_order:
		offers.append_array(groups[category])
	return offers


func _feed(command: FeedCarriage) -> bool:
	if hunger == null or command.expedition != hunger.args["expedition"] or state.region != &"":
		return false
	var choices := meals()
	var offer := command.offer
	if command.delegate:
		# Confirm the very outcome shown, even if the caller held an old prompt.
		if offer != (choices[0] if not choices.is_empty() else ""):
			return false
		if choices.is_empty():
			hunger = null
			_end_run(FactTypes.STARVED)
			return true
	if not choices.has(offer):
		return false
	var meal := {"expedition": command.expedition, "item": "", "visitor": "", "origin": "", "owner": ""}
	if offer == "keepsake":
		meal["item"] = hunger.args["keepsake"]
		meal["origin"] = hunger.args["place"]
		meal["owner"] = hunger.args["owner"]
	elif offer.begins_with("cargo:"):
		var slot := offer.get_slice(":", 1).to_int()
		var item: Dictionary = state.cargo.pop_at(slot)
		meal["item"] = item["find"]
		meal["origin"] = item["stop"]
		meal["owner"] = item["owner"]
	else:
		var id := StringName(offer.trim_prefix("visitor:"))
		meal["visitor"] = String(id)
		meal["origin"] = String(state.visitors[id].place)
		state.visitors[id].place = VisitorInstance.LOST
	hunger = null
	_record(FactTypes.CARRIAGE_ATE, meal)
	return true


func _choose_traveller(visitor_id: StringName, place: StringName) -> bool:
	if not can_choose_traveller(visitor_id, place):
		return false
	# One who stays keeps the place the last ride left them in: at_fire still
	# finds them, and travellers leaves them out by the fact.
	if place != ChooseTraveller.STAYS:
		state.visitors[visitor_id].place = place
	_record(FactTypes.TRAVELLER_CHOSEN, {"visitor": visitor_id, "place": place})
	return true


func _decide_night(visitor_id: StringName, choice: StringName) -> bool:
	if visitor_id == &"" or who_asks() != visitor_id or choice == night_choice() \
			or not [DecideNight.STAYS, DecideNight.GOES].has(choice):
		return false
	# Whoever goes away takes no seat.
	if choice == DecideNight.GOES:
		_choose_traveller(visitor_id, ChooseTraveller.STAYS)
	_record(FactTypes.NIGHT_DECIDED, {"visitor": visitor_id, "choice": choice})
	return true


# Each impostor at the fire, in id order, goes and takes one of the humans still
# there, drawn; with no human left, they go alone. The one who asked and was told to go
# (card #196) is off before it, and takes nobody.
func _spend_last_night() -> bool:
	if not can_spend_last_night():
		return false
	_send_off_who_asked()
	var humans: Array[StringName] = []
	var impostors: Array[StringName] = []
	for id: StringName in at_fire():
		(impostors if state.visitors[id].nature == VisitorInstance.IMPOSTOR else humans).append(id)
	_impostors_take(impostors, humans)
	_end_run(FactTypes.LAST_NIGHT)
	return true


func _send_off_who_asked() -> void:
	var asked := who_asks()
	if asked != &"" and night_choice() == DecideNight.GOES:
		state.visitors[asked].place = VisitorInstance.LOST


# Each impostor shows and goes, taking one of the humans left, drawn.
func _impostors_take(impostors: Array[StringName], humans: Array[StringName]) -> void:
	var rng := state.rngs.get_rng(RunRngs.NIGHT)
	for id: StringName in impostors:
		state.visitors[id].place = VisitorInstance.LOST
		_record(FactTypes.IMPOSTOR_REVEALED, {"visitor": id})
		if humans.is_empty():
			continue
		var taken := humans[rng.randi_range(0, humans.size() - 1)]
		humans.erase(taken)
		state.visitors[taken].place = VisitorInstance.LOST
		_record(FactTypes.VISITOR_TAKEN, {"visitor": taken, "by": id})


# The only place a run ends, whatever ended it.
func _end_run(how: StringName) -> void:
	_perceived = true
	_record(FactTypes.RUN_ENDED, {"ending": how})


func _enter_region(region_id: StringName) -> bool:
	# Asked at the refuge, it is the map of the expedition about to start.
	var map := _map_of(region_id)
	if not can_set_out() or map == null or map.entry == null:
		return false
	_send_off_who_asked()
	_draw_world(region_id)
	_leave_with_lantern()
	state.region = region_id
	state.map_node = map.entry.id
	_record(FactTypes.REGION_ENTERED, {"region": region_id})
	# After region_entered, so whoever is left knocking was turned away in this
	# expedition and does not knock again in it.
	_leave_behind()
	_forget_ignored()
	_check_rules(Checkpoints.REGION_ENTER)
	if _expedition() > 2 and _pursuit_start() > 0:
		_appear(_pursuit_start())
	_check_stop_arrival()
	return true


# The whole region at once, in id order, from the region's own generator
# (section 6): what a point holds never depends on the order the player visits
# or hears of them, nor on the other regions. Drawn again on each entry and on
# load, it fills only what is missing: the same sequence gives every rumor the
# same roll, so the truths already drawn stay, and a rumor the content added
# after the draw gets the one a new run would. The finds of the stops come after
# the rumors, since a rumor decides the find it speaks of; that find takes its
# roll all the same, so tying it to a rumor moves no other. A rumor the content
# added about a find this run had already drawn tells what was drawn.
func _draw_world(region_id: StringName) -> void:
	if not state.regions.has(region_id):
		state.regions[region_id] = RegionInstance.new(region_id)
	var world := state.regions[region_id]
	var rng := RunRngs.for_region(state.run_seed, region_id)
	for rumor: RumorDef in _content.rumors_of(region_id):
		var roll := rng.randf()
		if not world.rumor_truths.has(rumor.id):
			var truth: bool = chance_holds(roll, rumor.true_chance)
			if rumor.find != null and rumor.node != null and rumor.node.stop != null:
				truth = world.finds.get(rumor.node.stop.id, {}).get(rumor.find.id, truth)
			world.rumor_truths[rumor.id] = truth
	for stop: StopDef in _stops_of(_content.region(region_id)):
		if not world.finds.has(stop.id):
			world.finds[stop.id] = {}
		var drawn := world.finds[stop.id]
		for entry: StopFindDef in _finds_of(stop):
			# Fixed bonus caches must not shift the region's draws, including the siege.
			if entry.find.arm_keeps > 0:
				drawn[entry.find.id] = true
				continue
			var lies_there := chance_holds(rng.randf(), entry.chance)
			var rumor := _content.rumor_of_find(stop.id, entry.find.id)
			if rumor != null:
				lies_there = world.rumor_truths.get(rumor.id, false)
			if not drawn.has(entry.find.id):
				drawn[entry.find.id] = lies_there
	_draw_siege(world, rng)


# Last of the world, so the finds and rumors of a seed are what they were before
# the siege (card #49). The roll is always drawn, and a region that already has
# its stop keeps it. Maps that go only forward place their own (MapDef.besieged, card
# #176), and leave this one unread.
func _draw_siege(world: RegionInstance, rng: RandomNumberGenerator) -> void:
	var region := _content.region(world.region_id)
	var stops := _stops_of(region)
	var roll := rng.randf()
	if world.siege_stop != &"" or region == null or not region.mechanic is SiegeDef or stops.is_empty():
		return
	world.siege_stop = stops[mini(floori(roll * stops.size()), stops.size() - 1)].id


## Whether a roll in [0, 1] falls within this chance. randf() can return 1.0,
## so a chance of 1.0 always holds and one of 0.0 never does.
static func chance_holds(roll: float, chance: float) -> bool:
	return chance >= 1.0 or roll < chance


# Setting off (card #156): what was at the point stays behind and the road's
# length is paid. Everything the other end brings waits for _arrive.
func _travel(road_id: StringName) -> bool:
	var road := _content.road(road_id)
	var map := _map_of(state.region)
	var from := state.map_node
	var to := _far_end(road) if road != null else &""
	if to == &"":
		return false
	_let_go()
	_leave_behind()
	_abandon_crowd()
	_forget_ignored()
	var on_the_way := state.next_knock
	state.next_knock = RunState.NO_KNOCK
	_leave_with_lantern()
	# A lantern an impostor put out burns again on the next road (card #96), so
	# only the player's own dark and an empty lantern make a dark road.
	var lit := FactTypes.LIT if state.lantern_lit and state.oil > 0 else FactTypes.DARK
	var balance := _content.balance()
	_spend_oil(road.length * balance.oil_per_length if balance != null else 0, false)
	state.road = road_id
	state.road_to = to
	state.road_steps = maxi(1, road.seconds * PassTime.STEPS_PER_SECOND)
	state.road_left = state.road_steps
	state.road_lit = lit == FactTypes.LIT
	_crossing += 1
	_eye_used = false
	_record(FactTypes.ROAD_TAKEN, {"road": road_id, "from": from, "lit": lit})
	# The stretch to a crossroads is part of what comes next: it gains nothing on him, and
	# whoever was about to knock does it there.
	if road.length == 0:
		if on_the_way != RunState.NO_KNOCK:
			state.next_knock = maxi(on_the_way, state.time_of_day + state.road_steps + 1)
		return true
	if _brings_the_first_knock(to):
		_draw_knock(road_id, state.road_lit)
	_leave_ringmaster_behind(map.entry != null and map.entry.id == to)
	if graft == ChooseGraft.LAMP:
		_be_seen()
	return true


# The time brought the carriage to the other end. It stands there before anything
# is recorded, so whoever hears of the arrival finds it arrived.
func _arrive() -> void:
	var road_id := state.road
	var from := state.map_node
	var lit := state.road_lit
	state.map_node = state.road_to
	state.road = &""
	state.road_to = &""
	state.road_steps = 0
	state.road_left = 0
	state.road_lit = false
	_perceived = true
	_record(FactTypes.ROAD_TRAVELLED, {"road": road_id, "from": from, "to": state.map_node, "lit": FactTypes.LIT if lit else FactTypes.DARK})
	# With no oil left it is dark, whether the road or whoever rides took the last.
	# Before the knock: what they do to the lantern is dark for it too.
	# The stretch to a crossroads is the start of the next road, not one more: what a road
	# costs is not asked twice (docs/arquitetura.md, section 17).
	var road := _content.road(road_id)
	if road == null or road.length > 0:
		_journey(road_id, lit and oil_left() > 0)
		if not _knock_came_on_the_way():
			_draw_knock(road_id, lit and oil_left() > 0 and not _snuffed_this_visit())
	_check_stop_arrival()


## The chance that the next road brings someone to knock (card #94): the
## expedition's strain and the dark make it likelier (docs/brainstorm.md, "O
## custo do escuro"). The three chances of a road read the light it was taken in
## (card #156), or lighting the lantern on its last second would undo its dark.
func knock_chance(lit := lantern_burns()) -> float:
	var balance := _content.balance()
	if balance == null:
		return 0.0
	var chance := minf(balance.knock_chance + balance.knock_chance_per_strain * expedition_strain(), balance.knock_chance_most)
	if not lit:
		var region := _content.region(state.region)
		chance *= region.dark_knock_factor if region != null else 1.0
	return minf(chance, 1.0)


## The chance that this road, taken from here, loses each one riding the step
## (card #96): the longer the road and the expedition, the likelier, and more in
## the dark. The same for a human and an impostor.
func step_loss_chance_on(road_id: StringName, lit := lantern_burns()) -> float:
	var balance := _content.balance()
	var road := _content.road(road_id)
	if balance == null:
		return 0.0
	var length := road.length if road != null else 1
	var chance := minf(balance.step_loss_chance + balance.step_loss_per_length * length + balance.step_loss_per_strain * expedition_strain(), balance.step_loss_most)
	if not lit:
		chance *= balance.step_loss_dark_factor
	return minf(chance, 1.0)


## The chance that an impostor riding inside does some small harm on the next
## road (card #96): more in the dark, as docs/brainstorm.md, "O custo do
## escuro", has it.
func mischief_chance(lit := lantern_burns()) -> float:
	var balance := _content.balance()
	if balance == null:
		return 0.0
	var chance := balance.mischief_chance
	if not lit:
		chance *= balance.mischief_dark_factor
	return minf(chance, 1.0)


# What a road befalls those who ride with the carriage (card #96), in id order,
# from the journey generator alone (section 6). Each one draws two rolls whatever
# their nature and place, and every harm reads the lantern and the oil as the
# road found them, so what happens to one never depends on what the others are:
# one impostor putting the lantern out does not darken the next one's chance.
# Read after the road is recorded: its oil is burned, its length counts for the
# strain, and a lantern put out at the last stop burns again.
func _journey(road_id: StringName, lit: bool) -> void:
	var balance := _content.balance()
	var rng := state.rngs.get_rng(RunRngs.JOURNEY)
	var loss := step_loss_chance_on(road_id, lit)
	var mischief := mischief_chance(lit)
	# Not lantern_burns: whoever put it out just before arriving would light it
	# again at the stop, out of the impostor's reach.
	var burning := lit
	var had_oil := oil_left() > 0
	var on_step := travellers(VisitorInstance.ON_STEP)
	var inside := travellers(VisitorInstance.INSIDE)
	var new_here := _boarded_on_this_road()
	for def: VisitorDef in _content.visitors():
		if not (on_step.has(def.id) or inside.has(def.id)) or new_here.has(def.id):
			continue
		var roll := rng.randf()
		var which := rng.randf()
		var visitor := state.visitors[def.id]
		if on_step.has(def.id) and chance_holds(roll, loss):
			visitor.place = VisitorInstance.LOST
			var how := FactTypes.VISITOR_FLED if _harmful(visitor) else FactTypes.VISITOR_FELL
			_record(how, {"visitor": def.id})
		elif inside.has(def.id) and _harmful(visitor) and balance != null and chance_holds(roll, mischief):
			_harm(def.id, chance_holds(which, balance.mischief_snuff_share), burning, had_oil)


# Who got on since the carriage set off. The first knock comes on the road (card #181), and
# the first lesson does not punish an answer given seconds before the end of it: they
# pay from the next road on, as whoever boards at a stop.
func _boarded_on_this_road() -> Array[StringName]:
	var ids: Array[StringName] = []
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == FactTypes.ROAD_TAKEN:
			break
		if entries[i].type in [FactTypes.DOOR_OPENED, FactTypes.DOOR_FORCED, FactTypes.VISITOR_CLIMBED]:
			ids.append(StringName(entries[i].args["visitor"]))
	return ids


# Putting out a lantern the road found out does nothing, so that harm takes oil
# instead; with no oil left either, there is nothing to harm, and no fact says
# otherwise. Oil taken past the last drop is nothing: oil_left() stops at zero.
func _harm(visitor_id: StringName, snuff: bool, burning: bool, had_oil: bool) -> void:
	if snuff and burning:
		_record(FactTypes.LANTERN_SNUFFED, {"visitor": visitor_id})
	elif had_oil:
		_spend_oil(_content.balance().mischief_oil, false)
		_record(FactTypes.OIL_TAKEN, {"visitor": visitor_id})


# Driving off from someone knocking is pretending nobody knocked: they are left
# behind, ignored (card #94). A run saved before the knocks may have several.
func _leave_behind() -> void:
	var at_door := visitor_at_door()
	while at_door != &"":
		_answer_door(at_door, FactTypes.VISITOR_IGNORED, VisitorInstance.AWAY)
		at_door = visitor_at_door()


# Riding off from the siege leaves whoever waited in the crowd (card #49). Asked
# after _leave_behind, so the one at the door is ignored and not abandoned.
func _abandon_crowd() -> void:
	for visitor_id: StringName in crowd():
		_record(FactTypes.VISITOR_ABANDONED, {"visitor": visitor_id})


func _call_from_crowd(visitor_id: StringName) -> bool:
	if not (can_call_from_crowd() and crowd().has(visitor_id)):
		return false
	_come_back(visitor_id)
	_record(FactTypes.VISITOR_KNOCKED, {"visitor": visitor_id})
	return true


# Each road draws whether it brings a knock and, if so, how many seconds later,
# from the door generator alone (section 6). Both are drawn whatever comes out,
# so the generator moves the same. A new road takes the place of a knock still on
# its way: never two knocks without a road between them. Until someone has come
# to the door in this run, the knock is sure (card #134): it is the player's
# first encounter. One driven away from comes on the next road; one the siege
# shut out, on the next expedition, as all its crowd was turned away in this one.
func _draw_knock(road_id: StringName, lit: bool) -> void:
	var balance := _content.balance()
	var rng := state.rngs.get_rng(RunRngs.DOOR)
	var roll := rng.randf()
	var delay := rng.randf()
	state.next_knock = RunState.NO_KNOCK
	var road := _content.road(road_id)
	var sure := road != null and road.sure_knock
	if balance == null or (roll >= knock_chance(lit) and not sure and _anyone_came() and _unoffered_prop() == null):
		return
	var seconds := lerpf(balance.knock_delay_least, balance.knock_delay_most, delay)
	state.next_knock = state.time_of_day + maxi(1, roundi(seconds * PassTime.STEPS_PER_SECOND))


# The run's first knock comes on the road itself (card #181), where there is nothing else
# to do, and not at the stop: whoever is still there at the end of it goes on knocking.
# But where the arrival has its own say of who comes, the siege or whoever brings a piece
# of the show, it waits for it as all the others do.
func _brings_the_first_knock(to: StringName) -> bool:
	var stop := _stop_at(to)
	return not _anyone_came() and not _would_besiege(stop) and _unoffered_prop(stop) == null


# Whether the road that ends now already brought its knock, or has it still on its way. A
# run saved on its first road before card #181 has neither, and the arrival brings it.
func _knock_came_on_the_way() -> bool:
	if state.next_knock != RunState.NO_KNOCK:
		return true
	var came := false
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == FactTypes.ROAD_TAKEN:
			break
		came = came or entries[i].type == FactTypes.VISITOR_KNOCKED
	return came


# Whoever knocks is drawn among those out in the world who were not turned away
# in this expedition, in id order. Nobody left, or the door already taken (the
# rope brought someone): the knock falls on no one.
func _knock() -> void:
	# The siege's crowd is the only way to the door while it lasts (card #49).
	if visitor_at_door() != &"" or siege_active():
		return
	var can_come := _can_knock()
	if can_come.is_empty():
		# After a siege the whole cast may have been left behind. Reveal the
		# unclaimed page as soon as the scheduled knock passes in silence.
		if _unoffered_prop() != null:
			_perceived = true
		return
	var knocker := can_come[state.rngs.get_rng(RunRngs.DOOR).randi_range(0, can_come.size() - 1)]
	_come_back(knocker)
	_record(FactTypes.VISITOR_KNOCKED, {"visitor": knocker})
	var prop := _unoffered_prop()
	if prop != null:
		_record(FactTypes.PROP_OFFERED, {"visitor": knocker, "stop": current_stop(), "find": prop.find.id})
	else:
		can_come.erase(knocker)
		_maybe_pair(knocker, can_come)
	_perceived = true


# Once in a run at most, and never in the first expedition, two knock together (card
# #196): two humans, or a human and an impostor, never two impostors, so finding a sign on
# one says nothing sure of the other. Not with the bench full, when nobody could be
# chosen, nor with a page offered at the door, which is another scene. The second is never
# one of the run's other surprises (_come_back): one at a time.
func _maybe_pair(knocker: StringName, others: Array[StringName]) -> void:
	var balance := _content.balance()
	if balance == null or _expedition() < 2 or not has_room(VisitorInstance.INSIDE) \
			or state.facts.count(FactTypes.PAIR_KNOCKED) > 0:
		return
	if state.visitors[knocker].nature == VisitorInstance.IMPOSTOR:
		others = others.filter(func(id: StringName) -> bool: return state.visitors[id].nature == VisitorInstance.HUMAN)
	var rng := state.rngs.get_rng(RunRngs.PAIR)
	var roll := rng.randf()
	var which := rng.randf()
	if others.is_empty() or not chance_holds(roll, balance.pair_chance):
		return
	var beside := others[mini(int(which * others.size()), others.size() - 1)]
	state.visitors[beside].knock_again()
	state.visitors[beside].place = VisitorInstance.BESIDE
	_record(FactTypes.PAIR_KNOCKED, {"visitor": knocker, "beside": beside})


# Someone from out in the world is at the door, by a knock, the rope or the crowd. One
# human turned away in an earlier expedition, and not yet in this one, may be copied by
# then (card #196): the only time in a run a nature changes, and never of one aboard. The copy knows nothing of
# before: its patience is whole and it says none of what the player did (memory_of). It
# shows as many tells as any impostor. Drawn from a generator of its own (section 6).
func _come_back(visitor_id: StringName) -> void:
	var visitor: VisitorInstance = state.visitors[visitor_id]
	var balance := _content.balance()
	if visitor.nature == VisitorInstance.HUMAN and balance != null and state.facts.count(FactTypes.VISITOR_COPIED) == 0 \
			and not [&"", FactTypes.OIL_GIVEN].has(_memory(visitor_id)) and not _turned_away_this_expedition(visitor_id):
		var rng := state.rngs.get_rng(RunRngs.COPY)
		var roll := rng.randf()
		var tells := draw_tells(balance, rng)
		if chance_holds(roll, balance.copied_chance):
			visitor.nature = VisitorInstance.IMPOSTOR
			visitor.tells = tells
			visitor.patience_spent = 0
			visitor.worn_steps = 0
			_record(FactTypes.VISITOR_COPIED, {"visitor": visitor_id})
	_maybe_unaware(visitor)
	visitor.knock_again()


# One impostor in a run may not know they are one (card #196), and never in the first
# expedition. They show the tells of any other, so the door stays fair, and until the last
# night they act as the person they take themselves for (_harmful); that night, if they
# stay, they take someone as any other impostor, without meaning to. Never a copy: that one is
# already the run's other surprise, and forgets the player.
func _maybe_unaware(visitor: VisitorInstance) -> void:
	var balance := _content.balance()
	if balance == null or visitor.nature != VisitorInstance.IMPOSTOR or _expedition() < 2 \
			or state.facts.count(FactTypes.IMPOSTOR_UNAWARE) > 0 \
			or state.facts.count(FactTypes.VISITOR_COPIED, {"visitor": visitor.visitor_id}) > 0:
		return
	if chance_holds(state.rngs.get_rng(RunRngs.UNAWARE).randf(), balance.unaware_chance):
		_record(FactTypes.IMPOSTOR_UNAWARE, {"visitor": visitor.visitor_id})


func _is_unaware(visitor_id: StringName) -> bool:
	return state.facts.count(FactTypes.IMPOSTOR_UNAWARE, {"visitor": visitor_id}) > 0


# An impostor who means it: forces the door once out of patience, lies, does harm on the
# road and lets go of the step in silence. One who does not know does none of it. Pushing
# the door held on them is temper and not nature (VisitorDef.held_reaction): a human of
# the same temper does it too, so it says nothing.
func _harmful(visitor: VisitorInstance) -> bool:
	return visitor.nature == VisitorInstance.IMPOSTOR and not _is_unaware(visitor.visitor_id)


# What the player did with this visitor the last expedition they came to the door before
# this one, while it was still them: gave them something (OIL_GIVEN), raised the lantern,
# answered and left them outside (DOOR_HELD) or never answered (VISITOR_IGNORED). &"" with
# nothing to remember, or for a copy. The whole expedition counts, since one who waits
# knocks twice in it; and the one under way never does, so a second knock in it changes
# nothing. Driving off from someone ignores them too, so who was talked with is not told
# as unanswered. One abandoned in the siege's crowd never got to the door, and remembers
# the time before it.
func _memory(visitor_id: StringName) -> StringName:
	var entries := state.facts.entries()
	var earlier := false
	var how := &""
	var answered := false
	var lit := false
	for i: int in range(entries.size() - 1, -1, -1):
		var fact: Fact = entries[i]
		if fact.type == FactTypes.REGION_ENTERED:
			if how != &"":
				break
			earlier = true
		if fact.args.get("visitor") != visitor_id:
			continue
		if fact.type == FactTypes.VISITOR_COPIED:
			break
		if not earlier:
			continue
		if how == &"" and ENCOUNTER_ENDS.has(fact.type):
			if SENT_OFF.has(fact.type):
				return FactTypes.OIL_GIVEN
			if not TURNED_AWAY.has(fact.type):
				return &""
			how = fact.type
		answered = answered or ANSWERED.has(fact.type)
		lit = lit or (fact.type == FactTypes.INVESTIGATED and fact.args["action"] == LANTERN)
	if how == &"":
		return &""
	if lit:
		return LANTERN
	return FactTypes.DOOR_HELD if answered else FactTypes.VISITOR_IGNORED


# Who is out in the world and was not turned away in this expedition.
func _can_knock() -> Array[StringName]:
	var can_come: Array[StringName] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.AWAY and not _turned_away_this_expedition(def.id):
			can_come.append(def.id)
	return can_come


func _unoffered_prop(stop := _stop_here()) -> StopFindDef:
	if stop == null:
		return null
	for entry: StopFindDef in _finds_of(stop):
		if entry.trade == null or has_show_piece(entry.find.show_piece):
			continue
		if state.facts.count(FactTypes.PROP_OFFERED, {"find": entry.find.id}) == 0:
			return entry
	return null


func offered_prop(visitor_id: StringName) -> StopFindDef:
	var stop := _stop_here()
	if stop == null or visitor_id == &"":
		return null
	for entry: StopFindDef in _finds_of(stop):
		if entry.trade != null and _encounter_facts(visitor_id).count(FactTypes.PROP_OFFERED, {"find": entry.find.id}) > 0:
			return entry
	return null


func _collect_prop(entry: StopFindDef) -> void:
	_collect_find(current_stop(), entry.find.id)


func _collect_find(stop: StringName, find_id: StringName) -> void:
	var found := _content.find(find_id)
	if found != null and found.show_piece == &"":
		if found.oil_gain > 0:
			var kept := found.arm_keeps
			if kept > 0:
				_record(FactTypes.ARM_KEPT, {"stop": stop, "find": find_id, "amount": str(kept)})
			state.oil = mini(oil_left() + found.oil_gain - kept, _content.balance().lantern_oil)
			state.last_drop = false
		elif not found.cargo_name_key.is_empty():
			var item := {"find": String(find_id), "stop": String(stop), "owner": ""}
			if state.cargo.size() < _content.balance().hold_capacity:
				state.cargo.append(item)
			else:
				state.incoming = item
	_record(FactTypes.FIND_COLLECTED, {"stop": stop, "find": find_id})


# Whether anyone has been at the door in this run. Answers count too: in a run
# saved before card #134 the first one stood there with no knock recorded.
func _anyone_came() -> bool:
	for fact: Fact in state.facts.entries():
		if CAME_TO_THE_DOOR.has(fact.type):
			return true
	return false


func _was_turned_away(visitor_id: StringName) -> bool:
	for fact: Fact in state.facts.entries():
		if TURNED_AWAY.has(fact.type) and fact.args.get("visitor") == visitor_id:
			return true
	return false


func _turned_away_this_expedition(visitor_id: StringName) -> bool:
	for fact: Fact in _facts_since(FactTypes.REGION_ENTERED):
		if (TURNED_AWAY.has(fact.type) or SENT_OFF.has(fact.type)) and fact.args.get("visitor") == visitor_id:
			return true
	return false


# The facts after the last one of this type, newest first.
func _facts_since(type: StringName) -> Array[Fact]:
	var since: Array[Fact] = []
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == type:
			break
		since.append(entries[i])
	return since


func _check_stop_arrival() -> void:
	state.watching_steps = 0
	state.turn_steps = 0
	var stop := _stop_here()
	if stop == null:
		return
	_besiege(stop)
	_check_rules(Checkpoints.STOP_ARRIVE)


# The first arrival in the run at the stop drawn for the siege (card #49): the
# crowd takes the place of the knock the road drew. Before the stop's rules, so
# they may count it.
func _besiege(stop: StopDef) -> void:
	if not _would_besiege(stop):
		return
	state.next_knock = RunState.NO_KNOCK
	_record(FactTypes.SIEGE_BEGAN, {"stop": stop.id})
	_perceived = true


func _would_besiege(stop: StopDef) -> bool:
	var world: RegionInstance = state.regions.get(state.region)
	if stop == null or world == null:
		return false
	var map := _map_of(state.region)
	var waits := world.siege_stop
	if map != null and map.forward_only:
		waits = map.besieged.stop.id if map.besieged != null and map.besieged.stop != null else &""
	return waits == stop.id and state.facts.count(FactTypes.SIEGE_BEGAN, {"stop": stop.id}) == 0


# Searching again is another search (another flash to wait for), but a find is
# seen for the first time only once.
func _search_stop(action_id: StringName) -> bool:
	if not can_search_stop_with(action_id):
		return false
	var stop := current_stop()
	if action_id == LANTERN:
		_light_lantern()
		state.lantern_at_window = lantern_burns()
	var action := _content.investigation(action_id)
	# In the dark the lantern shows nothing, and burns nothing (card #96).
	if action != null and lantern_burns():
		_spend_oil(action.oil_cost, true)
	_record(FactTypes.STOP_SEARCHED, {"stop": stop, "action": action_id, "saw": FactTypes.SAW if search_sees(action_id) else FactTypes.BLIND})
	for find_id: StringName in finds_shown_by(action_id):
		if state.facts.count(FactTypes.FIND_SEEN, {"stop": stop, "find": find_id}) == 0:
			_record(FactTypes.FIND_SEEN, {"stop": stop, "find": find_id})
	return true


# A catch only puts the find on the hook: the winch brings it in (card #214). A
# quality that is not a number is a miss.
func _pull_hook(find_id: StringName, quality: float) -> bool:
	if not can_throw_hook() or not finds_to_hook().has(find_id):
		return false
	var balance := _content.balance()
	var stop := current_stop()
	var chance := hold_chance()
	_record(FactTypes.HOOK_THROWN, {"stop": stop, "find": find_id})
	if not quality >= balance.hook_catch_from:
		return true
	var rng := state.rngs.get_rng(RunRngs.HOOK)
	var by := ALIVE if chance_holds(rng.randf(), chance) else SNAG
	_record(FactTypes.HOOK_HELD, {"stop": stop, "find": find_id, "by": by})
	return true


func _wind_in() -> bool:
	var hold := _hold()
	if hold == null:
		return false
	_collect_find(StringName(hold.args["stop"]), StringName(hold.args["find"]))
	return true


# Debris only pulls the rope back; something alive takes one thing more, among the
# three decided on 17/12. Either way it is heard on the road, and the find stays on
# the hook unless the hook goes or someone comes along the rope.
func _yank_rope() -> bool:
	var hold := _hold()
	var balance := _content.balance()
	if hold == null:
		return _yank_curtain(balance)
	var stop := StringName(hold.args["stop"])
	_record(FactTypes.HOOK_YANKED, {"stop": stop, "find": StringName(hold.args["find"])})
	_heard_by_him(_steps(balance.winch_yank_seconds))
	if StringName(hold.args["by"]) != ALIVE:
		return true
	var roll := state.rngs.get_rng(RunRngs.HOOK).randf()
	if chance_holds(roll, balance.hook_follow_share):
		if not _follow_rope(stop):
			_lose_to_the_rope(stop)
	elif chance_holds(roll, balance.hook_follow_share + balance.hook_lost_share):
		_lose_hook(stop)
	else:
		_lose_to_the_rope(stop)
	return true


# Nothing alive is on the curtain's rope, so it costs only what was won and the noise.
func _yank_curtain(balance: BalanceDef) -> bool:
	if not _winds_curtain():
		return false
	state.curtain = maxi(0, state.curtain - balance.curtain_yank_teeth)
	_record(FactTypes.CURTAIN_YANKED, {"stop": current_stop()})
	_heard_by_him(_steps(balance.winch_yank_seconds))
	return true


# From here on the show has the carriage: whoever was on the way to the door finds it
# taken, and nothing else begins.
func _set_piece(piece: StringName) -> bool:
	if piece == &"" or piece != piece_to_set():
		return false
	state.next_knock = RunState.NO_KNOCK
	_forget_ignored()
	_record(FactTypes.PIECE_SET, {"stop": current_stop(), "piece": piece})
	return true


# The last tooth ends the run in this very command. So in a tie with the Apresentador the
# player wins if the winch got there first: he arrives only with the time, in a command of
# its own, and once he waits this one is refused (submit).
func _lower_curtain(teeth: int) -> bool:
	if teeth <= 0 or not _winds_curtain():
		return false
	var whole := _content.balance().curtain_teeth
	state.curtain = mini(state.curtain + teeth, whole)
	if state.curtain >= whole:
		_record(FactTypes.CURTAIN_FELL, {"stop": current_stop()})
		_end_run(FactTypes.CURTAIN if _curtain_spares_the_player() else FactTypes.REPLACED)
	return true


# The curtain fell on whoever rides the carriage. Each impostor takes a human, as on the
# last night; with none aboard to take from the start, it is the player.
func _curtain_spares_the_player() -> bool:
	var impostors: Array[StringName] = []
	var humans: Array[StringName] = []
	for id: StringName in within_his_reach():
		(impostors if state.visitors[id].nature == VisitorInstance.IMPOSTOR else humans).append(id)
	var spared := impostors.is_empty() or not humans.is_empty()
	_impostors_take(impostors, humans)
	# Whoever goes keeps no watch: a run saved like that would not open again.
	if lookout() != &"" and state.visitors[lookout()].place != VisitorInstance.INSIDE:
		_dismiss_lookout()
	return spared


func _rattle_winch(steps: int) -> bool:
	if steps <= 0 or (_hold() == null and not _winds_curtain()):
		return false
	_heard_by_him(roundi(steps * _content.balance().winch_haste))
	return true


# A noise on the road brings him this many steps nearer, if he walks: bowing or
# resting he does not come, and the siege holds him where he is.
func _heard_by_him(steps: int) -> void:
	if not siege_active():
		state.pursuit.hurry(steps, _nearest())


# A hand already hurt has nothing more to give the rope, so the hook goes in its
# place: being pulled back by something alive always costs something.
func _lose_to_the_rope(stop_id: StringName) -> void:
	if hand_is_hurt():
		_lose_hook(stop_id)
	else:
		_record(FactTypes.HAND_HURT, {"stop": stop_id})


# With no other expedition to bring a piece of the show back (MapDef.last_chance), the
# hook stays: without it the carriage would stand there for good (card #171).
func _lose_hook(stop_id: StringName) -> void:
	var map := _map_of(state.region)
	if map == null or not map.last_chance:
		_record(FactTypes.HOOK_LOST, {"stop": stop_id})


# Someone left out follows the rope and knocks (Decidido on 17/12). Who counts
# as left out is card #94's reading, a Proposta in docs/brainstorm.md: a visitor
# turned away before this expedition, as a road's knock would bring them, never
# one who never knocked. The rope takes the place of a knock the road drew: never
# two knocks without a road between them. Answers whether there was someone: with
# nobody out there, or the door already taken, the rope hurts the hand.
func _follow_rope(stop_id: StringName) -> bool:
	if visitor_at_door() != &"":
		return false
	var outside: Array[StringName] = []
	for def: VisitorDef in _content.visitors():
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.place == VisitorInstance.AWAY and _was_turned_away(def.id) and not _turned_away_this_expedition(def.id):
			outside.append(def.id)
	if outside.is_empty():
		return false
	var id := outside[state.rngs.get_rng(RunRngs.HOOK).randi_range(0, outside.size() - 1)]
	_come_back(id)
	state.next_knock = RunState.NO_KNOCK
	_record(FactTypes.ROPE_FOLLOWED, {"stop": stop_id, "visitor": id})
	return true


# The find drops back in its place (card #214). The carriage leaving, the refuge and
# a new day let go too: no hold outlives the visit it began in.
func _let_go() -> bool:
	var hold := _hold()
	if hold == null:
		return false
	_record(FactTypes.HOOK_RELEASED, {"stop": StringName(hold.args["stop"]), "find": StringName(hold.args["find"])})
	return true


# The rope that is out, or null: the last of these facts tells. What became of a find
# only ends its own hold: a knock leaves the rope out, and the player may get another
# find at the door meanwhile (review of #214). FIND_LOST is of the runs saved before
# card #214, where letting go or losing the tug lost the find.
# A run saved before its find left the catalog or the stop holds nothing: the screen
# would look for it in a painting that no longer has it. The light has no say: the
# lantern may go out with the rope held (card #92).
func _hold() -> Fact:
	var entries := state.facts.entries()
	var done: Array[StringName] = []
	for i: int in range(entries.size() - 1, -1, -1):
		match entries[i].type:
			FactTypes.HOOK_HELD:
				if done.has(StringName(entries[i].args["find"])):
					return null
				var lies_here := _ids_of_finds(_finds_here()).has(StringName(entries[i].args["find"]))
				return entries[i] if lies_here and StringName(entries[i].args["stop"]) == current_stop() else null
			FactTypes.FIND_COLLECTED, FactTypes.FIND_LOST, FactTypes.HOOK_RELEASED:
				done.append(StringName(entries[i].args["find"]))
			FactTypes.HOOK_LOST, FactTypes.ROPE_FOLLOWED:
				return null
	return null


func _light_lantern() -> bool:
	if not can_light_lantern():
		return false
	state.lantern_lit = true
	return true


# Out, the lantern lights no stop, and a last drop is gone for good.
func _put_out_lantern() -> bool:
	if not lantern_burns():
		return false
	state.lantern_lit = false
	state.lantern_at_window = false
	state.last_drop = false
	return true


func _take_lantern_down() -> bool:
	if not lantern_hangs_at_window():
		return false
	state.lantern_at_window = false
	return true


# Oil that goes at once and not by the time. What a search or a gift spends to
# the last drop leaves the lantern burning until the carriage leaves (card #57);
# a road and an impostor leave it out.
func _spend_oil(amount: int, leaves_last_drop: bool) -> void:
	var burning := lantern_burns()
	if amount <= 0 or state.oil <= 0:
		return
	state.oil = maxi(0, state.oil - amount)
	if state.oil == 0:
		state.oil_steps = 0
		state.last_drop = leaves_last_drop and burning


# The carriage drives off with the lantern back from the window, and the last
# drop burned out.
func _leave_with_lantern() -> void:
	state.lantern_at_window = false
	state.last_drop = false


# The refuge fills the lantern and lights it, and a new expedition's strain
# starts from nothing.
func _fill_lantern() -> void:
	_leave_with_lantern()
	var balance := _content.balance()
	state.oil = balance.lantern_oil if balance != null else RunState.OIL_NOT_COUNTED
	state.oil_steps = 0
	state.lantern_lit = true
	state.steps_out = 0
	state.steps_dark = 0


# A new run has a full lantern; one saved before the oil was a field (save
# version 12) counts what its facts burned, as the rules did then, with the
# lantern where they left it. A lantern never holds more than the balance says.
func _count_oil_saved_before_it() -> void:
	var balance := _content.balance()
	if balance == null:
		return
	if state.oil != RunState.OIL_NOT_COUNTED:
		state.oil = mini(state.oil, balance.lantern_oil)
		# Nor more of a point burned than a point has: the balance may have
		# changed since the run was saved.
		state.oil_steps = clampi(state.oil_steps, 0, maxi(0, _steps_per_oil(balance) - 1))
		return
	state.oil = maxi(0, balance.lantern_oil - _oil_burned(true) - _oil_taken())
	state.last_drop = state.oil == 0 and balance.lantern_oil - _oil_burned(false) - _oil_taken(false) > 0
	state.lantern_at_window = searched_this_visit(LANTERN) and lantern_burns()


# How a run saved before the oil was a field (card #92) burned it since the
# refuge, for _count_oil_saved_before_it alone: each road its length, each
# search of a stop its own oil. Without this visit, the searches made since the carriage last
# arrived are left out, which gives what it arrived with. A road gone from the
# catalog was still a road, so it burned one length; a search whose action left
# the catalog burned nothing, as most searches do (only the lantern burns). A
# lantern an impostor put out burns nothing (card #96): the searches of a visit
# after its lantern_snuffed are not charged, though it still holds oil.
func _oil_burned(with_this_visit: bool) -> int:
	var balance := _content.balance()
	var burned := 0
	# The searches of the visit being walked, charged once its start is reached
	# with no snuffing in between (the walk goes from the newest fact back).
	var searched := 0
	var in_this_visit := true
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var fact := entries[i]
		if fact.type == FactTypes.REFUGE_RETURNED:
			break
		if fact.type == FactTypes.LANTERN_SNUFFED:
			searched = 0
		if _starts_a_visit(fact.type):
			burned += searched
			searched = 0
			in_this_visit = false
		if fact.type == FactTypes.ROAD_TRAVELLED:
			var road := _content.road(StringName(fact.args["road"]))
			burned += (road.length if road != null else 1) * balance.oil_per_length
		elif fact.type == FactTypes.STOP_SEARCHED and (with_this_visit or not in_this_visit):
			var action := _content.investigation(StringName(fact.args["action"]))
			if action != null:
				searched += action.oil_cost
	return burned + searched


# The oil impostors took (card #96) and the player gave at the door (card #89)
# since the refuge. Not part of the strain: handing oil over is no distance, so
# the knocks do not count it.
# Without this visit, the oil given in it is left out, as a search's is: the
# lantern that came lit burns the whole visit (lantern_burns), whatever the
# door hands over meanwhile.
func _oil_taken(with_this_visit := true) -> int:
	var balance := _content.balance()
	var taken := 0
	var in_this_visit := true
	# Newest first: the facts before the visit's start belong to earlier visits.
	for fact: Fact in _facts_since(FactTypes.REFUGE_RETURNED):
		if fact.type == FactTypes.OIL_TAKEN:
			taken += balance.mischief_oil
		elif fact.type == FactTypes.OIL_GIVEN and (with_this_visit or not in_this_visit):
			var gift := _content.choice(StringName(fact.args["choice"]))
			taken += gift.oil if gift != null else 0
		if _starts_a_visit(fact.type):
			in_this_visit = false
	return taken


# Whether an impostor put the lantern out on the road that brought the carriage
# here: it stays out until the next road.
func _snuffed_this_visit() -> bool:
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		var type := entries[i].type
		if type == FactTypes.LANTERN_SNUFFED:
			return true
		if type == FactTypes.ROAD_TAKEN or type == FactTypes.ROAD_TRAVELLED or type == FactTypes.REGION_ENTERED or type == FactTypes.REFUGE_RETURNED:
			return false
	return false


## Whether this search of a stop sees now: one by the lantern's light sees
## nothing once the lantern is out (card #57). What the screen asks to blind the
## periscope, so the eyepiece and the finds it offers never disagree.
func search_sees(action_id: StringName) -> bool:
	var action := _content.investigation(action_id)
	return action == null or not action.needs_light or lantern_burns()


# The facts after which the carriage stands somewhere new: what a visit of a stop
# counts from, for the searches and for the oil it arrived with.
static func _starts_a_visit(type: StringName) -> bool:
	return type == FactTypes.ROAD_TRAVELLED or type == FactTypes.REGION_ENTERED


func _since_refuge(type: StringName) -> bool:
	var entries := state.facts.entries()
	for i: int in range(entries.size() - 1, -1, -1):
		if entries[i].type == type:
			return true
		if entries[i].type == FactTypes.REFUGE_RETURNED:
			return false
	return false


# On a road the carriage is at no stop: neither the one it left nor the next.
func _stop_here() -> StopDef:
	return null if on_road() else _stop_at(state.map_node)


func _stop_at(node_id: StringName) -> StopDef:
	var map := _map_of(state.region)
	if map == null:
		return null
	for node: MapNodeDef in map.nodes:
		if node != null and node.id == node_id:
			return node.stop
	return null


# What still lies at this stop in this run, in id order: the world keeps what was
# drawn, and the facts tell what the hook took from it (card #56).
func _finds_here() -> Array[StopFindDef]:
	# The siege's crowd hides the stop (card #49): nothing to see, hook or show.
	return _finds_at(null if siege_active() else _stop_here())


func _finds_at(stop: StopDef) -> Array[StopFindDef]:
	var here: Array[StopFindDef] = []
	var world: RegionInstance = state.regions.get(state.region)
	if stop == null or world == null:
		return here
	var drawn: Dictionary = world.finds.get(stop.id, {})
	for entry: StopFindDef in _finds_of(stop):
		if (entry.find.arm_keeps > 0 and graft != ChooseGraft.GLOVE) or _expedition() < entry.from_expedition:
			continue
		var which := {"stop": stop.id, "find": entry.find.id}
		if entry.trade != null and (offered_prop(visitor_at_door()) == entry or (state.next_knock != RunState.NO_KNOCK and _unoffered_prop() == entry)):
			continue
		# A missed prop can be fished out again on this map. Only
		# supplies the old tug lost, in saves from before card #214, are gone.
		var taken := state.facts.count(FactTypes.FIND_COLLECTED, which)
		if entry.find.show_piece == &"":
			taken += state.facts.count(FactTypes.FIND_LOST, which)
		elif has_show_piece(entry.find.show_piece):
			continue
		if drawn.get(entry.find.id, false) and taken == 0:
			here.append(entry)
	return here


static func _shown_by(entry: StopFindDef, action_id: StringName) -> bool:
	return entry.revealed_by.any(func(action: InvestigationDef) -> bool: return action != null and action.id == action_id)


static func _ids_of_finds(entries: Array[StopFindDef]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: StopFindDef in entries:
		ids.append(entry.find.id)
	return ids


# The stops of all the maps of a region in id order, the order the world draws them in.
static func _stops_of(region: RegionDef) -> Array[StopDef]:
	var stops: Array[StopDef] = []
	if region == null:
		return stops
	for node: MapNodeDef in region.every_node():
		if node.stop != null:
			stops.append(node.stop)
	stops.sort_custom(func(a: StopDef, b: StopDef) -> bool: return String(a.id) < String(b.id))
	return stops


# The finds of a stop in id order; the empty ones are catalog errors, which the
# game only logs.
static func _finds_of(stop: StopDef) -> Array[StopFindDef]:
	var entries: Array[StopFindDef] = []
	for entry: StopFindDef in stop.finds:
		if entry != null and entry.find != null:
			entries.append(entry)
	entries.sort_custom(func(a: StopFindDef, b: StopFindDef) -> bool: return String(a.find.id) < String(b.find.id))
	return entries


func _hear_rumor(rumor_id: StringName) -> bool:
	if _content.rumor(rumor_id) == null or state.facts.count(FactTypes.RUMOR_HEARD, {"rumor": rumor_id}) > 0:
		return false
	_record(FactTypes.RUMOR_HEARD, {"rumor": rumor_id})
	return true


# The map of the expedition out in the region, or of the next one from the refuge.
func _map_of(region_id: StringName) -> MapDef:
	var region := _content.region(region_id)
	if region == null or region.later_maps.is_empty():
		return region.map if region != null else null
	return region.map_for(_expedition() + (1 if state.region == &"" else 0))


# The entry once the carriage has entered, the far end of every road taken on
# this map and the point where it stands: where it has been. The near end was
# reached before the road; the point it stands on counts even if the content
# took away the road it came by (review of #54).
func _reached_nodes(region_id: StringName, map: MapDef) -> Dictionary:
	var reached := {}
	if map.entry != null and state.facts.count(FactTypes.REGION_ENTERED, {"region": region_id}) > 0:
		reached[map.entry.id] = true
	if state.region == region_id and state.map_node != &"":
		reached[state.map_node] = true
	# Every road taken, of any region: a point is on one map only (the catalog
	# checks it), so the far end of another region's road touches none of this
	# map's roads.
	for fact: Fact in state.facts.entries():
		if fact.type == FactTypes.ROAD_TRAVELLED:
			reached[StringName(fact.args["to"])] = true
	return reached


# The roads of a map with both ends set; the catalog reports the others, which
# the game only logs.
static func _roads_of(map: MapDef) -> Array[RoadDef]:
	var roads: Array[RoadDef] = []
	if map == null:
		return roads
	for road: RoadDef in map.roads:
		if road != null and road.from != null and road.to != null:
			roads.append(road)
	return roads


static func _sorted(ids: Array) -> Array[StringName]:
	var sorted: Array[StringName] = []
	sorted.assign(ids)
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return sorted


# Whoever is still knocking starts a new encounter; those away stay away, since
# the knocks come from the roads (card #94). The day starts before the rules
# are checked, so their facts carry the new day.
func _start_next_day() -> bool:
	# The day begins at the refuge, not in the middle of a road (card #156).
	if on_road():
		return false
	_let_go()
	state.day += 1
	state.time_of_day = 0
	# The day begins at the refuge, away from every post (card #88).
	state.post = RunState.WALKING
	_draw_weather()
	# The knocks come from the roads (card #94), not from the day: a knock on
	# its way stays with the day it was drawn for.
	state.next_knock = RunState.NO_KNOCK
	_forget_ignored()
	_lose_stowaway()
	for visitor: VisitorInstance in state.visitors.values():
		if visitor.place == VisitorInstance.OUTSIDE:
			visitor.knock_again()
	_check_rules(Checkpoints.DAY_START)
	return true


## How near the Apresentador walks behind the carriage, from 0, as far as he
## usually starts or farther, to 1, at the door: what his applause tells.
## Negative while there is none: he is not there, he bows, he rests or the siege
## goes on.
func ringmaster_proximity() -> float:
	return -1.0 if ringmaster_bows() else ringmaster_nearness()


## The same while he bows too, for what goes by where he is and not by his hands:
## the player's fear (card #187) and the pursuit's music (card #185).
func ringmaster_nearness() -> float:
	var start := _pursuit_start()
	if not state.pursuit.is_behind() or start <= 0 or siege_active() or run_ended():
		return -1.0
	return clampf(1.0 - state.pursuit.distance / float(start), 0.0, 1.0)


## How far behind the carriage he is, in the seconds he takes to reach it, while he
## walks or bows: where the road shows him. Negative while he is not to be seen.
func ringmaster_seconds() -> float:
	if not state.pursuit.is_behind() or siege_active() or run_ended():
		return -1.0
	return state.pursuit.distance / float(PassTime.STEPS_PER_SECOND)


## Whether he is stopped, bowing.
func ringmaster_bows() -> bool:
	return state.pursuit.phase == Pursuit.BOWING


## Whether he reached the carriage and waits to be pointed whom he takes (card
## #160): until then nothing else of the run moves.
func ringmaster_waits() -> bool:
	return state.pursuit.phase == Pursuit.TAKING and not run_ended()


## How much of his patience is left, from 1, as he reaches the carriage, to 0, when
## he takes the player; 0 too while he does not wait.
func ringmaster_patience() -> float:
	if not ringmaster_waits():
		return 0.0
	return clampf(state.pursuit.left / float(maxi(1, _steps(_content.balance().pursuit_taking_seconds))), 0.0, 1.0)


## Whom he may be given: who rides the carriage, inside and then on the step, each
## in id order. Not who stayed at the fire, nor who is only at the door.
func within_his_reach() -> Array[StringName]:
	return travellers(VisitorInstance.INSIDE) + travellers(VisitorInstance.ON_STEP)


## Whether nothing stands between the door and the road behind: out of the refuge,
## with nobody at the door and no crowd around to cover it.
func road_behind_clear() -> bool:
	return state.region != &"" and visitor_at_door() == &"" and not siege_active()


## Whether the road behind can be seen through the gap: clear, from the door's post.
func can_watch_road() -> bool:
	return state.post == RunState.POST_DOOR and road_behind_clear()


func watches_road() -> bool:
	return state.pursuit.watched


# Which expedition of the run is out, from 1: the times it left the refuge.
func _expedition() -> int:
	return state.facts.count(FactTypes.REGION_ENTERED)


# How far behind he usually starts, in steps; 0 when nobody pursues.
func _pursuit_start() -> int:
	var balance := _content.balance()
	return _steps(balance.pursuit_start_seconds) if balance != null else 0


# How near he may get, in steps: in the first expedition he never reaches the
# carriage.
func _nearest() -> int:
	if state.pursuit.phase != Pursuit.COMING or _expedition() > 1:
		return 0
	return maxi(1, _steps(_content.balance().pursuit_first_nearest))


static func _steps(seconds: float) -> int:
	return roundi(seconds * PassTime.STEPS_PER_SECOND)


func _draw_seconds(least: float, most: float) -> int:
	return _steps(lerpf(least, most, state.rngs.get_rng(RunRngs.RINGMASTER).randf()))


# The carriage took a road. In the first expedition he comes on the way back, in
# the second on its first road, both from afar and after a wait nobody is told
# of; from the third on he was there from the start (_enter_region), but for a run
# saved before him.
func _leave_ringmaster_behind(way_back: bool) -> void:
	var balance := _content.balance()
	if _pursuit_start() <= 0:
		return
	_end_bow()
	state.pursuit.fall_behind(_steps(balance.pursuit_lead_seconds), _pursuit_start())
	if state.pursuit.phase == Pursuit.AWAY and (_expedition() > 1 or way_back):
		state.pursuit.expect(_draw_seconds(balance.pursuit_wait_least, balance.pursuit_wait_most), roundi(_pursuit_start() * balance.pursuit_far_factor))


func _appear(steps_away: int) -> void:
	state.pursuit.come(steps_away)
	_perceived = true
	_record(FactTypes.RINGMASTER_APPEARED)
	_be_seen()


# A look finds him walking: he bows. One held since before he was there, or since
# before he went to rest, counts as he comes into it; held past the end of a bow it
# does not, until the player looks away and back.
func _be_seen() -> void:
	var balance := _content.balance()
	var pursuit := state.pursuit
	if pursuit.phase != Pursuit.COMING or balance == null or balance.bow_seconds.is_empty():
		return
	var manual := pursuit.watched and can_watch_road()
	var eye := graft == ChooseGraft.LAMP and on_road() and not _eye_used and road_behind_clear()
	if not manual and not eye:
		return
	if eye:
		_eye_used = true
		# No draw from the pursuit generator: the same seed keeps the same threat.
		eye_inward = posmod(state.run_seed + _crossing, 3) == 0
		_record(FactTypes.EYE_WATCHED, {"crossing": str(_crossing), "gaze": "inside" if eye_inward else "road"})
	pursuit.bow(_steps(balance.bow_seconds[mini(pursuit.bows, balance.bow_seconds.size() - 1)]))
	_perceived = true
	_record(FactTypes.RINGMASTER_BOWED)


func _end_bow() -> void:
	if state.pursuit.phase != Pursuit.BOWING:
		return
	state.pursuit.come(state.pursuit.distance)
	_perceived = true
	_record(FactTypes.RINGMASTER_BOW_ENDED)


# What the pursuit was counting ran out.
func _pursue_on() -> void:
	match state.pursuit.phase:
		Pursuit.AWAITED:
			_appear(state.pursuit.distance)
		Pursuit.BOWING:
			_end_bow()
		Pursuit.RESTING:
			state.pursuit.come(state.pursuit.distance)
			_perceived = true
			_be_seen()
		Pursuit.COMING:
			state.pursuit.reach(_steps(_content.balance().pursuit_taking_seconds), _pursuit_start())
			_perceived = true
			_record(FactTypes.RINGMASTER_REACHED)
			if within_his_reach().is_empty():
				_end_run(FactTypes.PLAYER_TAKEN)


# He goes off with this one, and the run goes on from the instant it stopped at:
# what fell due in it, as the arrival, comes now.
func _point_out(visitor_id: StringName) -> bool:
	if not ringmaster_waits() or not within_his_reach().has(visitor_id):
		return false
	var visitor := state.visitors[visitor_id]
	var place := visitor.place
	visitor.place = VisitorInstance.LOST
	var balance := _content.balance()
	state.pursuit.rest(_draw_seconds(balance.pursuit_rest_least, balance.pursuit_rest_most), _pursuit_start())
	_record(FactTypes.RINGMASTER_TOOK, {"visitor": visitor_id, "place": place})
	# Before what falls due now: nobody speaks over it, and the one taken no more.
	if lookout() == visitor_id:
		_dismiss_lookout()
	state.lookout.hold(_steps(balance.lookout_first_seconds))
	_fall_due()
	return true


## Who keeps watch on the road behind (card #162), or &"".
func lookout() -> StringName:
	return state.lookout.visitor


## Whether this one may be asked to keep watch: they ride inside, have the words for
## it and are not at it already, and nothing covers the road.
func can_ask_lookout(visitor_id: StringName) -> bool:
	var def := _content.visitor(visitor_id)
	if run_ended() or ringmaster_waits() or def == null or not def.can_keep_watch() or lookout() == visitor_id:
		return false
	return road_behind_clear() and travellers(VisitorInstance.INSIDE).has(visitor_id)


func _ask_lookout(visitor_id: StringName) -> bool:
	var balance := _content.balance()
	if balance == null or not can_ask_lookout(visitor_id):
		return false
	state.lookout.post(visitor_id, _steps(balance.lookout_first_seconds))
	_record(FactTypes.LOOKOUT_ASKED, {"visitor": visitor_id})
	return true


func _dismiss_lookout() -> bool:
	if lookout() == &"":
		return false
	state.lookout.post(&"", 0)
	return true


# They look, or tell late what they saw. Every look draws the same two numbers for
# a human and an impostor, and only then is the first compared with the chance of
# what they are, so neither the draws nor the time between words says which. The
# look is theirs and not the player's: it never makes the Apresentador bow.
func _look_out() -> void:
	var balance := _content.balance()
	var watch := state.lookout
	var rng := state.rngs.get_rng(RunRngs.LOOKOUT)
	var sight := watch.saw
	if sight == &"":
		var wrong_roll := rng.randf()
		var late_roll := rng.randf()
		var impostor := _harmful(state.visitors[watch.visitor])
		var wrong := chance_holds(wrong_roll, balance.lookout_wrong_impostor if impostor else balance.lookout_wrong_human)
		sight = _seen_behind(wrong)
		if chance_holds(late_roll, balance.lookout_late):
			watch.saw = sight
			watch.left = maxi(1, _steps(balance.lookout_late_seconds))
			return
	watch.saw = &""
	watch.left = maxi(1, _steps(rng.randf_range(balance.lookout_least, balance.lookout_most)))
	_record(FactTypes.LOOKOUT_TOLD, {"visitor": watch.visitor, "sight": sight})


# What is on the road behind, or the opposite for one who gets it wrong: someone
# where there is nobody, and nobody where there is someone, however near. One still
# to come is nobody: they never give away what the player could not see.
func _seen_behind(wrong: bool) -> StringName:
	if not state.pursuit.is_behind():
		return Lookout.SOMEONE if wrong else Lookout.NOBODY
	if wrong:
		return Lookout.NOBODY
	return Lookout.NEAR if state.pursuit.distance <= _steps(_content.balance().lookout_near_seconds) else Lookout.SOMEONE


func _watch_road() -> bool:
	if state.pursuit.watched or not can_watch_road():
		return false
	state.pursuit.watched = true
	_be_seen()
	return true


func _stop_watching_road() -> bool:
	if not state.pursuit.watched:
		return false
	state.pursuit.watched = false
	return true


# Whoever knocks, the crowd or leaving the post covers the view, and the look does
# not come back by itself.
func _drop_the_look() -> void:
	if state.pursuit.watched and not can_watch_road():
		state.pursuit.watched = false


func _waiting_for_flash(stop: StopDef) -> bool:
	if stop == null or stop.flash_after_seconds <= 0:
		return false
	var watching := state.post == RunState.POST_PERISCOPE or (state.post == RunState.POST_WINDOW and not state.window_covered)
	return watching and can_search_stop() and not lightning_lit_this_visit() and not _finds_here().filter(func(entry: StopFindDef) -> bool: return entry.shown_by_lightning).is_empty()


# Records no fact of its own and draws nothing for each step: time passes every
# tenth of a second, so a fact each would grow the log by ten a second. Only what
# it reaches records: the lightning that falls (card #90), the visitor it tires
# out, who leaves (card #91), and the knock a road brought (card #94), each in
# turn, so a long step brings the same lightning, wear, facts and draws as many
# short ones: at any frame rate. When a day ends is still open
# (docs/brainstorm.md, "Em aberto"), so the time only grows until StartNextDay.
func _pass_time(steps: int) -> bool:
	if steps <= 0:
		return false
	var before := _perceived_at_door()
	var left := steps
	while true:
		_fall_due()
		_drop_the_look()
		var road_clear := road_behind_clear()
		if not road_clear and lookout() != &"":
			state.lookout.hold(_steps(_content.balance().lookout_first_seconds))
		if run_ended():
			break
		# He holds the whole run while he waits, and only his patience runs out.
		if ringmaster_waits():
			state.pursuit.pass_time(left, 0)
			if state.pursuit.left <= 0:
				_end_run(FactTypes.PLAYER_TAKEN)
			break
		# Asked each time: the carriage may have arrived in this very step.
		var stop := _stop_here()
		var watching := _waiting_for_flash(stop)
		var until_flash := stop.flash_after_seconds * PassTime.STEPS_PER_SECOND - state.watching_steps if watching else 0
		if watching and until_flash <= 0:
			_strike()
			watching = false
		if left <= 0:
			break
		var stretch := mini(left, until_flash) if watching else left
		if state.next_lightning != RunState.NO_LIGHTNING:
			stretch = mini(stretch, state.next_lightning - state.time_of_day)
		if state.next_knock != RunState.NO_KNOCK:
			stretch = mini(stretch, state.next_knock - state.time_of_day)
		if state.ignored_due != RunState.NOTHING_DUE:
			stretch = mini(stretch, state.ignored_due - state.time_of_day)
		if state.next_noise != RunState.NO_NOISE:
			stretch = mini(stretch, state.next_noise - state.time_of_day)
		if on_road():
			stretch = mini(stretch, state.road_left)
		# The siege holds the pursuit where it is, the bow and the rest included.
		var pursued := state.pursuit.phase != Pursuit.AWAY and not siege_active()
		var nearest := _nearest()
		if pursued and state.pursuit.until_due(nearest) != Pursuit.NEVER:
			stretch = mini(stretch, state.pursuit.until_due(nearest))
		var looking := road_clear and state.lookout.left > 0
		if looking:
			stretch = mini(stretch, state.lookout.left)
		var waited := _wear(stretch)
		if watching:
			state.watching_steps += waited
		if pursued:
			state.pursuit.pass_time(waited, nearest)
		if looking:
			state.lookout.left -= waited
		_wear_crowd(waited)
		state.time_of_day += waited
		if on_road():
			state.road_left -= waited
		_burn_time(waited)
		left -= waited
	if _perceived_at_door() != before:
		_perceived = true
	return true


# The time out in a region: the lit lantern burns its oil and the strain counts
# the steps, those in the dark apart. Counted for each stretch between the things
# that fall due, since an arrival may put the lantern out or take its oil (card
# #156), and by whole steps, so a long one ends the same as many short ones (section 2). At the
# refuge the time does neither: the lantern leaves it full. The screens hear of
# it only when the flame changes, or when the visitor at the door can no longer
# be given oil.
func _burn_time(steps: int) -> void:
	if state.region == &"" or steps <= 0:
		return
	var before := flame()
	var lit := steps if lantern_burns() else 0
	var balance := _content.balance()
	var per_oil := _steps_per_oil(balance) if balance != null else 0
	# The last drop has no oil to burn: it lights the visit whatever the time.
	if lit > 0 and state.oil > 0 and per_oil > 0:
		lit = clampi(state.oil * per_oil - state.oil_steps, 0, steps)
		state.oil_steps += lit
		@warning_ignore("integer_division")
		var burned := state.oil_steps / per_oil
		state.oil -= burned
		state.oil_steps %= per_oil
		if burned > 0 and _oil_option_lost(burned):
			_perceived = true
	state.steps_out += steps
	state.steps_dark += steps - lit
	_turn_stop(lit, steps - lit)
	if flame() != before:
		_perceived = true


# In the light it goes on only until it is back at rest; in the dark, round and
# round. The light comes first: within a stretch it can only go out.
func _turn_stop(lit: int, dark: int) -> void:
	var whole := turn_length()
	if whole <= 0:
		return
	if state.turn_steps > 0:
		state.turn_steps = state.turn_steps + lit if state.turn_steps + lit < whole else 0
	state.turn_steps = (state.turn_steps + dark) % whole


# What the time reached falls in the order it falls, so a lightning after a
# knock lights whoever knocked; the knock wins a tie (card #94), and the plan of
# an ignored visitor comes before the lightning too, which then lights the face
# at the window (card #98).
func _fall_due() -> void:
	while not (run_ended() or ringmaster_waits()):
		var lightning := state.next_lightning if state.next_lightning != RunState.NO_LIGHTNING and state.time_of_day >= state.next_lightning else -1
		var knock := state.next_knock if state.next_knock != RunState.NO_KNOCK and state.time_of_day >= state.next_knock else -1
		var ignored := state.ignored_due if state.ignored_due != RunState.NOTHING_DUE and state.time_of_day >= state.ignored_due else -1
		if knock >= 0 and (ignored < 0 or knock <= ignored) and (lightning < 0 or knock <= lightning):
			state.next_knock = RunState.NO_KNOCK
			_knock()
		elif ignored >= 0 and (lightning < 0 or ignored <= lightning):
			_ignored_due()
		elif lightning >= 0:
			_strike()
			state.next_lightning = _after_a_gap(state.next_lightning)
		# Last: a noise changes nothing the others read (card #99).
		elif state.next_noise != RunState.NO_NOISE and state.time_of_day >= state.next_noise:
			_make_noise()
		elif state.pursuit.until_due(_nearest()) == 0:
			_pursue_on()
		# After him: his coming is never told in the instant he arrives.
		elif lookout() != &"" and state.lookout.left <= 0 and road_behind_clear():
			_look_out()
		# The very last: whatever else falls in that instant fell on the road.
		elif on_road() and state.road_left <= 0:
			_arrive()
		else:
			return


# How many steps of the lit lantern burn a point; 0 when the time burns none.
static func _steps_per_oil(balance: BalanceDef) -> int:
	return roundi(balance.seconds_per_oil * PassTime.STEPS_PER_SECOND)


# Whether the points just burned left too little oil for an option of the talk at
# the door, which goes from the screen. Asked only when a point burns: the talk is
# read back from the facts, too much for every step.
func _oil_option_lost(burned: int) -> bool:
	var visitor_id := visitor_at_door()
	var prop := offered_prop(visitor_id)
	if prop != null and prop.trade.oil > state.oil and prop.trade.oil <= state.oil + burned:
		return true
	var said := _line_now(visitor_id, _encounter_facts(visitor_id)) if visitor_id != &"" else null
	return said != null and said.choices.any(func(option: ChoiceDef) -> bool:
		return option != null and StringName(option.effect) == ChoiceDef.GIVE_OIL and option.oil > state.oil and option.oil <= state.oil + burned)


# What the player perceives of the time at the door: who knocks, their mood and
# their sighs.
func _perceived_at_door() -> Array:
	var visitor_id := visitor_at_door()
	return [visitor_id, visitor_mood(visitor_id), visitor_sighs(visitor_id)]


# Wears these steps off the visitor at the door (docs/brainstorm.md, "A paciência
# por tempo") and returns how many passed with them: all, unless the time sent
# the visitor away first, and the rest falls on whoever knocks next. Away from
# the door's post, the time stops where the actions of N still fit
# (_reserve_steps), so N holds from anywhere in the cabin; it never gives back
# what the door already wore. The floor and the wear read only the catalog and
# the actions, never the nature, so a human and an impostor wait alike.
func _wear(steps: int) -> int:
	var visitor_id := visitor_at_door()
	var def := _content.visitor(visitor_id) if visitor_id != &"" else null
	var per_point := _steps_per_point(def) if def != null else 0
	# Without a balance the door has no rules at all (visitor_mood): no floor to
	# keep, so the time wears nobody.
	if per_point <= 0 or _content.balance() == null:
		return steps
	var visitor := state.visitors[visitor_id]
	var left := def.patience * per_point - visitor.patience_spent * per_point - visitor.worn_steps
	var wearing := _worn_in(steps)
	if state.post != RunState.POST_DOOR:
		visitor.worn_steps += clampi(left - _reserve_steps(def, visitor.actions_taken) - 1, 0, wearing)
		_share_patience(0, wearing)
		return steps
	# Whoever ran out before comes back in a later expedition to be answered (card
	# #94): the time only sends away a visitor it wears out now.
	if left <= 0:
		return steps
	var worn := mini(left, wearing)
	visitor.worn_steps += worn
	_share_patience(0, worn)
	if _out_of_patience(visitor, def):
		_record(FactTypes.WAITED_OUT, {"visitor": visitor_id})
		_send_away(visitor)
	if worn < wearing:
		return mini(steps, ceili(worn / _wear_factor()))
	return steps


# Wears these steps off whoever waits in the siege's crowd (card #49), as away
# from the door: never below what N needs once they are called, when their
# encounter starts with no action taken.
func _wear_crowd(steps: int) -> void:
	var waiting := crowd()
	if waiting.is_empty() or _content.balance() == null:
		return
	var wearing := _worn_in(steps)
	for visitor_id: StringName in waiting:
		var def := _content.visitor(visitor_id)
		var per_point := _steps_per_point(def)
		if per_point <= 0:
			continue
		var visitor := state.visitors[visitor_id]
		var left := def.patience * per_point - visitor.patience_spent * per_point - visitor.worn_steps
		visitor.worn_steps += clampi(left - _reserve_steps(def, 0) - 1, 0, wearing)


# The patience, in steps, the time wears in these steps from now: as many, or
# siege_wear_factor times as many during the siege. Counted from the clock, so
# a factor like 1.5 wears 3 steps every 2 whether time passes a step at a time
# or all at once.
func _worn_in(steps: int) -> int:
	var factor := _wear_factor()
	return floori((state.time_of_day + steps) * factor) - floori(state.time_of_day * factor)


func _wear_factor() -> float:
	var balance := _content.balance()
	return balance.siege_wear_factor if balance != null and siege_active() else 1.0


# The patience, in steps, the time leaves this visitor away from the door: what
# the dearest way to show N tells costs, played after the actions already taken
# in the encounter (their insistence counts), with the door's seconds before
# each action and once more to answer (BalanceDef.door_seconds_per_action).
# Dearest over every set of N tells a creature may draw, cheapest over the sets
# of actions that show them: the floor cannot hang on the drawn tells, or
# waiting would tell an impostor from a human; the actions taken are the
# player's, the same for both. The opening's discount is left out: it only
# makes the actions cheaper. In the siege (#49) the door's seconds wear at its
# pace, and the floor keeps them at that pace. Asked only with a balance (_wear).
func _reserve_steps(def: VisitorDef, actions_taken: int) -> int:
	var factor := _wear_factor()
	var key := StringName("%s@%d@%s" % [def.id, actions_taken, factor])
	if _content.patience_reserves.has(key):
		return _content.patience_reserves[key]
	var balance := _content.balance()
	var actions := _content.investigations()
	var per_point := _steps_per_point(def)
	var door_steps := ceili(roundi(balance.door_seconds_per_action * PassTime.STEPS_PER_SECOND) * factor)
	var sought: Array[TellDef] = []
	for tell: TellDef in balance.impostor_tells:
		if tell != null and tell.counts_for_minimum() and not sought.has(tell):
			sought.append(tell)
	var reserve := door_steps
	var size := mini(balance.impostor_min_tells, sought.size())
	for tells: Array[TellDef] in _subsets_of_size(sought, size):
		var cheapest := -1
		for mask: int in range(1 << actions.size()):
			var shown := tells.all(func(tell: TellDef) -> bool: return _shown_by_mask(tell, actions, mask))
			if not shown:
				continue
			var steps := door_steps
			var nth := actions_taken
			for i: int in actions.size():
				if mask & (1 << i):
					nth += 1
					steps += _price(def, actions[i], _reserve_cost(def, actions[i]), nth, balance) * per_point + door_steps
			cheapest = steps if cheapest < 0 else mini(cheapest, steps)
		reserve = maxi(reserve, cheapest)
	_content.patience_reserves[key] = reserve
	return reserve


# What an action costs before the insistence, for the reserve: its own price,
# or with a visitor who talks, the dearest option of the dialogue that is that
# action (card #89), whichever the line offers; the opening is left out, its
# discount only makes it cheaper.
static func _reserve_cost(def: VisitorDef, action: InvestigationDef) -> int:
	if def.greeting == null or action.choice_effect == &"":
		return action.patience_cost
	var dearest := 0
	for said: LineDef in ContentDB.lines_of(def):
		for option: ChoiceDef in said.choices:
			if option != null and StringName(option.effect) == action.choice_effect and not option.opening:
				dearest = maxi(dearest, option.patience_cost)
	return dearest


static func _shown_by_mask(tell: TellDef, actions: Array[InvestigationDef], mask: int) -> bool:
	for i: int in actions.size():
		if mask & (1 << i) and tell.revealed_by.any(func(action: InvestigationDef) -> bool: return action != null and action.id == actions[i].id):
			return true
	return false


static func _subsets_of_size(pool: Array[TellDef], size: int) -> Array[Array]:
	var found: Array[Array] = []
	for mask: int in range(1 << pool.size()):
		var subset: Array[TellDef] = []
		for i: int in pool.size():
			if mask & (1 << i):
				subset.append(pool[i])
		if subset.size() == size:
			found.append(subset)
	return found


# The day's weather and its first lightning, from the weather generator (section
# 6), which nothing else draws from: neither the visitors nor the player's
# actions move when a lightning falls, so it comes the same for a human and an
# impostor (docs/brainstorm.md, "A espera").
func _draw_weather() -> void:
	state.weather = weather_for(state.rngs.get_rng(RunRngs.WEATHER).randf(), _content.balance())
	state.next_lightning = _after_a_gap(state.time_of_day)


# When the lightning after this time of day falls: half the weather's average
# gap to half again, never in the same step. The roll is drawn even for a weather
# with no lightning, so the generator moves the same whatever the balance says.
func _after_a_gap(from: int) -> int:
	var balance := _content.balance()
	var roll := state.rngs.get_rng(RunRngs.WEATHER).randf_range(0.5, 1.5)
	var every := 0.0
	if balance != null:
		match state.weather:
			RunState.WEATHER_DRY:
				every = balance.lightning_every_dry
			RunState.WEATHER_RAIN:
				every = balance.lightning_every_rain
			RunState.WEATHER_STORM:
				every = balance.lightning_every_storm
	if every <= 0.0:
		return RunState.NO_LIGHTNING
	return from + maxi(1, roundi(every * roll * PassTime.STEPS_PER_SECOND))


# A lightning shows what the player looks at when it falls (card #90): the
# visitor at the door, through the gap opened in this encounter or from the
# periscope, or the stop, from the window or the periscope, with nobody at the
# door. Walking, or at the hatch, the player sees only the flash. The fact names
# what it showed, so the screens light nothing the core did not count.
func _strike() -> void:
	_perceived = true
	var visitor_id := visitor_at_door()
	var lit_stop := &""
	var through_window := state.post == RunState.POST_WINDOW and not state.window_covered
	# The besieged stop is lit too, with its crowd, though nothing is found there.
	if visitor_id == &"" and can_watch_stop() and (through_window or state.post == RunState.POST_PERISCOPE):
		lit_stop = current_stop()
	var seen := visitor_id if visitor_id != &"" and _sees_the_visitor(visitor_id) else &""
	# The face at the window is lit for a player at it (card #98), when the flash
	# showed nobody at the door, but shows no tell: the window has no backdrop
	# for a shadow to fall on, so the lightning's tells show at the door only.
	var lit := seen
	if lit == &"" and through_window:
		lit = face_at_window()
	_record(FactTypes.LIGHTNING_STRUCK, {"post": state.post, "stop": lit_stop, "visitor": lit})
	if lit_stop != &"":
		for find_id: StringName in finds_shown_by_lightning():
			if state.facts.count(FactTypes.FIND_SEEN, {"stop": lit_stop, "find": find_id}) == 0:
				_record(FactTypes.FIND_SEEN, {"stop": lit_stop, "find": find_id})
	if seen != &"":
		for tell_id: StringName in _tells_of(state.visitors[seen]):
			var tell := _content.tell(tell_id)
			if tell != null and tell.shown_by_lightning:
				_see_tell(seen, tell_id)


func _sees_the_visitor(visitor_id: StringName) -> bool:
	if state.post == RunState.POST_PERISCOPE:
		return true
	return state.post == RunState.POST_DOOR and investigated_this_encounter(visitor_id, DOOR_GAP)


# From walking only: the player gets up from one post and walks to the next.
func _enter_post(post: StringName) -> bool:
	if state.post != RunState.WALKING or not RunState.POSTS.has(post):
		return false
	state.post = post
	if post == RunState.POST_WINDOW:
		_look_at_face()
	return true


func _leave_post() -> bool:
	if state.post == RunState.WALKING:
		return false
	state.post = RunState.WALKING
	return true


# A run saved before the door rules (save_version 1) has impostors with no
# tells, which a valid catalog never draws (N is at least one). Those runs never
# took a number from the tells generator, so drawing now, in the same order as
# start(), gives the tells a new run with that seed would have.
func _draw_tells_saved_before_them() -> void:
	var missing := false
	for id: StringName in state.visitors:
		var visitor := state.visitors[id]
		missing = missing or (visitor.nature == VisitorInstance.IMPOSTOR and visitor.tells.is_empty())
	if not missing:
		return
	var rng := state.rngs.get_rng(RunRngs.TELLS)
	for def: VisitorDef in _content.visitors():
		var tells := draw_tells(_content.balance(), rng)
		var visitor: VisitorInstance = state.visitors.get(def.id)
		if visitor != null and visitor.nature == VisitorInstance.IMPOSTOR and visitor.tells.is_empty():
			visitor.tells = tells


func _check_rules(checkpoint: StringName) -> void:
	for rule: ConsequenceRuleDef in _content.rules_at(checkpoint):
		if Conditions.holds(rule.condition, state.facts):
			_record(FactTypes.RULE_FIRED, {"rule": rule.id})


func _record(type: StringName, args: Dictionary = {}) -> void:
	var fact := state.facts.record(type, state.day, args)
	if fact == null:
		return
	# The first fact about a visitor since they knocked opens their encounter.
	var visitor: VisitorInstance = state.visitors.get(StringName(args.get("visitor", "")))
	if visitor != null and visitor.encounter_from == VisitorInstance.NOT_YET:
		visitor.encounter_from = state.facts.size() - 1
	fact_recorded.emit(fact)
