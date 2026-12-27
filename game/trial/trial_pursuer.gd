# The Apresentador on foot around the broken cart (card #216, on trial): he walks to
# where the player is, and a look holds him in a bow. Each look holds him for less,
# as on the road (core/run/pursuit.gd), and staring does not hold him for ever, or
# the player would back away with their eyes on him and never be afraid.
# On the ground, in metres: x and z of the carriage's space.
# Left out on purpose: the core, whose pursuit counts time behind the carriage and
# not a place. When the run gets its own version, the rule goes there with facts and
# the save, and this file goes.
# He finds his way on a grid: pushed out of each piece in turn, he stopped for ever
# where two stood together.
class_name TrialPursuer
extends RefCounted

## Metres per second, and how many times as fast while the player rummages.
const SPEED := 0.27
const NOISE := 1.35
## Seconds each look holds him; from there on, the last one.
const BOWS: Array[float] = [8.0, 6.5, 5.5, 4.5, 3.5, 2.5]
## Seconds unseen after which a look is a new one, and for him to straighten up.
const LOOK_AGAIN := 2.5
const STRAIGHTENS := 0.8
## How near he takes whoever he comes for.
const REACH := 1.1
## The ground he knows, in the carriage's space, its cells, and how much wider than
## they are the pieces count there: half a cell's diagonal.
const GROUND := Rect2(-18.0, -37.0, 36.0, 56.0)
const CELL := 0.4
const WIDER := 0.3

var at: Vector2
var bows := 0
## What he goes round: x and z of its middle, and its radius.
var solids: Array[Vector3] = []

var _bow_left := 0.0
var _unseen := INF
var _grid := AStarGrid2D.new()
# What the grid was filled with, and the way found on it with its two ends.
var _filled: Array[Vector3] = []
var _ends: Array[Vector2i] = []
var _way := PackedVector2Array()


func _init(from: Vector2) -> void:
	at = from


func advance(delta: float, toward: Vector2, seen: bool, noise := false) -> void:
	if seen:
		if _unseen >= LOOK_AGAIN:
			_bow_left = BOWS[mini(bows, BOWS.size() - 1)]
			bows += 1
		_unseen = 0.0
	else:
		_unseen += delta
		if _unseen >= STRAIGHTENS:
			_bow_left = 0.0
	if bowing():
		_bow_left -= delta
		return
	var stride := SPEED * (NOISE if noise else 1.0) * delta
	at += (_next(toward) - at).limit_length(stride)


# Straight to them if nothing is between, or the farthest he sees of the way round.
# A piece they stand against does not count: he goes in after them.
func _next(toward: Vector2) -> Vector2:
	var blocks := solids.filter(func(solid: Vector3) -> bool: return toward.distance_to(Vector2(solid.x, solid.y)) >= solid.z)
	if _clear(at, toward, blocks):
		return toward
	if _grid.region.size == Vector2i.ZERO or blocks != _filled:
		_fill(blocks)
	var ends: Array[Vector2i] = [_free_cell(at), _free_cell(toward)]
	if ends != _ends:
		_ends = ends
		_way = _grid.get_point_path(ends[0], ends[1], true)
	if _way.is_empty():
		return toward
	for index: int in range(_way.size() - 1, 0, -1):
		if _clear(at, _way[index], blocks):
			return _way[index]
	return _way[0]


static func _clear(from: Vector2, to: Vector2, blocks: Array[Vector3]) -> bool:
	return blocks.all(func(solid: Vector3) -> bool:
		var middle := Vector2(solid.x, solid.y)
		return Geometry2D.get_closest_point_to_segment(middle, from, to).distance_to(middle) >= solid.z)


func _fill(blocks: Array[Vector3]) -> void:
	_filled.assign(blocks)
	_ends.clear()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i(GROUND.size / CELL))
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = GROUND.position + Vector2.ONE * CELL * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_grid.fill_solid_region(_grid.region, false)
	for solid: Vector3 in blocks:
		var middle := Vector2(solid.x, solid.y)
		var wide := solid.z + WIDER
		var from := _cell(middle - Vector2.ONE * wide)
		var to := _cell(middle + Vector2.ONE * wide)
		for x: int in range(from.x, to.x + 1):
			for y: int in range(from.y, to.y + 1):
				if _grid.get_point_position(Vector2i(x, y)).distance_to(middle) < wide:
					_grid.set_point_solid(Vector2i(x, y))


func _cell(place: Vector2) -> Vector2i:
	return Vector2i(((place - GROUND.position) / CELL).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


# The cell of this place, or the nearest that no piece fills.
func _free_cell(place: Vector2) -> Vector2i:
	var here := _cell(place)
	for ring: int in 12:
		var best := Vector2i(-1, -1)
		for x: int in range(here.x - ring, here.x + ring + 1):
			for y: int in range(here.y - ring, here.y + ring + 1):
				var cell := Vector2i(x, y)
				if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
					continue
				if best.x < 0 or _grid.get_point_position(cell).distance_to(place) < _grid.get_point_position(best).distance_to(place):
					best = cell
		if best.x >= 0:
			return best
	return here


## Whether a look holds him now.
func bowing() -> bool:
	return _bow_left > 0.0001


func has_reached(whom: Vector2) -> bool:
	return not bowing() and at.distance_to(whom) <= REACH
