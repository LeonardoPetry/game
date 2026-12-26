# One random generator per system, each derived from the run seed
# (docs/arquitetura.md, section 6). A new draw in one system never shifts the
# results of another, so old runs replay the same in the simulator. The systems
# the document named at first came together, so a card that began to draw in one
# did not change the save format; the weather came later (card #90), with save
# version 6, the journey (card #96), with save version 9, what an ignored
# visitor does (card #98), with save version 11, the stowaway (card #99), with
# save version 15, the last night (card #50), with save version 16, the
# Apresentador (card #157), with save version 18, the watch on the road behind (card
# #162), with save version 21, and the copy of whoever was turned away (card #196),
# with save version 23, and the impostor who does not know, with save version 24,
# and the two who knock together, with save version 25.
class_name RunRngs
extends RefCounted

const WORLD := &"world"
const VISITORS := &"visitors"
const TELLS := &"tells"
const DOOR := &"door"
const HOOK := &"hook"
## The day's weather and when each lightning falls (card #90).
const WEATHER := &"weather"
## What befalls those who ride with the carriage on a road: who is lost from
## the step, what an impostor inside does (card #96).
const JOURNEY := &"journey"
## What a visitor the player ignored at the door does then (card #98): leave,
## wait and knock again, look in at the window or come back resentful.
const IGNORED := &"ignored"
## Who climbs onto the roof instead of leaving, and the noises they make there
## (card #99).
const STOWAWAY := &"stowaway"
## Whom each impostor takes on the last night (card #50).
const NIGHT := &"night"
## When the Apresentador comes and how long he rests (card #157).
const RINGMASTER := &"ringmaster"
## What the one who keeps watch gets wrong, and when they look again (card #162).
const LOOKOUT := &"lookout"
## Whether a human turned away comes back copied, and the copy's tells (card #196).
const COPY := &"copy"
## Whether an impostor who knocks does not know they are one (card #196).
const UNAWARE := &"unaware"
## Whether a knock brings two, and who the second is (card #196).
const PAIR := &"pair"
# Append only: a system's place in this list is part of its seed derivation.
const SYSTEMS: Array[StringName] = [WORLD, VISITORS, TELLS, DOOR, HOOK, WEATHER, JOURNEY, IGNORED, STOWAWAY, NIGHT, RINGMASTER, LOOKOUT, COPY, UNAWARE, PAIR]

# splitmix64 constants, written as the signed values of 0x9E3779B97F4A7C15,
# 0xBF58476D1CE4E5B9 and 0x94D049BB133111EB (GDScript int is signed 64-bit).
const _GAMMA := -7046029254386353131
const _MIX_1 := -4658895280553007687
const _MIX_2 := -7723592293110705685

var _rngs: Dictionary[StringName, RandomNumberGenerator] = {}


static func from_seed(run_seed: int) -> RunRngs:
	var rngs := RunRngs.new()
	for i: int in SYSTEMS.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = derive_seed(run_seed, i)
		rngs._rngs[SYSTEMS[i]] = rng
	return rngs


## The seed of the system at this index: the index-th output of splitmix64
## started at the run seed. It keeps all 64 bits of the run seed and is plain
## arithmetic, so it does not change when the engine's hash() does, and old
## runs replay the same in the simulator.
static func derive_seed(run_seed: int, index: int) -> int:
	var z := run_seed + (index + 1) * _GAMMA
	z = (z ^ _shift_right(z, 30)) * _MIX_1
	z = (z ^ _shift_right(z, 27)) * _MIX_2
	return z ^ _shift_right(z, 31)


# Logical shift: GDScript's >> keeps the sign bit, splitmix64 needs zeros.
static func _shift_right(value: int, bits: int) -> int:
	return (value >> bits) & ((1 << (64 - bits)) - 1)


## A generator of the world system for one region, derived from the run seed and
## the region's id, which the run never keeps: a region's world is drawn from
## its own sequence, so it never depends on the regions entered before it nor
## on regions added to the content later (review of #54).
static func for_region(run_seed: int, region_id: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = derive_seed(run_seed ^ fnv1a(String(region_id)), SYSTEMS.find(WORLD))
	return rng


## FNV-1a over the UTF-8 bytes: plain arithmetic, so it stays the same when the
## engine's hash() changes, like derive_seed.
static func fnv1a(text: String) -> int:
	# 0xcbf29ce484222325 and 0x100000001b3, the 64-bit offset and prime.
	var hash := -3750763034362895579
	for byte: int in text.to_utf8_buffer():
		hash = (hash ^ byte) * 1099511628211
	return hash


## The state of a system's generator before it draws anything: where a save made
## before the system existed starts it (RunSave).
static func fresh_state(run_seed: int, system: StringName) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = derive_seed(run_seed, SYSTEMS.find(system))
	return rng.state


func get_rng(system: StringName) -> RandomNumberGenerator:
	if not _rngs.has(system):
		push_error("no random generator for system %s" % system)
		return null
	return _rngs[system]


## The state of each generator, which is what continues the sequence on load.
func to_dict() -> Dictionary:
	var data := {}
	for system: StringName in SYSTEMS:
		data[String(system)] = _rngs[system].state
	return data


static func from_dict(data: Dictionary) -> RunRngs:
	var rngs := RunRngs.new()
	for system: StringName in SYSTEMS:
		var rng := RandomNumberGenerator.new()
		rng.state = int(data[String(system)])
		rngs._rngs[system] = rng
	return rngs
