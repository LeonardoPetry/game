# What hangs in the cabin (card #128): the herbs, the bones, the pan and the rope
# of tools/blender/furniture.py swing on their hooks, a little while the
# carriage stands and more while it rides, so the cabin feels carried along.
# Each is a "sway_" piece of the model with its origin on its hook.
# Decoration (docs/arquitetura.md, section 6): it touches no rule and draws from
# no generator.
# Left out on purpose: their sound, and the siege's jolts moving them.
class_name HangingThings
extends Node3D

## How far they swing standing and at full speed, in radians, how often a
## second, and how quickly one becomes the other.
const STILL := deg_to_rad(0.6)
const RIDING := deg_to_rad(5.0)
const RATE := 0.45
const SETTLE := 0.8

## The stage, which knows whether the carriage rides.
@export var stage: Node3D

var _time := 0.0
var _reach := STILL
var _hung: Array[Node3D] = []


func _ready() -> void:
	for piece: Node in find_children("sway_*", "Node3D", true, false):
		_hung.append(piece as Node3D)


func _process(delta: float) -> void:
	_time += delta
	var reach := RIDING if stage != null and stage.riding else STILL
	_reach = lerpf(_reach, reach, 1.0 - exp(-SETTLE * delta))
	for index: int in _hung.size():
		_hung[index].rotation.x = swing(_time, index) * _reach


## Where in its swing a piece is, from -1 to 1: each at a pace and a moment of
## its own, or they would move as one.
static func swing(time: float, index: int) -> float:
	return sin(time * TAU * RATE * (1.0 + 0.13 * (index % 3)) + index * 1.9)
