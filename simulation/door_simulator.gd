# The minimal simulator (card #52; docs/arquitetura.md, sections 13 and 14):
# plays many drawn runs through the same RunRules as the game and checks the
# N/M rule of the door (docs/brainstorm.md, "Equilíbrio para não punir demais").
# An impostor must show at least N tells while it is still at the door: a tell
# seen as it forces the door comes too late to decide, and the brainstorm asks
# that every run be solvable by observation. A human must show at most M
# quirks, counting the action that ends its patience, since that one was seen.
# Each run is measured in the best case: every set of investigation actions is
# played and the one that shows most counts. A player does not know which set
# that is; how a player who guesses fares is for the playtest and for #64.
# Left out on purpose: finals being reachable and runs never locking up, which
# need the flow and the endings of later cards.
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
		var natures := RunRules.start(content, run_seed).state.visitors
		var shown := _best_case(content, run_seed)
		for id: StringName in natures:
			var most: int = shown[id]
			if natures[id].nature == VisitorInstance.IMPOSTOR:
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


# The most tells each visitor of the run shows over every set of actions: for
# an impostor, only sets that leave it at the door; for a human, any set.
# Visitors do not affect each other at the door, so one replay per set plays
# all of them. Each set is played cheapest first: insistence grows with the
# number of actions, not with which, so that order plays every action of the
# set whenever some order can, and spends the patience last.
static func _best_case(content: ContentDB, run_seed: int) -> Dictionary[StringName, int]:
	var actions := content.investigations()
	var most: Dictionary[StringName, int] = {}
	for mask: int in range(1 << actions.size()):
		var rules := RunRules.start(content, run_seed)
		for id: StringName in rules.state.visitors:
			for action: InvestigationDef in _cheapest_first(rules, id, actions, mask):
				rules.submit(Investigate.new(id, action.id))
			var visitor := rules.state.visitors[id]
			var counts := visitor.nature == VisitorInstance.HUMAN or visitor.place == VisitorInstance.OUTSIDE
			most[id] = maxi(most.get(id, 0), rules.seen_tells(id).size() if counts else 0)
	return most


# The actions of the set by the price the visitor would pay for each as the
# first of the encounter, then by id.
static func _cheapest_first(rules: RunRules, visitor_id: StringName, actions: Array[InvestigationDef], mask: int) -> Array[InvestigationDef]:
	var picked: Array[InvestigationDef] = []
	for i: int in actions.size():
		if mask & (1 << i):
			picked.append(actions[i])
	var price := func(action: InvestigationDef) -> int: return rules.action_cost(visitor_id, action.id)
	picked.sort_custom(func(a: InvestigationDef, b: InvestigationDef) -> bool:
		var price_a: int = price.call(a)
		var price_b: int = price.call(b)
		return price_a < price_b or (price_a == price_b and String(a.id) < String(b.id)))
	return picked
