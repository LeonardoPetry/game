# The numbers of the door, of the hook and of the oil (docs/arquitetura.md,
# section 5; docs/brainstorm.md, "Equilíbrio para não punir demais", "Paradas"
# and "Pressão"), in one file so they are tuned without touching code. The
# catalog holds exactly one.
# Left out on purpose: the cap on punishment per encounter, which weighs the
# region's pressure (the siege's, card #49) against the visitor's and the
# sanity's, and waits for the sanity.
class_name BalanceDef
extends Resource

## Stable id, "balance." prefix.
@export var id: StringName
## The creature's tells: each impostor shows a drawn subset of them.
@export var impostor_tells: Array[TellDef] = []
## N of the brainstorm: every impostor shows at least this many tells.
@export_range(1, 10) var impostor_min_tells: int = 2
## M of the brainstorm: no human shows more false tells (quirks) than this.
@export_range(0, 10) var human_max_false_tells: int = 1
## Actions per encounter that cost only their own price; from the next one on,
## each costs insistence_step more than the one before.
@export_range(0, 10) var free_actions: int = 2
@export_range(0, 10) var insistence_step: int = 1
## Share of the visitor's patience spent from which they turn impatient, and
## from which they are at the limit: what the screen shows instead of a price.
@export_range(0.0, 1.0) var impatient_from: float = 0.4
@export_range(0.0, 1.0) var at_limit_from: float = 0.75
## How much less the opening question costs than any other (card #79), never
## below zero.
@export_range(0, 10) var opening_discount: int = 1
## Share of one point of patience the time wears between two sighs of the
## visitor at the door (card #91): what the screen shows of the time, much less
## than an action and never a recoil.
@export_range(0.0, 1.0) var sigh_every: float = 0.25
## Seconds the player takes at the door's post before each action, and to
## answer after the last. Away from the door, the time leaves the patience the
## actions of N need plus the wear of these seconds for each of them and for the
## answer, and the simulator waits them the same way (card #91).
@export_range(0.0, 60.0) var door_seconds_per_action: float = 6.0
## How many travel inside the carriage, and how many on the step (card #94):
## the room is what makes letting someone in a choice, most of all in the
## Feira's siege. Forcing the door asks no room.
@export_range(0, 10) var inside_room: int = 2
@export_range(0, 10) var step_room: int = 2
## How many expeditions a run sets out on (card #97; docs/prototipo.md: 3 through
## the Feira). Past the last one the carriage stays at the refuge, where the
## impostor who went in shows (#50).
@export_range(1, 99) var expeditions: int = 3

@export_group("Hook")
## How good the aim must be for the hook to catch (card #56).
@export_range(0.0, 1.0) var hook_catch_from: float = 0.4
## Chance of something alive on the rope of the first catch at a stop, and how
## much each throw already made there in the run adds to it. Otherwise it is debris.
@export_range(0.0, 1.0) var hook_hold_chance: float = 0.2
@export_range(0.0, 1.0) var hook_hold_step: float = 0.1
## What something alive takes each time it pulls the rope back: someone follows the
## rope to the door (the rare one, decided by Leonardo on 17/12), or the hook is
## torn away. The rest of the time, the hand is hurt.
@export_range(0.0, 1.0) var hook_follow_share: float = 0.15
@export_range(0.0, 1.0) var hook_lost_share: float = 0.35

## The winch that brings the rope in (card #214; game/stop/winch.gd), with the
## numbers Matheus approved in the trial stretch (#153). Seconds to wind it all in at
## full speed, to reach that speed and to stop.
@export_range(0.5, 60.0) var winch_seconds: float = 6.0
@export_range(0.05, 10.0) var winch_speed_up_seconds: float = 1.6
@export_range(0.05, 10.0) var winch_slow_down_seconds: float = 0.4
## The share of full speed it may go at without being heard on the road.
@export_range(0.0, 0.99) var winch_quiet_speed: float = 0.4
## How long the rope takes the loudest winding before it is pulled back, and how
## long it takes to calm down.
@export_range(0.1, 60.0) var winch_strain_seconds: float = 2.2
@export_range(0.1, 60.0) var winch_calm_seconds: float = 0.7
## Pulled back, how much of the rope goes out again, and how many seconds nearer
## the Apresentador is.
@export_range(0.0, 1.0) var winch_yank_loss: float = 0.35
@export_range(0.0, 60.0) var winch_yank_seconds: float = 4.0
## How much faster he comes to the loudest winding: 0.6 is six tenths more.
@export_range(0.0, 5.0) var winch_haste: float = 0.6

@export_group("Curtain")
## The teeth of the winch's ratchet from the curtain up to the curtain down (card #179).
## The hook's whole rope has 44 (Winch.TEETH), so this is four of it: 24 s at full
## speed, about 40 in the bursts the rope stands. With six, a player alone won only with
## him 75 s away or more (simulation/run_curtain_simulation.gd). A Proposta for the
## playtest.
@export_range(1, 5000) var curtain_teeth: int = 176
## Pulled back, how many of them go up again.
@export_range(0, 1000) var curtain_yank_teeth: int = 16
@export_group("Hold")
@export_range(1, 12) var hold_capacity := 3
## A region set with a personal keepsake enables the hunger story.
@export var first_keepsake: String = ""
@export var meal_order := PackedStringArray(["keepsake", "cargo", "visitor"])

@export_group("Oil")
## What a full lantern holds: it leaves the refuge full (card #57). The screen
## shows the flame (RunRules.flame), not this number.
@export_range(1, 100) var lantern_oil: int = 20
## Oil burned by each length of road (RoadDef.length), each time.
@export_range(0, 100) var oil_per_length: int = 2
## Seconds the lit lantern takes to burn one point of oil out in a region, on
## top of the roads (card #92). 0: the time burns none.
@export_range(0.0, 3600.0) var seconds_per_oil: float = 60.0
## Share of a full lantern burned from which the flame burns low, and from which
## it is dying: what the screen shows instead of the oil.
@export_range(0.0, 1.0) var flame_low_from: float = 0.5
@export_range(0.0, 1.0) var flame_dying_from: float = 0.8

@export_group("Strain")
## What the expedition's strain counts since the refuge (card #92): this much
## for each length of road, and for each minute out. In the dark both grow
## RegionDef.dark_strain_factor times faster.
@export_range(0.0, 100.0) var strain_per_length: float = 2.0
@export_range(0.0, 100.0) var strain_per_minute: float = 0.5

@export_group("Knocks")
## The chance that a road brings someone to knock (card #94): this much, plus
## per_strain for each point of the expedition's strain, up to most, and then
## times the region's dark_knock_factor when the lantern is out. Never past
## certain.
@export_range(0.0, 1.0) var knock_chance: float = 0.4
@export_range(0.0, 1.0) var knock_chance_per_strain: float = 0.05
@export_range(0.0, 1.0) var knock_chance_most: float = 0.9
## Seconds after the road until they knock, drawn between these two.
@export_range(0.0, 600.0) var knock_delay_least: float = 3.0
@export_range(0.0, 600.0) var knock_delay_most: float = 12.0

@export_group("Journey")
## The chance that a road loses each one riding the step (card #96): this much,
## plus per_length for each length of the road and per_strain for each point of
## the expedition's strain, up to most, and then times dark_factor when the
## lantern is out. Never past certain. The same for a human and an impostor: only
## the sound tells them apart (decided by Leonardo on 18/12).
@export_range(0.0, 1.0) var step_loss_chance: float = 0.04
@export_range(0.0, 1.0) var step_loss_per_length: float = 0.03
@export_range(0.0, 1.0) var step_loss_per_strain: float = 0.01
@export_range(0.0, 1.0) var step_loss_most: float = 0.4
@export_range(1.0, 5.0) var step_loss_dark_factor: float = 1.5
## The chance that an impostor riding inside does some small harm on a road,
## times dark_factor when the lantern is out, never past certain; of those harms,
## the share that puts the lantern out, and the oil the others take.
@export_range(0.0, 1.0) var mischief_chance: float = 0.3
@export_range(1.0, 5.0) var mischief_dark_factor: float = 2.0
@export_range(0.0, 1.0) var mischief_snuff_share: float = 0.4
@export_range(1, 100) var mischief_oil: int = 1

@export_group("Hold")
## The contest against one who forces the door (card #94): it lasts hold_seconds,
## and the player must press this many times a second, from least for the most
## patient visitor (20) to most for the least patient (1).
@export_range(0.5, 10.0) var hold_seconds: float = 3.0
@export_range(0.0, 30.0) var hold_presses_per_second_least: float = 4.0
@export_range(0.0, 30.0) var hold_presses_per_second_most: float = 7.0

@export_group("Weather")
## Chance of a dry day and of a day of rain; the rest are storms (card #90,
## numbers chosen by Leonardo on 18/12 for the playtest #53).
@export_range(0.0, 1.0) var dry_chance: float = 0.35
@export_range(0.0, 1.0) var rain_chance: float = 0.4
## Seconds between two lightnings on average, by the day's weather: each gap is
## drawn between half of it and half again. 0: none falls that day.
@export_range(0.0, 3600.0) var lightning_every_dry: float = 120.0
@export_range(0.0, 3600.0) var lightning_every_rain: float = 40.0
@export_range(0.0, 3600.0) var lightning_every_storm: float = 15.0

@export_group("Ignored")
## What a visitor ignored at the door does (card #98, numbers chosen by Matheus
## on 18/12, a Proposta until the playtest #53): weights, not chances, drawn in
## this order. All at zero: they leave, as before the card.
@export_range(0, 100) var ignored_leave_weight: int = 40
@export_range(0, 100) var ignored_wait_weight: int = 20
@export_range(0, 100) var ignored_window_weight: int = 25
@export_range(0, 100) var ignored_later_weight: int = 15
## Seconds after the ignoring until one who waits knocks again, or one who
## looks for another way in shows at the window, drawn between these two.
@export_range(0.0, 600.0) var ignored_return_least: float = 4.0
@export_range(0.0, 600.0) var ignored_return_most: float = 12.0
## Seconds the face stays at the uncovered window once it saw the player.
@export_range(0.5, 600.0) var window_face_seconds: float = 6.0
## Points of patience a deceived visitor holds against the player: who comes
## back another day, and who saw them through the window. Worn like the time,
## so never below what N still needs.
@export_range(0, 20) var ignored_grudge: int = 2

@export_group("Stowaway")
## The chance that one held off, or ignored and about to leave, climbs onto the
## roof instead (card #99, Proposta until the playtest #53). At zero nobody does.
@export_range(0.0, 1.0) var stowaway_chance: float = 0.0
## Seconds between two noises of the stowaway, drawn between these two.
@export_range(1.0, 3600.0) var noise_least: float = 25.0
@export_range(1.0, 3600.0) var noise_most: float = 60.0

@export_group("Copies")
## The chance that a human turned away, back at the door in a later expedition, is no
## longer them (card #196). At most one in a run. At zero nobody is.
@export_range(0.0, 1.0) var copied_chance: float = 0.0

@export_group("Unaware")
## The chance that an impostor at the door, from the second expedition on, does not know
## they are one (card #196). At most one in a run. At zero nobody is.
@export_range(0.0, 1.0) var unaware_chance: float = 0.0

@export_group("Pair")
## The chance that a knock, from the second expedition on, brings two (card #196). Once in
## a run at most. At zero nobody comes along.
@export_range(0.0, 1.0) var pair_chance: float = 0.0

@export_group("Pursuit")
## How far behind the carriage the Apresentador starts, in the seconds he takes to
## reach it (card #157; every number here is a Proposta for the playtest, from the
## trial stretch #153). 0: nobody pursues.
@export_range(0.0, 600.0) var pursuit_start_seconds: float = 92.0
## How much farther he starts in the first two expeditions, and the seconds of
## road before he is there, drawn between these two.
@export_range(1.0, 10.0) var pursuit_far_factor: float = 2.0
@export_range(0.0, 600.0) var pursuit_wait_least: float = 5.0
@export_range(0.0, 600.0) var pursuit_wait_most: float = 25.0
## In the first expedition he comes no nearer than this.
@export_range(0.1, 600.0) var pursuit_first_nearest: float = 10.0
## What the carriage gains on him by setting off, up to pursuit_start_seconds.
@export_range(0.0, 600.0) var pursuit_lead_seconds: float = 20.0
## How long each look holds him, one after the other until the carriage sets off;
## the last one holds for every look past it.
@export var bow_seconds := PackedFloat32Array([14.0, 10.0, 6.0, 2.0])
## How long he waits at the carriage to be pointed whom he takes (card #160),
## before he takes the player.
@export_range(0.1, 60.0) var pursuit_taking_seconds: float = 8.0
## Seconds with no threat of his after he took someone, drawn between
## these two.
@export_range(0.1, 600.0) var pursuit_rest_least: float = 30.0
@export_range(0.1, 600.0) var pursuit_rest_most: float = 45.0

@export_group("Lookout")
## The one who rides inside and keeps watch on the road behind (card #162; every
## number here is a Proposta for the playtest). The chance that a look is told
## wrong: a human's, and an impostor's, which is higher. Near enough that one
## error says nothing, and that guessing from all of an expedition's is far from
## sure (simulation/lookout_simulator.gd).
@export_range(0.0, 1.0) var lookout_wrong_human: float = 0.2
@export_range(0.0, 1.0) var lookout_wrong_impostor: float = 0.35
## The chance that a look is told late, the same for both, and how late.
@export_range(0.0, 1.0) var lookout_late: float = 0.25
@export_range(0.1, 60.0) var lookout_late_seconds: float = 8.0
## Seconds from being asked, or from the road coming clear, to the first look, and
## from one word to the next look, drawn between these two.
@export_range(0.1, 60.0) var lookout_first_seconds: float = 5.0
@export_range(0.1, 600.0) var lookout_least: float = 35.0
@export_range(0.1, 600.0) var lookout_most: float = 60.0
## How far behind he is, at most, for them to say he is near.
@export_range(0.1, 600.0) var lookout_near_seconds: float = 25.0

@export_group("Siege")
## How much faster the time wears the patience during the Feira's siege (card
## #49), of the one at the door and of those waiting in the crowd: each second
## wears this many. Away from the door the floor of N still holds.
@export_range(1.0, 5.0) var siege_wear_factor: float = 2.0


## One slot for the voice, however many variations the catalog offers.
## Both validation and the draw use these same slots.
func guaranteed_slots() -> Dictionary[StringName, Array]:
	var slots: Dictionary[StringName, Array] = {}
	for tell: TellDef in impostor_tells:
		if tell == null or not tell.counts_for_minimum():
			continue
		var key := &"voice" if tell.voice_variant else tell.id
		if not slots.has(key):
			slots[key] = [] as Array[StringName]
		if not slots[key].has(tell.id):
			slots[key].append(tell.id)
	return slots
