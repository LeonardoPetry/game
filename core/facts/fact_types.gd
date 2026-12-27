# The closed vocabulary of fact types (docs/arquitetura.md, section 4). Content
# rules count facts by these names, so a type may be added at any time but never
# renamed once content uses it. One line per type says what happened and which
# args the fact carries.
class_name FactTypes
extends RefCounted

## The player opened the door to a visitor. Args: visitor.
const DOOR_OPENED := &"door_opened"
## The player held the door shut against a visitor. Args: visitor.
const DOOR_HELD := &"door_held"
## The player let a visitor knock without answering. Args: visitor.
const VISITOR_IGNORED := &"visitor_ignored"
## The player let a visitor climb onto the step, to travel outside (card #94).
## Args: visitor.
const VISITOR_CLIMBED := &"visitor_climbed"
## A visitor a road brought knocked at the door (card #94). Runs saved before card
## #134 began with one at the door and no such fact. Args: visitor.
const VISITOR_KNOCKED := &"visitor_knocked"
## One chance to receive the prop at the door. Afterwards it lies at the stop.
const PROP_OFFERED := &"prop_offered"
## The carriage came back to the refuge. No args.
const REFUGE_RETURNED := &"refuge_returned"
## A consequence rule's condition held at its checkpoint. Args: rule.
const RULE_FIRED := &"rule_fired"
## The player investigated the visitor at the door. Args: visitor, action.
const INVESTIGATED := &"investigated"
## The player saw a tell on a visitor for the first time in the run. Args:
## visitor, tell.
const TELL_SEEN := &"tell_seen"
## A human ran out of patience at the door and went away. Args: visitor.
const VISITOR_LEFT := &"visitor_left"
## A visitor forced the door open: an impostor out of patience, or one who
## forces it and won the contest against the player holding it (card #94).
## Args: visitor.
const DOOR_FORCED := &"door_forced"
## The carriage left the refuge for a region and stopped at its entry. Args:
## region.
const REGION_ENTERED := &"region_entered"
## The carriage took a road from one point of the map to another. Args: road,
## from, to (map points), lit (LIT or DARK, card #92: whether the player kept the
## lantern lit, with oil, as the carriage set off; one an impostor put out burns
## again on the road, so it counts as lit). The dark feeds the expedition's
## strain.
const ROAD_TRAVELLED := &"road_travelled"
## The carriage set off by a road (card #156); road_travelled is its arrival. Runs
## saved before that card have only the arrivals. Args: road, from, lit.
const ROAD_TAKEN := &"road_taken"
## Someone told the player a rumor, now a note on the map. Args: rumor.
const RUMOR_HEARD := &"rumor_heard"
## The player chose one option of the conversation with a visitor at the door
## (card #89; one question of their script since card #79, whence the name and
## the arg, kept because content counts them). Recorded after the investigated
## fact of a choice that costs patience, alone for one that does not. Args:
## visitor, question (the ChoiceDef id), tone (ChoiceDef.TONES).
const QUESTION_ASKED := &"question_asked"
## The player chose the opening the encounter unlocked: the visitor opened up.
## Args: visitor.
const OPENED_UP := &"opened_up"
## The player searched the stop the carriage is at. Args: stop, action, saw
## (SAW or BLIND): whether the search had the light it needs (card #92).
const STOP_SEARCHED := &"stop_searched"
## A search showed the player a find for the first time in the run. Args: stop,
## find.
const FIND_SEEN := &"find_seen"
## The player threw the hook at a find, whether it caught or not (card #56).
## Args: stop, find.
const HOOK_THROWN := &"hook_thrown"
## The hook caught the find and its rope is out, to be wound in (card #214). Args:
## stop, find, by (RunRules.SNAG or RunRules.ALIVE): what is on the rope with it.
const HOOK_HELD := &"hook_held"
## Wound too hard, the rope was pulled back, the find still on the hook. Args: stop,
## find.
const HOOK_YANKED := &"hook_yanked"
## The player let go of the rope, or the carriage left or the day turned with it
## out: the find is in its place again. Args: stop, find.
const HOOK_RELEASED := &"hook_released"
## The hook brought the find in. Args: stop, find.
const FIND_COLLECTED := &"find_collected"
## The find on a held rope was gone for the run. Only runs saved before card #214
## have it, and in them the find stays gone. Args: stop, find.
const FIND_LOST := &"find_lost"
## The hook itself was torn away: none until the refuge. Args: stop.
const HOOK_LOST := &"hook_lost"
## The rope hurt the player's hand: the aim shakes until the refuge. Args: stop.
const HAND_HURT := &"hand_hurt"
## Someone left outside followed the rope to the door. Args: stop, visitor.
const ROPE_FOLLOWED := &"rope_followed"
## A lightning fell, as the day's weather had it (card #90). Args: post (where
## the player stood, "" walking), stop (the stop its flash lit from the window or
## the periscope, or "" when it lit none), visitor (the one at the door it lit
## through the open gap or from the periscope, or the face at the window it lit
## for a player there, with no tell shown (card #98), or "" when it lit none).
const LIGHTNING_STRUCK := &"lightning_struck"
## The visitor at the door ran out of patience waiting, with no action to blame
## (card #91): recorded just before the visitor_left or door_forced it brings,
## so whoever walks back from the leaving finds no investigation behind it.
## Args: visitor.
const WAITED_OUT := &"waited_out"
## A human riding the step fell on a road, screaming (card #96): what is violent
## is heard. Args: visitor.
const VISITOR_FELL := &"visitor_fell"
## An impostor riding the step let go on a road, without a sound (card #96):
## only who looks finds them gone. Args: visitor.
const VISITOR_FLED := &"visitor_fled"
## An impostor riding inside took some oil on a road (card #96), as much as
## BalanceDef.mischief_oil. Args: visitor.
const OIL_TAKEN := &"oil_taken"
## An impostor riding inside put the lantern out on a road (card #96): it stays
## out until the next road. Args: visitor.
const LANTERN_SNUFFED := &"lantern_snuffed"
## The player gave the visitor at the door oil from the lantern, through the
## conversation (card #89): they went away satisfied. The oil is the choice's
## (ChoiceDef.oil). Args: visitor, choice.
const ITEM_GIVEN := &"item_given"
const OIL_GIVEN := &"oil_given"
## A visitor the player ignored looked in at the uncovered window and saw them
## (card #98): the pretending fell. A face at a covered window sees nobody and
## records nothing. Args: visitor.
const VISITOR_AT_WINDOW := &"visitor_at_window"
## The crowd closed in around the carriage at the Feira's stop drawn for the
## siege, the first time it arrived there in the run (card #49). Args: stop.
const SIEGE_BEGAN := &"siege_began"
## A visitor waiting in the siege's crowd was left behind when the carriage rode
## off (card #49): turned away, like one ignored. Whoever was at the door records
## visitor_ignored instead. Args: visitor.
const VISITOR_ABANDONED := &"visitor_abandoned"
## At the fogueira, the player chose where one who went in rides in the next
## expedition (card #97): inside, on the step, or staying at the refuge
## (ChooseTraveller.STAYS). The last choice since the carriage came back holds.
## Args: visitor, place.
const TRAVELLER_CHOSEN := &"traveller_chosen"

## One held off or ignored climbed onto the roof instead of leaving (card #99).
## The player is not told: no screen may show it. Args: visitor.
const STOWAWAY_CLIMBED := &"stowaway_climbed"
## A human turned away came back as a copy (card #196): from here on the run has an
## impostor in their place. The player is not told: no screen may show it. Args:
## visitor.
const VISITOR_COPIED := &"visitor_copied"
## An impostor who does not know they are one came to the door (card #196). The player is
## not told: no screen may show it. Args: visitor.
const IMPOSTOR_UNAWARE := &"impostor_unaware"
## Two knocked together (card #196). Args: visitor, at the gap, and beside.
const PAIR_KNOCKED := &"pair_knocked"
## The other of the two was answered, and this one saw it from outside (card #196). Args:
## visitor.
const LEFT_OUT := &"left_out"
## What the player decided for the one who asked before the last departure (card #196). The
## last one counts. Args: visitor, choice (DecideNight).
const NIGHT_DECIDED := &"night_decided"
## The stowaway made a noise they did not mean to (card #99): a screen shows the
## noise, one of RunState.NOISES, and never who. Args: visitor, noise.
const STOWAWAY_HEARD := &"stowaway_heard"

## The Apresentador is on the road behind the carriage (card #157). No args.
const RINGMASTER_APPEARED := &"ringmaster_appeared"
## Seen through the gap, he stopped and began to bow; then he walked again,
## because the bow was over or the carriage left (card #157). No args.
const RINGMASTER_BOWED := &"ringmaster_bowed"
const RINGMASTER_BOW_ENDED := &"ringmaster_bow_ended"
## He reached the carriage (card #157). No args.
const RINGMASTER_REACHED := &"ringmaster_reached"
## The player pointed at someone and he took them (card #160): this is all that
## keeps who he has. Args: visitor, place (where they rode: VisitorInstance.INSIDE
## or ON_STEP). The expedition is told by the region_entered before it.
const RINGMASTER_TOOK := &"ringmaster_took"
## The player asked one who rides inside to keep watch on the road behind (card
## #162). Args: visitor.
const LOOKOUT_ASKED := &"lookout_asked"
## Whoever keeps watch told what they saw, right or wrong, now or a while ago: the
## log does not say which. Args: visitor, sight (one of Lookout.SIGHTS).
const LOOKOUT_TOLD := &"lookout_told"

## On the last night (card #50), an impostor who sat at the refuge's fire is
## gone, and the morning shows what they were. Args: visitor.
const IMPOSTOR_REVEALED := &"impostor_revealed"
## On the last night, an impostor took a human who sat at the fire. Args:
## visitor (the human), by (the impostor).
const VISITOR_TAKEN := &"visitor_taken"
## One meal owed on returning from this expedition (#163).
const HUNGER_DUE := &"hunger_due"
const GRAFT_CHOSEN := &"graft_chosen"
const EYE_WATCHED := &"eye_watched"
const ARM_KEPT := &"arm_kept"
## The item or person lost, with no indication of their nature.
const CARRIAGE_ATE := &"carriage_ate"
## A piece of the show went from the playbill to its place on the stage (card #179).
## Args: stop, piece (one of RunRules.STAGE_ORDER).
const PIECE_SET := &"piece_set"
## Wound too hard, the curtain's rope was pulled back. Args: stop.
const CURTAIN_YANKED := &"curtain_yanked"
## The curtain came down to the boards: the show is over. Args: stop.
const CURTAIN_FELL := &"curtain_fell"
## The run is over: its last fact, always. Args: ending, one of ENDINGS.
const RUN_ENDED := &"run_ended"

## The endings of a run (card #180).
const STARVED := &"starved"
const LAST_NIGHT := &"last_night"
const PLAYER_TAKEN := &"player_taken"
## The curtain fell and the show is over; and it fell with nobody but impostors aboard,
## and one of them is the player now (docs/lore.md, "O ciclo entre as runs").
const CURTAIN := &"curtain"
const REPLACED := &"replaced"
const ENDINGS: Array[StringName] = [LAST_NIGHT, PLAYER_TAKEN, STARVED, CURTAIN, REPLACED]

## The values of the lit arg: every arg of a fact is a name, never a bool.
const LIT := &"yes"
const DARK := &"no"
## Whether a search saw (STOP_SEARCHED): one that needs the lantern's light is
## blind with the lantern out.
const SAW := &"yes"
const BLIND := &"no"

const ALL: Array[StringName] = [
	DOOR_OPENED, DOOR_HELD, VISITOR_IGNORED, REFUGE_RETURNED, RULE_FIRED,
	INVESTIGATED, TELL_SEEN, VISITOR_LEFT, DOOR_FORCED, REGION_ENTERED,
	ROAD_TAKEN, ROAD_TRAVELLED, RUMOR_HEARD, QUESTION_ASKED, OPENED_UP,
	STOP_SEARCHED, FIND_SEEN, HOOK_THROWN, HOOK_HELD, HOOK_YANKED, HOOK_RELEASED, FIND_COLLECTED, FIND_LOST,
	HOOK_LOST, HAND_HURT, ROPE_FOLLOWED, LIGHTNING_STRUCK, WAITED_OUT, VISITOR_CLIMBED,
	VISITOR_KNOCKED, PROP_OFFERED, VISITOR_FELL, VISITOR_FLED, OIL_TAKEN, LANTERN_SNUFFED, OIL_GIVEN, ITEM_GIVEN,
	VISITOR_AT_WINDOW, SIEGE_BEGAN, VISITOR_ABANDONED, TRAVELLER_CHOSEN,
	STOWAWAY_CLIMBED, VISITOR_COPIED, IMPOSTOR_UNAWARE, PAIR_KNOCKED, LEFT_OUT, NIGHT_DECIDED, STOWAWAY_HEARD, RINGMASTER_APPEARED, RINGMASTER_BOWED,
	RINGMASTER_BOW_ENDED, RINGMASTER_REACHED, RINGMASTER_TOOK, LOOKOUT_ASKED, LOOKOUT_TOLD, IMPOSTOR_REVEALED, VISITOR_TAKEN, HUNGER_DUE, CARRIAGE_ATE, GRAFT_CHOSEN, EYE_WATCHED, ARM_KEPT,
	PIECE_SET, CURTAIN_YANKED, CURTAIN_FELL, RUN_ENDED,
]

## The args each type carries, which the catalog checks condition filters
## against, so a misspelled key fails in CI instead of never matching.
const ARGS: Dictionary[StringName, Array] = {
	DOOR_OPENED: ["visitor"],
	DOOR_HELD: ["visitor"],
	VISITOR_IGNORED: ["visitor"],
	REFUGE_RETURNED: [],
	RULE_FIRED: ["rule"],
	INVESTIGATED: ["visitor", "action"],
	TELL_SEEN: ["visitor", "tell"],
	VISITOR_LEFT: ["visitor"],
	DOOR_FORCED: ["visitor"],
	REGION_ENTERED: ["region"],
	ROAD_TAKEN: ["road", "from", "lit"],
	ROAD_TRAVELLED: ["road", "from", "to", "lit"],
	RUMOR_HEARD: ["rumor"],
	QUESTION_ASKED: ["visitor", "question", "tone"],
	OPENED_UP: ["visitor"],
	STOP_SEARCHED: ["stop", "action", "saw"],
	FIND_SEEN: ["stop", "find"],
	HOOK_THROWN: ["stop", "find"],
	HOOK_HELD: ["stop", "find", "by"],
	HOOK_YANKED: ["stop", "find"],
	HOOK_RELEASED: ["stop", "find"],
	FIND_COLLECTED: ["stop", "find"],
	FIND_LOST: ["stop", "find"],
	HOOK_LOST: ["stop"],
	HAND_HURT: ["stop"],
	ROPE_FOLLOWED: ["stop", "visitor"],
	LIGHTNING_STRUCK: ["post", "stop", "visitor"],
	WAITED_OUT: ["visitor"],
	VISITOR_CLIMBED: ["visitor"],
	VISITOR_KNOCKED: ["visitor"],
	PROP_OFFERED: ["visitor", "stop", "find"],
	VISITOR_FELL: ["visitor"],
	VISITOR_FLED: ["visitor"],
	OIL_TAKEN: ["visitor"],
	LANTERN_SNUFFED: ["visitor"],
	OIL_GIVEN: ["visitor", "choice"],
	ITEM_GIVEN: ["visitor", "choice", "find"],
	VISITOR_AT_WINDOW: ["visitor"],
	SIEGE_BEGAN: ["stop"],
	VISITOR_ABANDONED: ["visitor"],
	TRAVELLER_CHOSEN: ["visitor", "place"],
	STOWAWAY_CLIMBED: ["visitor"],
	VISITOR_COPIED: ["visitor"],
	IMPOSTOR_UNAWARE: ["visitor"],
	PAIR_KNOCKED: ["visitor", "beside"],
	LEFT_OUT: ["visitor"],
	NIGHT_DECIDED: ["visitor", "choice"],
	STOWAWAY_HEARD: ["visitor", "noise"],
	RINGMASTER_APPEARED: [],
	RINGMASTER_BOWED: [],
	RINGMASTER_BOW_ENDED: [],
	RINGMASTER_REACHED: [],
	RINGMASTER_TOOK: ["visitor", "place"],
	LOOKOUT_ASKED: ["visitor"],
	LOOKOUT_TOLD: ["visitor", "sight"],
	IMPOSTOR_REVEALED: ["visitor"],
	VISITOR_TAKEN: ["visitor", "by"],
	HUNGER_DUE: ["expedition", "keepsake", "owner", "place"],
	CARRIAGE_ATE: ["expedition", "item", "visitor", "origin", "owner"],
	GRAFT_CHOSEN: ["token"],
	EYE_WATCHED: ["crossing", "gaze"],
	ARM_KEPT: ["stop", "find", "amount"],
	PIECE_SET: ["stop", "piece"],
	CURTAIN_YANKED: ["stop"],
	CURTAIN_FELL: ["stop"],
	RUN_ENDED: ["ending"],
}


static func is_known(type: StringName) -> bool:
	return ALL.has(type)
