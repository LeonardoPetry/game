# Full fresh journeys (#183). Only submit changes the run. The observer measures
# costs and checks saves independently of the player's choices. No scene timing,
# scares or simulated aiming errors: the player knows the puzzles and can aim.
class_name JourneySimulator
extends RefCounted

const POLICIES := ["aceitar", "recusar", "investigar", "oleo", "descuidada"]
const REGION := &"region.feira"
const SCOPE := &"investigation.periscope"
const SECOND := PassTime.STEPS_PER_SECOND
# Human times in seconds. Walking, looking and crank rhythm follow #179.
const WALK := CurtainSimulator.WALK
const LOOK := CurtainSimulator.LOOK
const OPEN := 0.6 # Door swing before WatchRoad.
const LEAVE := 8.0 # Cabin ride out of the refuge.
const DECIDE := 3.0 # Pick a side, visitor, meal, graft or sacrifice.
const TALK := 6.0 # Read one reply and consider the next action.
const SCAN := 7.0 # Sweep the stop, long enough for the wheel's first flash.
const AIM := 3.0 # Line up the hook, then wait for the horse if needed.
const QUALITY := 0.8 # Practised, centered throw.
const CHECK := 2.0 # Notice a knock or a change of applause while riding.
const RESUME := 0.05 # Wait for slack before the next burst.
static var looks_per_road := 2 # Reopen once after the first bow. --looks=N asks for more.
const FAST_CLAPS := 0.6 # Listen for the faster rhythm before interrupting the crank.
const TICK := 1.0 / SECOND
const HORSE_WINDOW := 0.1 # Aim within a tenth of a revolution of the front.
const MAX_SECONDS := 3600 # Safety bound, not a defeat.
const MAX_ACTIONS := 20000
const LOSSES := [FactTypes.VISITOR_FELL, FactTypes.VISITOR_FLED, FactTypes.RINGMASTER_TOOK, FactTypes.VISITOR_TAKEN]

class Outcome:
	var run_seed: int
	var policy: String
	var route: String
	var steps := 0
	var stopped := 0
	var trip := 0
	var pieces := {} # Piece -> [expedition, elapsed steps].
	var oil := 0
	var dry := false
	var bows := 0
	var losses := 0
	var bills := 0
	var warned := false
	var unwarned := false
	var ending := &""
	var phase := ""
	var error := ""
	var commands: Array[Command] = []

	func trace() -> String:
		var lines := PackedStringArray()
		for command: Command in commands:
			var args := PackedStringArray()
			for property: Dictionary in command.get_property_list():
				if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					args.append("%s=%s" % [property.name, var_to_str(command.get(property.name))])
			lines.append("%s(%s)" % [command.get_script().get_global_name(), ", ".join(args)])
		return "\n".join(lines)

	func failure() -> String:
		return "%s | Godot %s, save %d, semente %d, política %s, rota %s\n%s" % [
			error, Engine.get_version_info().string, RunSave.SAVE_VERSION, run_seed, policy, route, trace()]


var rules: RunRules
var out := Outcome.new()
var _content: ContentDB
var _fork := 0
var _looks := 0
var _choices := ""
var _theater := false


# Window directions in map order. The turnoff's left bypasses the fork.
static func routes() -> PackedStringArray:
	var all := PackedStringArray()
	for first: String in ["E", "D"]:
		for second: String in ["E", "D"]:
			for branch: String in ["E", "DE", "DD"]:
				for third: String in ["E", "D"]:
					all.append("%s/%s%s/%s" % [first, second, branch, third])
	return all


func _init(content: ContentDB, run_seed: int, policy: String, route: String) -> void:
	_content = content
	out.run_seed = run_seed
	out.policy = policy
	out.route = route
	_choices = route.replace("/", "")
	rules = RunRules.start(content, run_seed)


func play() -> Outcome:
	while _active():
		var before := out.commands.size()
		if rules.current_region() == &"":
			_depart()
		elif rules.on_road():
			_ride()
		else:
			_visit()
		if _active() and before == out.commands.size():
			_fail("sem avanço")
	return out


func _active() -> bool:
	return out.error.is_empty() and out.ending == &""


func _fail(reason: String) -> void:
	if out.error.is_empty():
		out.error = reason


func _loss() -> void:
	if out.losses == 0:
		out.unwarned = not out.warned
	out.losses += 1


func _observe(fact: Fact) -> void:
	if out.ending != &"":
		_fail("fato após run_ended")
	if fact.type in LOSSES or (fact.type == FactTypes.CARRIAGE_ATE and fact.args.visitor != ""):
		_loss()
	match fact.type:
		FactTypes.REGION_ENTERED:
			out.trip += 1
		FactTypes.FIND_COLLECTED:
			var piece := _content.find(fact.args.find).show_piece
			if piece != &"":
				if out.pieces.has(piece):
					_fail("peça duplicada " + String(piece))
				out.pieces[piece] = [out.trip, out.steps]
		FactTypes.HUNGER_DUE:
			out.bills += 1
		FactTypes.RINGMASTER_BOWED:
			out.bows += 1
		FactTypes.RINGMASTER_TOOK:
			if out.trip == 1:
				_fail("captura na primeira saída")
		FactTypes.RUN_ENDED:
			out.ending = StringName(fact.args.ending)
			if out.trip == 1 and out.ending == FactTypes.PLAYER_TAKEN:
				_fail("captura na primeira saída")
			if out.ending == FactTypes.LAST_NIGHT:
				_fail("última noite em partida nova")
			if out.ending != FactTypes.CURTAIN:
				out.phase = "teatro" if _theater else "saída %d" % out.trip
				if out.losses == 0:
					out.unwarned = not out.warned


func _checkpoint() -> void:
	if rules.carriage_node() == CurtainSimulator.THEATER:
		_theater = true
		if not rules.show_complete():
			_fail("teatro sem as três peças")
	if RunSave.from_text(RunSave.to_text(rules.state)) == null:
		_fail("save recusado")


func _send(command: Command) -> void:
	if not _active():
		return
	out.commands.append(command)
	var oil := rules.oil_left()
	var moving := rules.on_road()
	var logged := rules.state.facts.size()
	if not rules.submit(command):
		_fail("comando recusado, sem avanço")
		return
	# Check actual log order even if a rule forgot to emit its signal.
	if rules.state.facts.size() > logged:
		var facts := rules.state.facts.entries()
		for index: int in range(logged, facts.size()):
			_observe(facts[index])
	out.oil += maxi(0, oil - rules.oil_left())
	out.dry = out.dry or rules.oil_left() == 0
	# GameSounds claps immediately when proximity becomes nonnegative.
	if not out.warned:
		out.warned = rules.ringmaster_proximity() >= 0 or (rules.watches_road() and rules.ringmaster_bows())
	if (moving and not rules.on_road()) or command is ReturnToRefuge or command is EnterRegion or out.ending != &"":
		_checkpoint()
	if out.commands.size() > MAX_ACTIONS or out.steps > MAX_SECONDS * SECOND:
		_fail("limite de segurança, sem avanço confirmado")


func _wait(seconds: float) -> void:
	if not _active():
		return
	var steps := roundi(seconds * SECOND)
	# A long frame would silently spend his patience after a capture.
	# Close applause is a screen cue. Advance tick by tick through it.
	if steps > 1 and rules.ringmaster_proximity() > FAST_CLAPS:
		for tick: int in steps:
			if not _active():
				return
			_wait(TICK)
		return
	var moving := mini(steps, roundi(rules.road_seconds_left() * SECOND))
	var before := rules.state.time_of_day
	out.steps += steps
	_send(PassTime.new(steps))
	var elapsed := rules.state.time_of_day - before
	out.stopped += maxi(0, elapsed - moving)
	if out.ending != &"":
		out.steps -= steps - elapsed
	if _active() and rules.ringmaster_waits():
		# Only his hand moves during the decision.
		out.steps += roundi(DECIDE * SECOND)
		out.stopped += roundi(DECIDE * SECOND)
		_send(PassTime.new(roundi(DECIDE * SECOND)))
		if _active():
			_send(PointOut.new(rules.within_his_reach()[0]))


func _leave() -> void:
	if rules.state.post != RunState.WALKING:
		_send(LeavePost.new())


func _post(post: StringName) -> void:
	_leave()
	_wait(WALK)
	_send(EnterPost.new(post))


func _depart() -> void:
	if rules.hunger != null:
		_wait(DECIDE)
		var meals := rules.meals()
		_send(FeedCarriage.new(rules.hunger.args.expedition, "" if meals.is_empty() else meals[0], true))
	if not _active():
		return
	if rules.can_graft():
		_wait(DECIDE)
		_send(ChooseGraft.new(ChooseGraft.GLOVE if out.policy == "oleo" else ChooseGraft.NONE))
	for visitor: StringName in rules.at_fire():
		for place: StringName in [VisitorInstance.INSIDE, VisitorInstance.ON_STEP]:
			if rules.can_choose_traveller(visitor, place):
				_wait(DECIDE)
				_send(ChooseTraveller.new(visitor, place))
				break
	_wait(WALK)
	_send(EnterRegion.new(REGION))
	_wait(LEAVE)


func _look() -> void:
	if out.policy == "descuidada" or not rules.road_behind_clear() or rules.ringmaster_proximity() < 0:
		return
	_post(RunState.POST_DOOR)
	_wait(OPEN)
	if rules.can_watch_road():
		_send(WatchRoad.new())
		_wait(LOOK)
	_leave()


func _ride() -> void:
	if rules.visitor_at_door() != &"":
		_answer()
	elif _looks < looks_per_road and out.policy != "descuidada" and rules.ringmaster_proximity() >= 0:
		# Check twice per crossing when applause resumes.
		_looks += 1
		_look()
	else:
		_wait(minf(CHECK, rules.road_seconds_left()))


func _answer() -> void:
	var id := rules.visitor_at_door()
	if id == &"" or not _active():
		return
	_post(RunState.POST_DOOR)
	var accept := out.policy != "recusar"
	if out.policy == "investigar":
		_wait(LOOK)
		if rules.visitor_at_door() == id:
			_send(Investigate.new(id, RunRules.DOOR_GAP))
		for choice: StringName in rules.choices_offered(id):
			if _content.choice(choice).effect == ChoiceDef.SAY:
				_wait(TALK)
				if rules.visitor_at_door() == id:
					_send(Choose.new(id, choice))
				break
		accept = rules.seen_tells(id).size() < 2
	_wait(DECIDE)
	if rules.visitor_at_door() == id:
		if accept and rules.has_room(VisitorInstance.INSIDE):
			_send(OpenDoor.new(id))
		elif accept and rules.has_room(VisitorInstance.ON_STEP):
			_send(LetClimb.new(id))
		else:
			_send(IgnoreVisitor.new(id))
	_leave()


func _visit() -> void:
	_answer()
	if _theater:
		_stage()
		return
	if rules.current_stop() != &"":
		_look()
		_answer()
		if rules.siege_active():
			_post(RunState.POST_WINDOW)
			_wait(SCAN)
			if rules.can_call_from_crowd():
				_send(CallFromCrowd.new(rules.crowd()[0]))
			_leave()
			_answer()
		else:
			_search()
			_gather()
	if not _active():
		return
	_leave()
	_wait(WALK + DECIDE)
	_answer()
	if not _active():
		return
	if rules.can_return_to_refuge():
		_send(ReturnToRefuge.new())
		return
	var left := true
	if not rules.crossroads_at(rules.carriage_node()).is_empty():
		if _fork >= _choices.length():
			_fail("bifurcação fora da rota")
			return
		left = _choices[_fork] == "E"
		_fork += 1
	var road := rules.way_by(left)
	if road == &"":
		_fail("sem estrada ou ação em " + String(rules.carriage_node()))
		return
	if out.policy == "oleo" and rules.lantern_burns():
		_send(PutOutLantern.new())
	_looks = 0
	_send(TravelRoad.new(road))


func _search() -> void:
	# The carousel's note tells the player to turn the light off.
	if not rules.finds_that_turn().is_empty():
		if rules.light_holds_the_stop():
			_send(PutOutLantern.new())
		return
	if out.policy == "oleo" and rules.can_light_lantern():
		_send(LightLantern.new())
	var scope := out.policy == "oleo" or rules.current_stop() == &"stop.feira.ferris_wheel"
	var action := SCOPE if scope else RunRules.LANTERN
	_post(RunState.POST_PERISCOPE if scope else RunState.POST_WINDOW)
	if rules.visitor_at_door() != &"":
		_answer()
		_post(RunState.POST_PERISCOPE if scope else RunState.POST_WINDOW)
	if rules.can_search_stop_with(action) and rules.search_serves(action):
		_send(SearchStop.new(action))
	_wait(SCAN)
	_leave()
	if rules.lantern_hangs_at_window():
		_send(TakeLanternDown.new())
	_answer()


func _target() -> StringName:
	var food := &""
	for id: StringName in rules.finds_to_hook():
		var item := _content.find(id)
		if item.show_piece != &"":
			return id
		if out.policy == "oleo" and item.oil_gain > 0:
			return id
		if item.feeds_carriage and out.trip < 3:
			food = id
	return food


func _gather() -> void:
	while _active() and rules.has_hook():
		_answer()
		if rules.light_holds_the_stop():
			_send(PutOutLantern.new())
		var target := _target()
		if target == &"":
			return
		# Nobody turns their back to throw with the applause this fast.
		if rules.ringmaster_proximity() > FAST_CLAPS:
			_look()
			_answer()
		_post(RunState.POST_HATCH)
		_wait(AIM)
		if rules.finds_that_turn().has(target):
			while _active() and absf(rules.turn_share() - 0.5) > HORSE_WINDOW:
				_wait(TICK)
		if not rules.can_throw_hook() or not rules.finds_to_hook().has(target):
			_leave()
			continue
		_send(PullHook.new(target, QUALITY))
		if rules.held_by() != &"":
			_wind(false)
		if not rules.state.incoming.is_empty():
			_send(DropCargo.new(-1))
		_leave()


func _stage() -> void:
	_look()
	_answer()
	_wait(WALK)
	while _active() and not rules.can_lower_curtain():
		_wait(DECIDE)
		_answer()
		if not _active():
			return
		if rules.piece_to_set() == &"":
			_fail("palco sem ação")
			return
		_send(SetPiece.new(rules.piece_to_set()))
	_post(RunState.POST_HATCH)
	_wind(true)


# Same crank and noise parcels as the screen. Three 30 Hz frames per game tick.
func _wind(curtain: bool) -> void:
	var numbers := _content.balance()
	var winch := Winch.new()
	if curtain:
		winch.length = numbers.curtain_teeth / float(Winch.TEETH)
		winch.begin(rules.curtain_share())
	winch.yanked.connect(func() -> void: _send(YankRope.new()))
	var held := true
	var loud := 0.0
	var looked := false
	while _active() and not winch.over():
		if curtain and not looked and out.policy != "descuidada" and rules.ringmaster_proximity() > FAST_CLAPS:
			looked = true
			winch.stop()
			_look()
			_post(RunState.POST_HATCH)
			winch.begin(rules.curtain_share())
		var losses := out.losses
		_wait(TICK)
		if not _active():
			return
		# The door interrupts the hook. As in HookView, keep the ratchet
		# but lose speed and accumulated noise when returning to it.
		if out.losses != losses or (not curtain and rules.visitor_at_door() != &""):
			winch.stop()
			loud = 0.0
			_answer()
			_post(RunState.POST_HATCH)
			if curtain:
				winch.begin(rules.curtain_share())
			continue
		for frame: int in 3:
			if not _active():
				return
			if out.policy != "descuidada":
				held = winch.strain < CurtainSimulator.LET_GO_AT if held else winch.strain <= RESUME
			winch.step(CurtainSimulator.STEP, held, numbers)
			if winch.speed == 0.0:
				if curtain:
					winch.progress = rules.curtain_share()
				elif rules.held_by() == &"":
					return
			loud += winch.noise(numbers) * CurtainSimulator.STEP * SECOND
			if loud >= Winch.PARCEL:
				loud -= Winch.PARCEL
				_send(RattleWinch.new(Winch.PARCEL))
			if curtain:
				var teeth := Winch.teeth_in(winch.progress, numbers.curtain_teeth) - rules.state.curtain
				if teeth > 0:
					_send(LowerCurtain.new(teeth))
			if winch.over():
				break
	if not curtain:
		_send(WindIn.new())
