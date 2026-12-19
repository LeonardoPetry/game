# The minimal simulator (card #52; docs/arquitetura.md, sections 13 and 14):
# plays many drawn runs through the same RunRules as the game and checks the
# N/M rule of the door (docs/brainstorm.md, "Equilíbrio para não punir demais").
# An impostor must show at least N tells in one encounter, while it is still at
# the door: a tell seen as it forces the door comes too late to decide, and the
# brainstorm asks that every run be solvable by observation. A human must show
# at most M quirks over the whole run, counting the action that ends its
# patience, since that one was seen.
# Each impostor is measured in the best case: every set of investigation
# actions is played and the one that shows most counts. A player does not know
# which set that is; how a player who guesses fares is for the playtest and #64.
# The sets double with each action of content/door (5 today, 32 replays a run).
# The tells of the weather (TellDef.by_weather) never count for N (card #90):
# rain and lightning are luck, which no set of actions brings about, even when a
# lightning falls in the time the simulator passes; a human's quirks all count
# for M, weather or not.
# The time wears the patience (card #91), so each impostor is played in the
# worst case the rules allow: the player away from the door until the time
# reaches the floor, then at the door's post, waiting the balance's
# door_seconds_per_action before each action and once more to answer. Only the
# first visitor knocks at the start (card #94), so each impostor is called to
# the door as a road would bring them; whoever knocks there is ignored first,
# and the impostor too once measured. Leaving the door after some actions is
# left to the core tests: the floor then prices the rest of N after them.
# With a visitor who talks (card #89), asking and waiting are the options of the
# talk that cost patience: the first one offered of that action, walking the
# free talk forward when the line offers none. Every such option reveals what
# its action reveals, so which one never changes the tells, and the cheaper
# opening is left out, which can only show fewer.
# Left out on purpose: an impostor's N spread over several encounters (holding
# the door and coming back is stricter to leave out: a catalog that fails here
# may still be fair, never the reverse), finals being reachable and runs never
# locking up, which need the flow and the endings of later cards.
class_name DoorSimulator
extends RefCounted

## Runs in the gate's batch (tools/test.sh, through tests/simulation/).
const SHORT_BATCH := 200
## Runs when it is called by hand (simulation/run_door_simulation.gd).
const LONG_BATCH := 10000


## What a batch found.
class Report:
	extends RefCounted

	var runs := 0
	## One per visitor per run.
	var impostors := 0
	var humans := 0
	## The fewest tells an impostor showed at the door; -1 when none was drawn.
	var fewest_impostor_tells := -1
	## The most quirks a human showed; -1 when none was drawn.
	var most_human_tells := -1
	## One line per visitor that broke N or M in a run, with the seed that
	## replays it.
	var violations := PackedStringArray()

	func passed() -> bool:
		return violations.is_empty()

	## False when the batch never drew an impostor or never a human, so N or M
	## went unchecked although nothing failed.
	func drew_both() -> bool:
		return impostors > 0 and humans > 0

	func summary() -> String:
		var lines := PackedStringArray([
			"runs: %d" % runs,
			"impostores: %d (menos sinais na porta: %d)" % [impostors, fewest_impostor_tells],
			"humanos: %d (mais manias vistas: %d)" % [humans, most_human_tells],
			"violações: %d" % violations.size(),
		])
		# Enough to replay the first failures; the rest repeat them.
		lines.append_array(violations.slice(0, 20))
		return "\n".join(lines)


## Plays the runs with seeds first_seed, first_seed + 1, ... and checks N and M
## for every visitor of each.
static func run_batch(content: ContentDB, first_seed: int, runs: int) -> Report:
	var report := Report.new()
	var balance := content.balance()
	for run_seed: int in range(first_seed, first_seed + runs):
		report.runs += 1
		var shown := _shown(content, run_seed)
		for id: StringName in shown:
			var most: int = shown[id][1]
			if shown[id][0] == VisitorInstance.IMPOSTOR:
				report.impostors += 1
				report.fewest_impostor_tells = most if report.fewest_impostor_tells < 0 else mini(report.fewest_impostor_tells, most)
				if most < balance.impostor_min_tells:
					report.violations.append("seed %d: %s, impostor, mostra %d sinais na porta; N é %d" % [run_seed, id, most, balance.impostor_min_tells])
			else:
				report.humans += 1
				report.most_human_tells = maxi(report.most_human_tells, most)
				if most > balance.human_max_false_tells:
					report.violations.append("seed %d: %s, humano, mostra %d manias; M é %d" % [run_seed, id, most, balance.human_max_false_tells])
	return report


# [nature, most tells shown] for each visitor of the run.
static func _shown(content: ContentDB, run_seed: int) -> Dictionary[StringName, Array]:
	var shown: Dictionary[StringName, Array] = {}
	var rules := RunRules.start(content, run_seed)
	for id: StringName in rules.state.visitors:
		shown[id] = [rules.state.visitors[id].nature, 0]
	_impostors_at_the_door(content, run_seed, shown)
	_humans_over_the_run(rules, content, shown)
	return shown


# Every set of actions, in id order. A set that leaves the impostor at the door
# costs the same in any order, since insistence grows with the number of
# actions and not with which, and every action waits the same seconds before
# it, so no order shows more. Visitors do not affect each other at the door, so
# one replay per set plays all the impostors, each in turn.
static func _impostors_at_the_door(content: ContentDB, run_seed: int, shown: Dictionary[StringName, Array]) -> void:
	if not shown.values().any(func(entry: Array) -> bool: return entry[0] == VisitorInstance.IMPOSTOR):
		return
	var actions := content.investigations()
	var door_steps := roundi(content.balance().door_seconds_per_action * PassTime.STEPS_PER_SECOND)
	for mask: int in range(1 << actions.size()):
		var rules := RunRules.start(content, run_seed)
		for id: StringName in shown:
			if shown[id][0] == VisitorInstance.IMPOSTOR:
				_call_to_the_door(rules, id)
				_wait_down_to_the_floor(rules, content.visitor(id))
				rules.submit(EnterPost.new(RunState.POST_DOOR))
				for i: int in actions.size():
					if mask & (1 << i) and rules.state.visitors[id].place == VisitorInstance.OUTSIDE:
						rules.submit(PassTime.new(door_steps))
						rules.submit(_investigation(rules, content, id, actions[i].id))
				# The player still has to answer: the impostor must be at the door
				# after the seconds that takes.
				if rules.state.visitors[id].place == VisitorInstance.OUTSIDE:
					rules.submit(PassTime.new(door_steps))
				if rules.state.visitors[id].place == VisitorInstance.OUTSIDE:
					var sought := rules.seen_tells(id).filter(func(tell_id: StringName) -> bool: return not _by_weather(content, tell_id))
					shown[id][1] = maxi(shown[id][1], sought.size())
				rules.submit(LeavePost.new())
				if rules.state.visitors[id].place == VisitorInstance.OUTSIDE:
					rules.submit(IgnoreVisitor.new(id))


# Brings this visitor to the door as a road would (card #94: only the first one
# knocks at the start), ignoring whoever knocks there first.
static func _call_to_the_door(rules: RunRules, visitor_id: StringName) -> void:
	var knocking := rules.visitor_at_door()
	if knocking != &"" and knocking != visitor_id:
		rules.submit(IgnoreVisitor.new(knocking))
	if rules.state.visitors[visitor_id].place != VisitorInstance.OUTSIDE:
		rules.state.visitors[visitor_id].knock_again()


# Away from the door, for as long as the whole patience would take to wear: the
# time stops at the floor, wherever that is.
static func _wait_down_to_the_floor(rules: RunRules, def: VisitorDef) -> void:
	var steps := ceili(def.patience * def.seconds_per_patience * PassTime.STEPS_PER_SECOND)
	if steps > 0:
		rules.submit(PassTime.new(steps))


# Whoever is left out knocks again in a later expedition, a human who ran out of
# patience too, and the action that sends it away still shows what it reveals.
# So over the run every action reaches a human: each one once, brought back to
# the door as a road would bring them whenever the human is not there (card
# #94: the knocks come from the roads, not from the day).
static func _humans_over_the_run(rules: RunRules, content: ContentDB, shown: Dictionary[StringName, Array]) -> void:
	for id: StringName in shown:
		if shown[id][0] != VisitorInstance.HUMAN:
			continue
		for action: InvestigationDef in content.investigations():
			if rules.state.visitors[id].place != VisitorInstance.OUTSIDE:
				rules.state.visitors[id].knock_again()
			rules.submit(_investigation(rules, content, id, action.id))
		shown[id][1] = rules.seen_tells(id).size()


static func _by_weather(content: ContentDB, tell_id: StringName) -> bool:
	var tell := content.tell(tell_id)
	return tell != null and tell.by_weather()


# The command a player gives for this action now: with a visitor who talks, an
# option of the talk that is this action, or the core refuses it and nothing is
# seen. Free talk costs nothing and shows nothing, so walking it to reach such
# an option changes no count; the line's order picks the way.
static func _investigation(rules: RunRules, content: ContentDB, visitor_id: StringName, action_id: StringName) -> VisitorCommand:
	var effect := content.investigation(action_id).choice_effect
	var def := content.visitor(visitor_id)
	if effect == &"" or def == null or def.greeting == null:
		return Investigate.new(visitor_id, action_id)
	for step: int in ContentDB.lines_of(def).size():
		var free_talk := &""
		for choice_id: StringName in rules.choices_offered(visitor_id):
			var option := content.choice(choice_id)
			if StringName(option.effect) == effect and option.patience_cost > 0 and not option.opening:
				return Choose.new(visitor_id, choice_id)
			if free_talk == &"" and StringName(option.effect) == ChoiceDef.SAY and option.patience_cost == 0:
				free_talk = choice_id
		if free_talk == &"":
			break
		rules.submit(Choose.new(visitor_id, free_talk))
	return Investigate.new(visitor_id, action_id)
