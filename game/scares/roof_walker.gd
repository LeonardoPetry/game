# Whoever walks on the roof and forces the hatch (card #200), tried by Matheus in the
# trial stretch (24/12). The steps are heard from the back to the hatch, dust falling
# under each (for who plays without sound); then the lid is shoved up, a little more at a
# time. Whoever is above gives up only if the player goes there and holds the lid down
# through some shoves, and while the player holds it nobody watches the Apresentador:
# that is the whole of it. Left alone, the lid comes open, a face hangs in through it
# and the lantern is put out (game/scares/scares.gd).
# The hatch's model is one piece and the roof has no hole: the lid is cut from the mesh
# here, and a black sheet over it hides what rises past it and the body of whoever
# hangs in (game/scares/spy_figure.gd).
# It goes on under the map, as the road does: waiting there, the player would be rid of
# it for free. The interact key is polled: it is held, and not pressed.
# Left out on purpose: at a stop, where the hatch is the hook's; and the stowaway of
# card #99, whose steps up there are a clue (game/scares/scares.gd).
class_name RoofWalker
extends Node3D

## Someone began to walk up there, and the first shove at the hatch.
signal walked
signal forced
## The player held the lid down until they gave up.
signal given_up
## The face is in: the player's fright, and the end of the light.
signal broke_in

enum Doing { NOTHING, WALKING, SHOVING, HANGING, LEAVING }

## The hatch's middle and half of its lid, in the cabin's space.
const HATCH := Vector3(0.55, 1.89, 0.2)
const LID := 0.228
## Up to where the model is the lid's: the planks end at 0.223 and the inner faces of the
## frame begin at 0.225.
const CUT := 0.224
const NIGHT_AT := -0.008
## Where they come from, over the bench, and where they stop for a moment.
const FROM := Vector3(-0.35, 1.93, 3.3)
const STRIDE := 0.42
const STEP_EVERY := 0.72
const STOPS_AFTER := 4
const STOPS_FOR := 1.8
const SHOVE_DB := 5.0
## How far open each shove leaves the lid, from 0 to 1, with nobody holding it and held;
## how fast it sinks back under the hands; how long between shoves.
const SHOVE := 0.17
const SHOVE_HELD := 0.07
const SINKS := 0.28
const SHOVE_EVERY := Vector2(0.9, 1.6)
## They wait a moment before the first one.
const LISTENS := 1.2
## Shoves withstood in a row before they give up.
const ENOUGH := 4
const OPEN_ANGLE := deg_to_rad(80.0)
## The face: how far below the roof its eyes come, how long it takes, and stays once it
## is seen, or at the most.
const HANGS_AT := Vector3(0.0, 0.26, 0.05)
const FACE_SIZE := 1.5
const DROPS_IN := 0.14
const STAYS := 0.75
const UNSEEN_FOR := 3.0
const SEEN_WITHIN := deg_to_rad(35.0)
const GLOW := 1.6

var doing := Doing.NOTHING
var open := 0.0
## The player's hands are on the lid now.
var held := false
var withstood := 0

var _who := &""
var _at := FROM
var _until := 0.0
var _steps := 0
var _told := false
var _time := 0.0
var _seen := 0.0
var _lid := Node3D.new()
# The hatch as it is modelled, which it is while shut, and what is left of it open.
var _hatch: MeshInstance3D
var _whole: Mesh
var _frame := ArrayMesh.new()
var _night := MeshInstance3D.new()
var _dust: CPUParticles3D
var _glow := WindowSpy.glow()
var _pane := Node3D.new()
var _face: SpyFigure
var _walker: CabinWalker
var _sounds: GameSounds
var _rng := RandomNumberGenerator.new()


# Takes the hatch's lid off its frame. The dust is a copy of the door's.
func _init(walker: CabinWalker, sounds: GameSounds, hatch: Node3D, dust: CPUParticles3D) -> void:
	_walker = walker
	_sounds = sounds
	_rng.randomize()
	_cut(hatch.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.004, 0.004, 0.005)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * LID * 2.0
	sheet.flip_faces = true
	_night.mesh = sheet
	_night.material_override = black
	_night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_night.position = HATCH + Vector3.UP * NIGHT_AT
	_night.visible = false
	add_child(_night)
	WorldView.cover_accent(_night)
	_dust = dust.duplicate() as CPUParticles3D
	_dust.emission_box_extents = Vector3(0.14, 0.01, 0.14)
	add_child(_dust)
	# Upside down, the face to whoever stands under the hatch.
	_pane.position = HATCH
	_pane.rotation.x = PI
	add_child(_pane)
	_glow.light_energy = GLOW
	_glow.omni_range = 1.2
	_glow.position = HATCH + Vector3(-0.12, -0.42, 0.35)
	_glow.visible = false
	add_child(_glow)


## This one sets off along the roof.
func send(visitor_id: StringName) -> void:
	if doing != Doing.NOTHING or BenchRiders.body_of(visitor_id) == null:
		return
	_who = visitor_id
	_at = FROM
	_steps = 0
	_until = 0.0
	open = 0.0
	withstood = 0
	_told = false
	doing = Doing.WALKING
	walked.emit()


## Whether the lid can be held down now.
func wants_hands() -> bool:
	return doing == Doing.SHOVING


## Gone at once, and nothing of it left.
func quiet() -> void:
	_take_the_face_away()
	doing = Doing.NOTHING
	open = 0.0
	held = false
	_set_lid()


## Nothing more here for whoever is up there: the lid falls and they walk away. A face
## already in goes as it was going, for it is in sight.
func send_off() -> void:
	if doing in [Doing.WALKING, Doing.SHOVING]:
		doing = Doing.LEAVING
		_until = 0.0
		held = false


func advance(delta: float) -> void:
	_time += delta
	held = wants_hands() and _hands_on_it() and Input.is_action_pressed(&"interact")
	match doing:
		Doing.WALKING:
			_walk(delta, HATCH)
		Doing.SHOVING:
			_shove(delta)
		Doing.HANGING:
			_hang(delta)
		Doing.LEAVING:
			open = move_toward(open, 0.0, delta * 4.0)
			_walk(delta, FROM)
	_set_lid()


func _walk(delta: float, to: Vector3) -> void:
	_until -= delta
	if _until > 0.0:
		return
	var way := Vector2(to.x - _at.x, to.z - _at.z)
	if way.length() < 0.05:
		if doing == Doing.LEAVING:
			quiet()
		else:
			doing = Doing.SHOVING
			_until = LISTENS
		return
	var stride := way.limit_length(STRIDE)
	_at += Vector3(stride.x, 0.0, stride.y)
	_steps += 1
	_until = STEP_EVERY * _rng.randf_range(0.85, 1.15) * (0.6 if doing == Doing.LEAVING else 1.0)
	# As if to listen to whoever is below.
	if doing == Doing.WALKING and _steps == STOPS_AFTER:
		_until += STOPS_FOR
	_sounds.play(GameSounds.ROOF_TREAD, _at)
	_shed_dust(_at)


func _shove(delta: float) -> void:
	if held:
		open = maxf(open - SINKS * delta, 0.0)
	_until -= delta
	if _until > 0.0:
		return
	if not _told:
		_told = true
		forced.emit()
	_until = _rng.randf_range(SHOVE_EVERY.x, SHOVE_EVERY.y)
	open = minf(open + (SHOVE_HELD if held else SHOVE), 1.0)
	withstood = withstood + 1 if held else 0
	_sounds.play(GameSounds.DOOR_SHOVE, HATCH, SHOVE_DB)
	_shed_dust(HATCH)
	if withstood >= ENOUGH:
		doing = Doing.LEAVING
		_until = 1.0
		held = false
		given_up.emit()
	elif open >= 1.0:
		_break_in()


func _break_in() -> void:
	held = false
	doing = Doing.HANGING
	_until = 0.0
	_seen = 0.0
	_sounds.play(GameSounds.DOOR_FORCED, HATCH)
	_face = SpyFigure.at(_pane, BenchRiders.body_of(_who), FACE_SIZE)
	_face.hanging = true
	_face.bend = 0.0
	_face.eyes = HANGS_AT + Vector3.DOWN * 0.5
	_glow.visible = true
	broke_in.emit()


func _hang(delta: float) -> void:
	_until += delta
	var face := HATCH + Vector3.DOWN * HANGS_AT.y
	var eyes := _walker.eyes
	if (-eyes.global_basis.z).angle_to(to_global(face) - eyes.global_position) < SEEN_WITHIN and eyes.current or _seen > 0.0:
		_seen += delta
	var leaves := _seen >= STAYS or _until >= UNSEEN_FOR
	_face.eyes = HANGS_AT + Vector3.DOWN * 0.5 * (1.0 - clampf(_until / DROPS_IN, 0.0, 1.0))
	_face.watched = eyes.global_position
	_face.agitation = 1.0 if _seen > WindowSpy.FROZEN else 0.1
	_face.advance(delta)
	if leaves:
		_take_the_face_away()
		doing = Doing.LEAVING
		_until = 0.3
		_sounds.play(GameSounds.DOOR_CLOSE, HATCH)


func _take_the_face_away() -> void:
	_glow.visible = false
	if _face != null:
		_face.queue_free()
		_face = null


# The sight on the lid, walking: the bench and the posts keep the hands.
func _hands_on_it() -> bool:
	if Game.rules.state.post != RunState.WALKING or _walker.covered or not _walker.settled() or _walker.seated:
		return false
	var aimed := _walker.aimed()
	return aimed != null and aimed.get_meta(&"use", &"") == RunState.POST_HATCH


func _shed_dust(at: Vector3) -> void:
	_dust.position = Vector3(at.x, 1.86, at.z)
	_dust.restart()


# Between shoves it does not lie still: someone leans on the other side.
func _set_lid() -> void:
	# Shut, it has nothing to hide, and the hook opens this hatch at a stop.
	_night.visible = open > 0.0
	_lid.visible = open > 0.0
	_hatch.mesh = _frame if open > 0.0 else _whole
	var quiver := 0.012 * sin(_time * 31.0) if doing == Doing.SHOVING and open > 0.0 else 0.0
	_lid.rotation.x = pow(maxf(open + quiver, 0.0), 1.8) * OPEN_ANGLE


# The triangles inside the frame go to a mesh of their own, hinged where the model has
# its hinges.
func _cut(whole: MeshInstance3D) -> void:
	_hatch = whole
	_whole = whole.mesh
	var lid := ArrayMesh.new()
	for surface: int in whole.mesh.get_surface_count():
		var arrays := whole.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var parts: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, index.size(), 3):
			var middle := (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
			parts[int(absf(middle.x) < CUT and absf(middle.z) < CUT)].append_array(index.slice(i, i + 3))
		for part: int in 2:
			if parts[part].is_empty():
				continue
			arrays[Mesh.ARRAY_INDEX] = parts[part]
			var to: ArrayMesh = lid if part == 1 else _frame
			to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			to.surface_set_material(to.get_surface_count() - 1, whole.get_active_material(surface))
	var hinge := Vector3(0.0, 0.0, LID)
	var leaf := MeshInstance3D.new()
	leaf.mesh = lid
	leaf.layers = whole.layers
	leaf.position = -hinge
	_lid.add_child(leaf)
	_lid.position = HATCH + hinge
	add_child(_lid)
	_lid.visible = false
