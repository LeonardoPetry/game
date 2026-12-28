# The strap on the step's rail (card #229, game/carriage/step_riders.gd): a leather loop,
# both ends round the rail, that the second one hangs from. With nobody's weight on
# it the loop hangs; it is always there, so it never comes or goes under a hand and
# tells nothing by it.
# Drawn as one flat band that sags between the rail and the hands and turns over on
# the way: straight and round, it looked like a stick from the window. Built again
# only when it moves, so a halt or a road costs what a plain mesh does.
# Decoration (docs/arquitetura.md, section 6): who holds it, and when, is told to it.
# Left out on purpose: the swing of the loose loop on the road, too low for the window.
class_name StepStrap
extends MeshInstance3D

## The band across: how wide and how thick, in metres.
const BAND := Vector2(0.022, 0.005)
## How far apart the ends are along the rail, and how low the loose loop hangs, clear of
## the wheel.
const APART := 0.07
const HANGS := 0.42
## How much a band sinks between the rail and the hand, for all the weight on it.
const SAG := 0.035
## A single hand's width in the loop.
const PALM := 0.05
## How long the loop takes to be pulled out, or to fall back, in seconds.
const PULL_SECONDS := 0.35
const LEATHER := Color(0.2, 0.125, 0.075)
## The cut sides, and where the hands have worn it.
const WORN := Color(0.36, 0.25, 0.16)
## Pieces of the band to each hand, and between the two.
const LONG := 9
const SHORT := 4

var _rail := Vector3.ZERO
var _round := 0.0
# How far it is pulled out, from 0 to 1, and between which hands.
var _pull := 0.0
var _hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


## The strap on a rail along z, this thick, tied about this point of it.
static func on(rail: Vector3, radius: float) -> StepStrap:
	var strap := StepStrap.new()
	strap.name = "Strap"
	strap._rail = rail
	strap._round = radius + BAND.y
	strap.mesh = ArrayMesh.new()
	var leather := StandardMaterial3D.new()
	leather.vertex_color_use_as_albedo = true
	leather.vertex_color_is_srgb = true
	leather.roughness = 0.8
	strap.material_override = leather
	strap._build()
	return strap


## Where the loop hangs just under the rail, for a hand to take.
func top() -> Vector3:
	return _rail + Vector3(_round, 0.0, 0.0)


## Lives this many seconds in these hands, one or two, or in none.
func advance(delta: float, hands: Array[Vector3]) -> void:
	var pull := move_toward(_pull, 0.0 if hands.is_empty() else 1.0, delta / PULL_SECONDS)
	var held := _hands
	if not hands.is_empty():
		held = [hands[0], hands[1] if hands.size() > 1 else hands[0] + Vector3.FORWARD * PALM]
	if pull == _pull and held == _hands:
		return
	_pull = pull
	_hands = held
	_build()


func _build() -> void:
	var points := PackedVector3Array()
	var across := PackedVector3Array()
	var worn := PackedFloat32Array()
	var share := smoothstep(0.0, 1.0, _pull)
	var ends: Array[Vector3] = [top() + Vector3.BACK * APART * 0.5, top() + Vector3.FORWARD * APART * 0.5]
	for index: int in LONG * 2 + SHORT + 1:
		var loose := Vector3.ZERO
		var held := Vector3.ZERO
		# Flat to the rail where it goes round it, and on its side at the hands.
		var turn := 1.0
		if index <= LONG or index >= LONG + SHORT:
			var side := 0 if index <= LONG else 1
			var along := index / float(LONG) if side == 0 else (LONG * 2 + SHORT - index) / float(LONG)
			loose = ends[side] + Vector3.DOWN * HANGS * along
			held = ends[side].lerp(_hands[side], along) + Vector3.DOWN * SAG * 4.0 * along * (1.0 - along)
			turn = along
		else:
			var over := (index - LONG) / float(SHORT)
			loose = ends[0].lerp(ends[1], over) + Vector3.DOWN * (HANGS + 0.03 * sin(over * PI))
			held = _hands[0].lerp(_hands[1], over) + Vector3.DOWN * 0.012 * sin(over * PI)
		points.append(loose.lerp(held, share))
		across.append(Vector3(0.0, 0.0, 1.0).lerp(Vector3(0.35, 0.95, 0.1), smoothstep(0.0, 0.4, turn) * share * 0.75))
		worn.append(smoothstep(0.75, 1.0, turn) * 0.5)
	var drawn := mesh as ArrayMesh
	drawn.clear_surfaces()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(tool, points, across, worn)
	for end: Vector3 in ends:
		var ring := PackedVector3Array()
		var flat := PackedVector3Array()
		var plain := PackedFloat32Array()
		for index: int in 9:
			ring.append(Vector3(_rail.x, _rail.y, end.z) + Vector3(cos(index * TAU / 8.0), sin(index * TAU / 8.0), 0.0) * _round)
			flat.append(Vector3.BACK)
			plain.append(0.0)
		_band(tool, ring, flat, plain)
	tool.generate_normals()
	tool.commit(drawn)


# A flat band through these points, as wide as BAND, this way across at each.
func _band(tool: SurfaceTool, points: PackedVector3Array, across: PackedVector3Array, worn: PackedFloat32Array) -> void:
	tool.set_smooth_group(-1)
	var before: Array[Vector3] = []
	for index: int in points.size():
		var way := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]).normalized()
		var wide := (across[index] - way * across[index].dot(way)).normalized() * BAND.x * 0.5
		var thick := way.cross(wide).normalized() * BAND.y * 0.5
		var now: Array[Vector3] = [points[index] + wide + thick, points[index] - wide + thick, points[index] - wide - thick, points[index] + wide - thick]
		for side: int in 4 if not before.is_empty() else 0:
			var next := (side + 1) % 4
			# The two narrow sides are the cut leather.
			tool.set_color(LEATHER.lerp(WORN, 0.45 if side % 2 == 1 else worn[index]))
			for corner: Vector3 in [before[side], before[next], now[next], before[side], now[next], now[side]]:
				tool.add_vertex(corner)
		before = now
