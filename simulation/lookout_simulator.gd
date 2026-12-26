# What the errors of whoever keeps watch say of what they are (card #162): many
# expeditions through the same RunRules as the game, with the same seeds for a human
# and an impostor, counting the words told wrong. The game hides whether a word was
# wrong; here it is known by comparing it with the road as it was when they looked.
# The card asks that the errors alone never tell an impostor from a human for sure:
# the best guess there is from the count, over a whole expedition checked word by
# word, stays short of CERTAIN. The counts only one nature had are printed too, and
# not judged: they are the ends of the spread, which a larger batch fills.
# Left out on purpose: the player's own time to check each word, which only makes it
# harder, and the tells of the door, which are the door simulator's.
class_name LookoutSimulator
extends RefCounted

const REGION := &"region.feira"
const WATCHER := &"visitor.gravedigger"
## The road seconds of a long expedition of the Feira.
const SECONDS := 420
## The share of right guesses from which the errors would be a verdict.
const CERTAIN := 0.8
const SHORT_BATCH := 60


class Report:
	extends RefCounted
	## How many expeditions of each nature had each count of errors.
	var errors: Dictionary[StringName, Dictionary] = {VisitorInstance.HUMAN: {}, VisitorInstance.IMPOSTOR: {}}
	var told: Dictionary[StringName, int] = {VisitorInstance.HUMAN: 0, VisitorInstance.IMPOSTOR: 0}
	var wrong: Dictionary[StringName, int] = {VisitorInstance.HUMAN: 0, VisitorInstance.IMPOSTOR: 0}
	var expeditions := 0

	## The best share of right guesses anyone can make from the count of errors.
	func best_guess() -> float:
		var right := 0
		for count: int in _counts():
			right += maxi(_at(VisitorInstance.HUMAN, count), _at(VisitorInstance.IMPOSTOR, count))
		return right / float(2 * expeditions)

	## The share of each nature's expeditions with a count the other never had.
	func given_away(nature: StringName) -> float:
		var other := VisitorInstance.HUMAN if nature == VisitorInstance.IMPOSTOR else VisitorInstance.IMPOSTOR
		var alone := 0
		for count: int in _counts():
			if _at(other, count) == 0:
				alone += _at(nature, count)
		return alone / float(expeditions)

	func wrong_share(nature: StringName) -> float:
		return wrong[nature] / float(maxi(1, told[nature]))

	func passed() -> bool:
		return expeditions > 0 and mini(wrong[VisitorInstance.HUMAN], wrong[VisitorInstance.IMPOSTOR]) > 0 and best_guess() < CERTAIN

	func summary() -> String:
		var lines := PackedStringArray(["%d expedições de cada natureza" % expeditions])
		for nature: StringName in VisitorInstance.NATURES:
			lines.append("%s: %.1f avisos por expedição, %.1f%% errados, %.2f%% das expedições com uma conta de erros que só essa natureza teve; erros por expedição: %s" % [
				nature, told[nature] / float(maxi(1, expeditions)), 100.0 * wrong_share(nature), 100.0 * given_away(nature), _spread(nature),
			])
		lines.append("melhor palpite só pela conta de erros: %.1f%% (moeda 50%%, limite %.0f%%)" % [100.0 * best_guess(), 100.0 * CERTAIN])
		return "\n".join(lines)

	func _spread(nature: StringName) -> String:
		var parts := PackedStringArray()
		for count: int in _counts():
			parts.append("%d×%d" % [count, _at(nature, count)])
		return " ".join(parts)

	func _counts() -> Array[int]:
		var counts: Array[int] = []
		for nature: StringName in errors:
			for count: int in errors[nature]:
				if not counts.has(count):
					counts.append(count)
		counts.sort()
		return counts

	func _at(nature: StringName, count: int) -> int:
		return errors[nature].get(count, 0)


static func run_batch(content: ContentDB, first_seed: int, expeditions: int) -> Report:
	var report := Report.new()
	report.expeditions = expeditions
	for run_seed: int in range(first_seed, first_seed + expeditions):
		for nature: StringName in VisitorInstance.NATURES:
			var counted := _expedition(content, run_seed, nature)
			report.told[nature] += counted.x
			report.wrong[nature] += counted.y
			report.errors[nature][counted.y] = report.errors[nature].get(counted.y, 0) + 1
	return report


# The words told in the third expedition's time, and how many were wrong. The road
# is held clear and he goes and comes, so each word has somebody or nobody to be
# wrong about.
static func _expedition(content: ContentDB, run_seed: int, nature: StringName) -> Vector2i:
	var rules := RunRules.start(content, run_seed)
	rules.state.visitors[WATCHER].place = VisitorInstance.INSIDE
	rules.state.visitors[WATCHER].nature = nature
	rules.submit(ChooseTraveller.new(WATCHER, VisitorInstance.INSIDE))
	rules.submit(EnterRegion.new(REGION))
	rules.submit(AskLookout.new(WATCHER))
	var counted := Vector2i.ZERO
	var seen := false
	for second: int in SECONDS:
		# Half a minute with him far behind, half a minute with nobody.
		@warning_ignore("integer_division")
		var there := (second / 30) % 2 == 1
		rules.state.pursuit = Pursuit.new()
		if there:
			rules.state.pursuit.come(4000)
		var log_size := rules.state.facts.size()
		var saw := rules.state.lookout.saw
		rules.submit(PassTime.new(PassTime.STEPS_PER_SECOND))
		if saw == &"" and rules.state.lookout.saw != &"":
			seen = there
		for fact: Fact in rules.state.facts.entries().slice(log_size):
			if fact.type != FactTypes.LOOKOUT_TOLD:
				continue
			var truth := seen if saw != &"" else there
			counted.x += 1
			counted.y += 1 if (StringName(fact.args["sight"]) != Lookout.NOBODY) != truth else 0
	return counted
