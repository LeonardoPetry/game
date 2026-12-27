# Plays the end of the show at the theater (card #179; docs/run.md, section 6) with the
# game's own commands and winch, to know whether a player alone can lower the curtain
# before the Apresentador gets there: how he is held off by looking back, what the noise
# costs, and what somebody aboard is worth. No screen: the seconds the player takes to get
# up, look and come back are given here, measured in the cabin by hand.
class_name CurtainSimulator
extends RefCounted

## How the player winds: always held, in bursts let go before the rope is pulled back, or
## never fast enough to be heard.
enum Winding { HELD, BURSTS, QUIET }

const STEP := 1.0 / 30.0
## From the winch to the gap of the door, and back to it.
const WALK := 3.0
const LOOK := 1.2
const LET_GO_AT := 0.65
const LONGEST := 400.0
const THEATER := &"map_node.feira.mask_theater"


class Outcome:
	var ending := &""
	var seconds := 0.0
	var taken := 0
	var yanks := 0
	var lowest_share := 0.0


## Plays it with him this many seconds behind as the rope is tied, looking back this many
## times, when he is nearer than `look_at` seconds, with this many humans aboard.
static func play(content: ContentDB, behind: float, winding: Winding, looks: int, humans := 0, look_at := 30.0) -> Outcome:
	var rules := at_theater(content, humans)
	rules.state.pursuit.come(roundi(behind * PassTime.STEPS_PER_SECOND))
	var numbers := content.balance()
	var winch := Winch.new()
	rules.submit(EnterPost.new(RunState.POST_HATCH))
	winch.length = numbers.curtain_teeth / float(Winch.TEETH)
	winch.yanked.connect(func() -> void: rules.submit(YankRope.new()))
	var outcome := Outcome.new()
	var time := 0.0
	var held := true
	var loud := 0.0
	var due := 0.0
	var looked := 0
	# Seconds left of the walk to the door and back.
	var away := 0.0
	while not rules.run_ended() and time < LONGEST:
		time += STEP
		if rules.ringmaster_waits():
			rules.submit(LeavePost.new())
			rules.submit(PointOut.new(rules.within_his_reach()[0]))
			outcome.taken += 1
			looked = 0
			winch.stop()
			away = WALK
			continue
		due += STEP * PassTime.STEPS_PER_SECOND
		if due >= 1.0:
			rules.submit(PassTime.new(floori(due)))
			due -= floorf(due)
		if away > 0.0:
			var before := away
			away -= STEP
			if before > WALK + LOOK and away <= WALK + LOOK:
				rules.submit(LeavePost.new())
				rules.submit(EnterPost.new(RunState.POST_DOOR))
				rules.submit(WatchRoad.new())
			if before > WALK and away <= WALK:
				rules.submit(StopWatchingRoad.new())
				rules.submit(LeavePost.new())
			if away <= 0.0:
				rules.submit(EnterPost.new(RunState.POST_HATCH))
			continue
		if looked < looks and rules.state.pursuit.phase == Pursuit.COMING and rules.ringmaster_seconds() < look_at:
			looked += 1
			winch.stop()
			away = WALK + LOOK + WALK
			continue
		match winding:
			Winding.HELD:
				held = true
			Winding.BURSTS:
				held = winch.strain < LET_GO_AT if held else winch.strain <= 0.05
			Winding.QUIET:
				held = winch.speed < numbers.winch_quiet_speed - 0.03
		winch.step(STEP, held, numbers)
		loud += winch.noise(numbers) * STEP * PassTime.STEPS_PER_SECOND
		if loud >= Winch.PARCEL:
			loud -= Winch.PARCEL
			rules.submit(RattleWinch.new(Winch.PARCEL))
		var teeth := Winch.teeth_in(winch.progress, numbers.curtain_teeth) - rules.state.curtain
		if teeth > 0:
			rules.submit(LowerCurtain.new(teeth))
		outcome.lowest_share = maxf(outcome.lowest_share, rules.curtain_share())
	outcome.ending = rules.ending()
	outcome.seconds = time
	outcome.yanks = rules.state.facts.count(FactTypes.CURTAIN_YANKED)
	return outcome


## The run in the third expedition, at the theater, with the three pieces on the stage.
static func at_theater(content: ContentDB, humans: int) -> RunRules:
	var rules := RunRules.start(content, 1)
	var facts := rules.state.facts
	var region := &"region.feira"
	for trip: int in 2:
		facts.record(FactTypes.REGION_ENTERED, 1, {"region": region})
		facts.record(FactTypes.REFUGE_RETURNED, 1)
	for piece: StringName in RunRules.STAGE_ORDER:
		facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": "stop.simulated", "find": "find.%s" % piece})
	rules.submit(EnterRegion.new(region))
	for index: int in humans:
		var id := content.visitors()[index].id
		rules.state.visitors[id].place = VisitorInstance.INSIDE
		rules.state.visitors[id].nature = VisitorInstance.HUMAN
		facts.record(FactTypes.DOOR_OPENED, 1, {"visitor": id})
	facts.record(FactTypes.ROAD_TAKEN, 1, {"road": "road.feira.to_wreck", "from": rules.state.map_node, "lit": FactTypes.LIT})
	rules.state.map_node = THEATER
	rules.state.next_knock = RunState.NO_KNOCK
	for piece: StringName in RunRules.STAGE_ORDER:
		rules.submit(SetPiece.new(piece))
	return rules
