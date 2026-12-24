# How the lantern's flame lives (card #206): how much light it gives, how it stands and
# where it leans. It was two waves always in the same beat over a light that never
# moved, so the shadows stood still and it lit as an electric lamp would (Matheus,
# 24/12). Now it breathes and trembles by noise, leans, which is what moves the
# shadows, and now and then a draught bends it. Carried, it is drawn back by the air.
# How much oil is left is read in the flame's size and light (Carriage.FLAME_LOOKS):
# the size hardly changes here, and only a draught, over at once, dims it much.
# It never flashes more than three times a second, for who that harms.
# Decoration (docs/arquitetura.md, section 6): its numbers are its own, and none is of
# the run.
# Left out on purpose: the sound of it, and the fire of the refuge, which has its own.
class_name FlameFlicker
extends RefCounted

## How far the light goes from its own strength: slowly, and trembling.
const BREATHES := 0.18
const TREMBLES := 0.04
## How often each turns, in turns a second, more or less.
const BREATH_RATE := 1.1
const TREMBLE_RATE := 4.0
## How far the light leans, in metres, standing; and this much more on the road.
const LEANS := 0.024
const LEAN_RATE := 1.2
const ROAD_LEANS := 0.5
## The least light with little oil: the dark's ambient light is set just under a dying
## flame's (card #116), and any lower the lantern out would light more. And the farthest
## the light goes from where it rests: the glass is 4.1 cm away, and out of it the lantern
## itself went from white to black. Nor does it reach a wall it leans on (card #122).
const LEAST_DYING := 0.98
const DYING_FLARES := 0.17
const SWAYS_TO := 0.036
## How far the air draws it back, in metres for each metre a second, and how quickly; and the
## most of it, so that walking leaves room for the rest.
const AIR_LEANS := 0.012
const AIR_MOST := 0.016
const AIR_RATE := 7.0
## A draught: how much light it takes, how far it bends the flame, how long until the
## next, and the least between two whatever blows them.
const GUST_TAKES := 0.26
const GUST_LEANS := 0.03
const GUST_EVERY := Vector2(2.5, 7.0)
const GUST_REST := 1.3
const GUST_FALLS_IN := 0.12
const GUST_PASSES := 3.4

## Against the flame's own: its light, its size and its place, from where it rests, in metres.
var light := 1.0
var size := 1.0
var sway := Vector3.ZERO
## Set by whoever holds it: how fast the lantern moves, in its own space, in metres a second.
var carried := Vector3.ZERO

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _road := 0.0
var _drawn := Vector3.ZERO
var _until_gust := 0.0
var _gust_age := INF
var _gust_force := 0.0
var _gust_way := Vector3.ZERO


## With no seed, a flame of its own.
func _init(own_seed := 0) -> void:
	if own_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = own_seed
	_noise.seed = _rng.randi() & 0xffff
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0
	_until_gust = _rng.randf_range(GUST_EVERY.x, GUST_EVERY.y)


## Burns for this long. `waver` is how unsteady little oil makes it, 1 with plenty;
## `riding`, from 0 to 1, how fast the carriage goes.
func advance(delta: float, waver := 1.0, riding := 0.0) -> void:
	_time += delta
	_road = riding
	_gust_age += delta
	_until_gust -= delta
	if _until_gust <= 0.0:
		_until_gust = _rng.randf_range(GUST_EVERY.x, GUST_EVERY.y)
		blow(_rng.randf_range(0.35, 1.0))
	var gust := _gust()
	# With little oil it flares up from its least, where it would otherwise stay still;
	# only the slow part widens: the quick one, made wide, would flash.
	var little := clampf((waver - 1.0) / 2.0, 0.0, 1.0)
	light = 1.0 + DYING_FLARES * little + BREATHES * (1.0 + 0.35 * little) * _wave(BREATH_RATE, 0.0) + TREMBLES * _wave(TREMBLE_RATE, 40.0) - GUST_TAKES * gust
	light = maxf(light, LEAST_DYING * little)
	size = 1.0 + clampf((light - 1.0) * 0.5, -0.1, 0.06)
	var leans := LEANS * (1.0 + ROAD_LEANS * _road)
	sway = Vector3(_wave(LEAN_RATE, 80.0) * leans, 0.0, _wave(LEAN_RATE, 120.0) * leans) + _gust_way * GUST_LEANS * gust
	_drawn = _drawn.lerp(-carried * AIR_LEANS, 1.0 - exp(-AIR_RATE * delta))
	# Cut only here, evened out: the speed comes in spikes where the screen draws faster
	# than the player moves.
	sway += Vector3(_drawn.x, 0.0, _drawn.z).limit_length(AIR_MOST)
	sway.y = (light - 1.0) * 0.02
	# Slower the nearer it is, so that it never stops dead there.
	var far := sway.length()
	if far > 0.0:
		sway *= SWAYS_TO * tanh(far / SWAYS_TO) / far


## A draught or a jolt bends it, this hard, from 0 to 1. Too soon after another, nothing.
func blow(force: float) -> void:
	if _gust_age < GUST_REST:
		return
	_gust_age = 0.0
	_gust_force = clampf(force, 0.0, 1.0)
	_gust_way = Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)


# Down at once, and back rocking.
func _gust() -> float:
	if _gust_age < GUST_FALLS_IN:
		return _gust_force * _gust_age / GUST_FALLS_IN
	var after := _gust_age - GUST_FALLS_IN
	return _gust_force * exp(-GUST_PASSES * after) * (0.85 + 0.15 * cos(after * 11.0)) if after < 4.0 else 0.0


# From -1 to 1, about so many turns a second, never in a beat.
func _wave(rate: float, row: float) -> float:
	return clampf(_noise.get_noise_2d(_time * rate, row) * 1.4, -1.0, 1.0)
