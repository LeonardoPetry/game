# The cloth over a side window (card #98; docs/brainstorm.md, "A janela"):
# a patched cloth rolled and tied above the opening, as Matheus drew it on
# 18/12. The player aims at it and presses interact (game/carriage/posts.gd):
# the ties come loose and the roll comes down over the window, unrolling as it
# goes; pressing it again rolls it back up. Down, it hides the stop, the step
# and whoever looks in, simply by standing in front of them.
# Both side windows have one (card #127): the right one's hides the player from
# whoever is outside, the left one's changes no rule. Its meshes and its shape
# are local to the scene, so each cloth unrolls alone.
# It only shows what the core keeps (RunRules.window_covered, left_window_covered): the cloth follows
# the core, never the other way round. The cabin opens with the cloth where the
# core has it; a run swapped in later sees it roll there.
# The cloth wears its art in world space, like the walls, so unrolling shows
# more of it instead of stretching it.
# Decoration (docs/arquitetura.md, section 6): it touches no rule and draws from
# no generator.
# Its sound when the player rolls it is in game/sound/game_sounds.gd.
# Left out on purpose: the way in through the window that Leonardo left for
# later, whose rustle must be another sound, so the player tells the two apart
# (Matheus, card #138), and the cloth stirring with the wind.
extends Node3D

## How far the cloth drops, from the roll's place to past the sill: the opening
## is 0.6 m tall.
const DROP := 0.64
## Seconds it takes to come down, or to roll back up.
const UNROLL_SECONDS := 0.6
## The roll's radius with all the cloth on it, and with none left.
const ROLL_FULL := 0.04
const ROLL_EMPTY := 0.015

## Over the left window, not the right one.
@export var left := false

## How far down the cloth is now, from 0 (rolled up) to 1 (down).
var shown := 0.0

@onready var _roll: MeshInstance3D = $Roll
@onready var _sheet: MeshInstance3D = $Sheet
@onready var _ties: Node3D = $Ties
@onready var _pick: Area3D = $Pick
@onready var _pick_shape: CollisionShape3D = $Pick/Shape


func _ready() -> void:
	_pick.set_meta(&"use", CabinPosts.LEFT_WINDOW_CLOTH if left else CabinPosts.WINDOW_CLOTH)
	shown = 1.0 if covered() else 0.0
	_apply()


func _process(delta: float) -> void:
	var target := 1.0 if covered() else 0.0
	if shown == target:
		return
	shown = move_toward(shown, target, delta / UNROLL_SECONDS)
	_apply()


## Whether the core keeps this window covered.
func covered() -> bool:
	if Game.rules == null:
		return false
	return Game.rules.left_window_covered() if left else Game.rules.window_covered()


func _apply() -> void:
	var drop := DROP * shown
	var roll_radius := lerpf(ROLL_FULL, ROLL_EMPTY, shown)
	var roll_mesh := _roll.mesh as CylinderMesh
	roll_mesh.top_radius = roll_radius
	roll_mesh.bottom_radius = roll_radius
	_roll.position.y = -drop
	_sheet.visible = drop > 0.001
	(_sheet.mesh as QuadMesh).size.y = maxf(drop, 0.001)
	_sheet.position.y = -drop / 2.0
	_ties.visible = shown <= 0.0
	# The sight finds the roll while it is up and the whole cloth once down: up,
	# the opening below is the window's post.
	var box := _pick_shape.shape as BoxShape3D
	box.size.y = maxf(drop, 0.0) + roll_radius * 2.0 + 0.04
	_pick_shape.position.y = -drop / 2.0
