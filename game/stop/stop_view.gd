# The view of a stop (card #55; docs/brainstorm.md, "Paradas"): the painting the
# carriage halts in front of, with what lies there. On a road in 3D (card #184) a
# model stands in the painting's place (stop_model.gd), and what is said of the
# painting here goes for it, but for the thinning out: it comes in over the first
# metres of the ride, and goes away whole into the fog. It stands behind the
# carriage and to its right, turned toward the seat, so the same painting shows
# in the right window, in the gap of the door and in the periscope, which is a
# second camera on the roof with a narrow lens.
#
# It only shows what the core decided: the stop of the point the carriage is at
# or, on a road (card #156), of the one it is riding to,
# and the finds the core hands over, those in plain sight from the arrival and
# the others once their search has been made. A find of the lantern shows while
# the lantern is raised at the window, one of the periscope only through it, one
# of the lightning only in the flash of a lightning that lit the stop (card #90).
# A find is a small thing painted into the view, with no glow and no mark.
#
# The painting rides in with the stage (stage.gd) and, when the carriage leaves,
# away behind it. It would cross the cabin and the layers beside the road on the
# way, so it thins out with the distance from its place, and those layers thin
# out as it arrives.
#
# The light outside, the flash and the periscope being up are only on the
# screen; a lightning flashes the stage only when the core says it lit this
# stop (from the window or the periscope, nobody at the door), so the painting
# never shows lit without the find the core counted. The search itself is SearchStop,
# which game/stop/stop.gd hands to the
# core. The hook (#56) has a view of its own on this painting, hook_view.gd,
# which asks here where each find hangs.
# During the Feira's siege (card #49) the painting carries the crowd
# (game/stop/crowd.gd), and the core hides its finds: the window and the
# periscope still look at it, and ask here which named visitor they aim at.
# At the theater it holds the stage the show ends on (show_stage.gd, card #179).
# Whoever climbed onto the roof unseen (card #99) shows only through the
# periscope (game/stop/roof_figure.gd), and is asked for the same way.
# Left out on purpose: the red accent of the painting's lanterns
# (it waits for the mask per layer, as in stage.gd), the sound of the lightning.
class_name StopView
extends Node3D

## The periscope went up or came down.
signal periscope_moved
## The wind dragged a find in before the carriage standing there; at is its place
## in the world (card #211).
signal find_blew_in(at: Vector3)
## What turned in the stop came to rest; at is the middle of it, in the world (card #182).
signal came_to_rest(at: Vector3)

const Stage := preload("res://game/stage/stage.gd")
const RoadView := preload("res://game/stage/road_view.gd")
const Portrait := preload("res://game/door/portrait.gd")
const PERISCOPE := &"investigation.periscope"
const LANTERN := &"investigation.lantern"
## What the finds of the lightning's flash are shown under: not a search since
## card #90, so no action id.
const LIGHTNING := &"lightning"
## Which way the painting stands from the seat: halfway between the door and the
## right window.
const BEARING := -PI * 0.25
## Metres from its place where the painting is whole, and where it is gone. The
## far one keeps it out of the cabin, which it would reach at about 9 m.
const WHOLE_WITHIN := 1.5
const GONE_AT := 7.0
## The colour of the light on the painting: the night, what the raised lantern
## adds and what the lightning adds at its strongest.
const NIGHT := Color(0.64, 0.64, 0.68)
const LANTERN_LIGHT := Color(0.56, 0.42, 0.26)
const FLASH_LIGHT := Color(0.8, 0.85, 0.9)
## How quickly the lantern's light comes and goes, as the lantern moves.
const LIGHT_RATE := 6.0
## How far in front of the painting a find hangs, in metres.
const FIND_GAP := 0.02
## The share of a painting's width that thins out into the ground at each side
## (x), and of its height at its foot (y) (card #108): the painting's right end
## stands right across the window, and the player saw the painted earth end there
## in a straight cut on the bare ground. No find is placed in them
## (tests/game/test_window_framing.gd).
const EDGE_FADE := Vector2(0.1, 0.06)
## How far past the painting's right end its earth goes on, in metres: it slopes
## down to the ground right behind the region's layer that crosses there (card
## #119). Its top is broken in steps this wide, by up to BANK_ROUGH metres.
const BANK_LENGTH := 4.5
const BANK_SLOPE := 1.6
const BANK_STEP := 0.1
const BANK_ROUGH := 0.05
## How far a stop in 3D goes before it is let go of, in the fog (card #184).
const MODEL_GONE_AT := 50.0
## It rides in from nearer than the fog, so it comes in over its first metres; one
## left before the carriage got there goes away over as many.
const MODEL_FADE := 5.0
const PERISCOPE_TURN_SPEED := 0.45
## How quickly what turns with the stop catches up with the core, which counts it ten
## times a second (card #175): it gathers speed and stops with a weight.
const TURN_RATE := 5.0
## Seconds what the hook took off the stop takes to face the carriage.
const FACING_SECONDS := 0.4
## The radius of the periscope's eyepiece (drawn by stop.gd), as a share of the
## window's height.
const EYEPIECE_RADIUS := 0.46

@export var stage: Node3D
## The camera the player looks through with the periscope down.
@export var seat: Camera3D

var periscope_up := false
## The lightning's light now, from 0 to 1.
var flash := 0.0

var _here: Painting
var _leaving: Array[Painting] = []
var _since_strike := INF
var _lantern := 0.0
# Whoever was last seen at the door, and the seconds the door still shows them go
# (Portrait.departure_seconds): the wind waits for the player to be free to look.
var _caller: StringName = &""
var _farewell := 0.0

@onready var _periscope: SeatedCamera = $Mount/Periscope
@onready var _hook: HookView = $Mount/Hook
@onready var _curtain: CurtainView = $Mount/Curtain
var _roof := RoofFigure.new()


func _ready() -> void:
	($Mount as Node3D).rotation.y = BEARING
	_periscope.turn_speed = PERISCOPE_TURN_SPEED
	$Mount.add_child(_roof)
	if stage != null:
		stage.moved.connect(_on_moved)
	Game.state_changed.connect(_refresh)
	Game.fact_recorded.connect(_on_fact)
	_arrive()
	_refresh()
	_lantern = 1.0 if _lantern_raised() else 0.0
	_place_all()
	_hook.serve(self)
	_curtain.serve(self)


func _process(delta: float) -> void:
	_since_strike += delta
	flash = Portrait.flash_at(_since_strike)
	_lantern = lerpf(_lantern, 1.0 if _lantern_raised() else 0.0, 1.0 - exp(-LIGHT_RATE * delta))
	_turn(delta)
	wait_for_the_wind(delta)
	_place_all()


## Lets this much time pass for what the wind is about to drag in: the test
## drives it by hand.
func wait_for_the_wind(seconds: float) -> void:
	_farewell = maxf(_farewell - seconds, 0.0)
	if _here == null or _farewell > 0.0:
		return
	for id: StringName in _here.waiting_for_wind():
		_here.blow_in(id)
		find_blew_in.emit(to_painting(find_spot(id)))


func _turn(delta: float) -> void:
	if delta <= 0.0:
		return
	# The core has forgotten the stop left behind, still in view: it goes on as it was.
	for old: Painting in _leaving:
		old.turn_to(fposmod(old.turned + old.pace * delta, 1.0), minf(old.pace * old.stop.turn_seconds, 1.0), delta)
	if _here == null or Game.rules == null or not _here.turns():
		return
	var step := wrapf(Game.rules.turn_share() - _here.turned, -0.5, 0.5) * (1.0 - exp(-TURN_RATE * delta))
	_here.pace = absf(step) / delta
	var played := _here.model.plays()
	_here.turn_to(fposmod(_here.turned + step, 1.0), minf(_here.pace * _here.stop.turn_seconds, 1.0), delta)
	if played and not _here.model.plays():
		came_to_rest.emit(_here.model.global_position)


func hook() -> HookView:
	return $Mount/Hook as HookView


## The rope of the theater's curtain, on the same winch (card #179).
func curtain() -> CurtainView:
	return $Mount/Curtain as CurtainView


## The stage of the stop that ends the show, with the carriage at it or on its way, or null.
func show_stage() -> ShowStage:
	return _here.show_stage if _here != null else null


## The lights of the stage as the show ends, from 1, as they burn, to 0 (card #180).
func dim_show(share: float) -> void:
	if _here != null and _here.show_stage != null:
		_here.model.presence = share


## Whether the carriage stands still in front of a stop.
func halted() -> bool:
	return _here != null and not (stage != null and stage.riding)


func raise_periscope() -> void:
	if periscope_up or not halted():
		return
	periscope_up = true
	_show_roof()
	_periscope.angles = Vector2(_first_look(), 0.0)
	_periscope.make_current()
	periscope_moved.emit()


func lower_periscope() -> void:
	if not periscope_up:
		return
	periscope_up = false
	_show_roof()
	look_from_seat(_periscope)
	periscope_moved.emit()


## Gives the view back to the seat from this camera.
func look_from_seat(camera: Camera3D) -> void:
	if seat != null:
		seat.make_current()
	else:
		camera.current = false


# The hook's questions. Its spots are in the painting's own space, where every
# find hangs on one plane.

## Where a find of this stop hangs.
func find_spot(id: StringName) -> Vector3:
	return _here.spot_of(id)


## Whether the hook can get to it from here: not while the stop has it behind, nor
## while the wind still drags it.
func in_reach(id: StringName) -> bool:
	return _here.in_front(id) and not _here.on_the_wind(id)


func to_painting(spot: Vector3) -> Vector3:
	return _here.root.global_transform * spot


## The point in the middle of this camera, as deep in the painting's space as this;
## on the plane of the finds when no depth is given.
func aimed_at(camera: Camera3D, depth := NAN) -> Vector3:
	var into := _here.root.global_transform.affine_inverse()
	var eye := into * camera.global_position
	var ahead := into.basis * -camera.global_basis.z
	return eye + ahead * (((_here.plane() if is_nan(depth) else depth) - eye.z) / ahead.z)


## Where a camera on the mount turns to look straight at a spot.
func angles_to(spot: Vector3) -> Vector2:
	return angles_to_world(to_painting(spot))


func angles_to_world(point: Vector3) -> Vector2:
	var at := ($Mount as Node3D).global_transform.affine_inverse() * point
	return Vector2(atan2(at.y, Vector2(at.x, at.z).length()), atan2(-at.x, -at.z))


## How far the hook's lens turns: its middle reaches every bit of the painting.
func aim_limits() -> Rect2:
	var layer := _here.stop.layers[0]
	return lens_limits(Painting.size_of(layer), layer.distance, _eye_over(layer), 0.0)


## The siege's crowd in front of the painting the carriage stands at, or null.
func crowd() -> Crowd:
	return _here.crowd if _here != null else null


## Whoever clings to the roof, as the periscope shows them (card #99). For the
## tests, which measure it against the lens.
func roof_figure() -> RoofFigure:
	return _roof


## The named visitor at this point of the camera's view, given as
## a share of it, or &"" when there is none there.
func named_at(camera: Camera3D, share: Vector2) -> StringName:
	if camera == null:
		return &""
	var point := share * camera.get_viewport().get_visible_rect().size
	var origin := camera.project_ray_origin(point)
	var direction := camera.project_ray_normal(point)
	var crowd_here := crowd()
	return crowd_here.named_at(origin, direction) if crowd_here != null else _roof.hit(origin, direction)


## A copy of a find for the hook to carry, lit like the painting.
func find_on_hook(id: StringName) -> MeshInstance3D:
	var panel := _here.copy_of(id)
	_here.root.add_child(panel)
	_here.hooked = id
	if panel.rotation.y != 0.0:
		panel.create_tween().tween_property(panel, ^"rotation:y", 0.0, FACING_SECONDS)
	return panel


## The hook carries nothing: what it did not take is in its place again, and
## the copy it carried goes.
func clear_hook(copy: MeshInstance3D) -> void:
	if _here != null:
		_here.hooked = &""
		_here.forget(copy)
	else:
		copy.queue_free()


## How far a lens may turn and still look at a painting this size (pitch on x,
## yaw on y, away from facing its middle), from `eye` metres above the painting's
## foot. `lens` is half of the round view it sees. Every bit of the painting
## can be reached, and the view never leaves it whole.
static func lens_limits(size: Vector2, distance: float, eye: float, lens: float) -> Rect2:
	var down := atan(eye / distance) - lens
	var up := atan((size.y - eye) / distance) - lens
	var side := maxf(atan(size.x * 0.5 / distance) - lens, 0.0)
	if down + up < 0.0:
		down = (down - up) * 0.5
		up = -down
	return Rect2(-down, -side, down + up, 2.0 * side)


## How much of a painting stands `offset` metres along the road from its place.
static func presence_at(offset: float) -> float:
	return 1.0 - smoothstep(WHOLE_WITHIN, GONE_AT, absf(offset))


func _on_moved() -> void:
	_hook.leave()
	_curtain.stop()
	lower_periscope()
	_arrive()


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.LIGHTNING_STRUCK and _here != null and _here.stop.id == StringName(fact.args["stop"]):
		_since_strike = 0.0
	if fact.type == FactTypes.FIND_COLLECTED or fact.type == FactTypes.FIND_LOST:
		if _here != null and _here.stop.id == StringName(fact.args["stop"]):
			_here.take_find(StringName(fact.args["find"]))


func _refresh() -> void:
	if Game.rules == null or not Game.rules.can_watch_stop():
		lower_periscope()
	_show_roof()
	_watch_the_door()
	if _here == null or Game.rules == null or Game.rules.stop_in_view() != _here.stop.id:
		return
	_besiege(_here)
	var blown: Array[StringName] = []
	if halted():
		blown = _here.missing_blown(Game.rules.plain_finds_in_view())
	_here.add_finds(Game.rules.plain_finds_in_view(), &"")
	_here.wait_for_wind(blown)
	for action: StringName in [PERISCOPE, LANTERN]:
		_here.add_finds(Game.rules.finds_shown_by(action), action)
	_here.add_finds(Game.rules.finds_shown_by_lightning(), LIGHTNING)


func _watch_the_door() -> void:
	var caller := Game.rules.visitor_at_door() if Game.rules != null else &""
	if caller == _caller:
		return
	_farewell = Portrait.departure_seconds(Game.rules, _caller)
	_caller = caller


# The painting of the stop in view now comes in; the one that was
# here goes away behind it, or vanishes at the refuge, which
# has a stage of its own and no stop.
func _arrive() -> void:
	var rules := Game.rules
	var region := Game.content.region(rules.current_region()) if rules != null and rules.current_region() != &"" else null
	var fog := region.stage if region != null else null
	if _here != null:
		_here.leave(stage)
		_leaving.append(_here)
		_here = null
	if fog == null:
		for old: Painting in _leaving:
			old.free_panels()
		_leaving.clear()
		return
	var stop := Game.content.stop(rules.stop_in_view()) if rules.stop_in_view() != &"" else null
	if stop == null or stop.layers.is_empty():
		return
	_here = Painting.new(stop, fog)
	add_child(_here.root, true)
	_here.settle(stage)
	_here.turn_to(rules.turn_share(), 0.0)
	_here.add_finds(rules.plain_finds_in_view(), &"")
	_besiege(_here)
	_aim_periscope(stop.layers[0])


# Only through the periscope, by the lantern's light (RunRules.can_call_stowaway).
func _show_roof() -> void:
	_roof.show_one(Game.rules.stowaway() if periscope_up and Game.rules != null and Game.rules.can_call_stowaway() else &"")


# The crowd stands in front of the painting while the core besieges its stop, and
# before that on the road to it, or it would come out of nowhere at the halt. It
# shows whoever still waits in it.
func _besiege(painting: Painting) -> void:
	if not (Game.rules.siege_active() or Game.rules.siege_ahead()):
		return
	if painting.crowd == null:
		painting.crowd = Crowd.new(painting.stop.layers[0], painting.plane(), painting.fog(), painting.model != null)
		painting.root.add_child(painting.crowd)
	painting.crowd.show_named(Game.rules.crowd_in_view())
	_aim_periscope(painting.stop.layers[0])


func _aim_periscope(layer: StageLayerDef) -> void:
	var half := atan(tan(deg_to_rad(_periscope.fov) * 0.5) * 2.0 * EYEPIECE_RADIUS)
	_periscope.limits = lens_limits(Painting.size_of(layer), layer.distance, _eye_over(layer), half).expand(Vector2(_crowd_pitch(0.0), 0.0))


# The pitch the periscope comes up with: level, or down to the crowd of a stop in
# 3D, which stands on the ground, under the lens.
func _first_look() -> float:
	return _crowd_pitch(0.5)


# To this share of the height of the crowd in 3D, or level without one.
func _crowd_pitch(share: float) -> float:
	var tall := crowd().tall() if crowd() != null else 0.0
	return -atan((_eye_over(_here.stop.layers[0]) - tall * share) / absf(_here.plane())) if tall > 0.0 else 0.0


# How high the mount stands over the foot of this layer.
func _eye_over(layer: StageLayerDef) -> float:
	return ($Mount as Node3D).position.y + global_position.y - Stage.GROUND_HEIGHT - layer.rise


func _lantern_raised() -> bool:
	return Game.rules != null and Game.rules.lantern_lights_stop()


func _place_all() -> void:
	var reach := 0.0
	var room := 1.0
	for index: int in range(_leaving.size() - 1, -1, -1):
		var old := _leaving[index]
		var offset := old.offset(stage)
		if old.gone(offset):
			old.free_panels()
			_leaving.remove_at(index)
			continue
		old.place(offset)
		old.light(NIGHT + FLASH_LIGHT * flash, flash)
		reach = maxf(reach, old.reach)
		room = minf(room, 1.0 - presence_at(offset))
	if _here != null:
		var offset := _here.offset(stage)
		_here.place(offset)
		_here.light(NIGHT + LANTERN_LIGHT * _lantern + FLASH_LIGHT * flash, flash)
		_here.show_finds({
			PERISCOPE: periscope_up,
			LANTERN: _lantern_raised(),
			LIGHTNING: flash > 0.0,
		})
		reach = maxf(reach, _here.reach)
		room = minf(room, 1.0 - presence_at(offset))
	if stage != null:
		stage.make_room(reach, room)
		var clear: Array[Array] = []
		for painting: Painting in _leaving + ([_here] if _here != null else []):
			clear.append_array(painting.clearings(global_position.z))
		stage.keep_clear(clear)
		_tone_ground()
		stage.light_up(flash)


# The ground takes the earth of the paintings that stand there. On a short road
# two of them are near their place at once, so both count: only
# the nearest made the ground jump from one to the other in a frame.
func _tone_ground() -> void:
	var there: Array[Painting] = []
	there.assign(_leaving)
	if _here != null:
		there.append(_here)
	there = there.filter(func(p: Painting) -> bool: return presence_at(p.offset(stage)) > 0.0)
	there.sort_custom(func(a: Painting, b: Painting) -> bool: return absf(a.offset(stage)) < absf(b.offset(stage)))
	var ends := PackedVector4Array()
	var tones := PackedVector3Array()
	var presences := PackedFloat32Array()
	for painting: Painting in there.slice(0, 2):
		ends.append(painting.ends())
		tones.append(painting.earth())
		presences.append(presence_at(painting.offset(stage)))
	stage.earth_of_stops(ends, tones, presences)


# A stop's painting on the stage: its layers and the finds shown on them.
class Painting:
	## Nearer than this to its place, the carriage got there.
	const PLACE_REACHED := 1.0
	## The clear ground about the crowd, in metres from its middle.
	const CROWD_REACH := 5.5

	var stop: StopDef
	var root := Node3D.new()
	## How far to the right of the road the painting reaches, in metres.
	var reach := 0.0

	## The find on the hook, which shows there and not in its place.
	var hooked: StringName = &""
	## The siege's crowd in front of it (card #49), or null.
	var crowd: Crowd

	## The stop in 3D, in the place of the painting, or null (card #184).
	var model: StopModel
	## Where the show ends (card #179), or null.
	var show_stage: ShowStage
	## How far round it is, from 0, at rest, to 1 (card #175).
	var turned := 0.0
	## The share of a turn it goes in a second.
	var pace := 0.0

	var _fog: StageDef
	var _materials: Array[ShaderMaterial] = []
	# find id -> its panel, and the searches that show it ("" for plain sight).
	var _finds: Dictionary[StringName, MeshInstance3D] = {}
	var _shown_by: Dictionary[StringName, Array] = {}
	# What was already here in this visit: the wind brings a thing once, and what the
	# rope let go of is back in its place.
	var _seen: Array[StringName] = []
	# What the wind is to drag in, unseen until then, and what it is dragging.
	var _waiting: Array[StringName] = []
	var _dragged: Array[StringName] = []
	var _light := NIGHT
	# The earth past its right end, or null.
	var _bank: ShaderMaterial
	var _left := false
	var _left_at := 0.0
	# In 3D: how far it was when the ride to it began, how much of it is there now
	# and how much was when the carriage left.
	var _from := 0.0
	var _share := 1.0
	var _share_then := 1.0
	var _traveled_then := 0.0

	func _init(stop_def: StopDef, fog: StageDef) -> void:
		stop = stop_def
		_fog = fog
		root.name = "Painting"
		root.rotation.y = BEARING
		if fog.in_3d and stop.model != null and ContentDB.check_stop_model(stop).is_empty():
			model = StopModel.new(stop.model)
			root.add_child(model)
			if stop.ends_the_show:
				show_stage = ShowStage.new()
				model.first_piece().add_child(show_stage)
			return
		for index: int in stop.layers.size():
			var layer := stop.layers[index]
			var panel := _panel(layer.texture, size_of(layer))
			panel.name = "Layer%d" % index
			(panel.material_override as ShaderMaterial).set_shader_parameter(&"edge_fade", EDGE_FADE)
			panel.position = Vector3(0.0, Stage.GROUND_HEIGHT + layer.rise + layer.height * 0.5, -layer.distance)
			root.add_child(panel)
			var side := size_of(layer).x * 0.5
			reach = maxf(reach, side * cos(BEARING) - layer.distance * sin(BEARING))
		if stop.earth_height > 0.0:
			root.add_child(_bank_panel())

	## Stands the pieces on the road's relief, where the carriage will halt.
	func settle(stage_node: Node3D) -> void:
		if model == null or stage_node == null:
			return
		var rest := root.transform
		rest.origin.z = 0.0
		_from = stage_node.ride_left()
		model.settle((root.get_parent() as Node3D).transform * rest, stage_node.traveled + stage_node.ride_left())

	## Whether it has ridden out of sight, `at` metres from its place.
	func gone(at: float) -> bool:
		return presence(at) <= 0.0 if _left or model == null else false

	## How much of it is there `at` metres from its place, from 0 to 1. One in 3D
	## rides off whole into the fog, unless the carriage never got to it: it would
	## stand by the next stop, through it.
	func presence(at: float) -> float:
		if model == null:
			return StopView.presence_at(at)
		if not _left:
			return clampf((_from - at) / MODEL_FADE, 0.0, 1.0) if _from > 0.0 else 1.0
		if _left_at > PLACE_REACHED:
			return _share_then * clampf(1.0 - (_left_at - at) / MODEL_FADE, 0.0, 1.0)
		return 1.0 if absf(at) <= MODEL_GONE_AT else 0.0

	## The ground it keeps clear, in the carriage's space: the middle and radius of
	## each circle, and where it is looked at from.
	func clearings(view_z: float) -> Array[Array]:
		var circles: Array[Array] = []
		if model == null:
			return circles
		for clear: Vector3 in stop.model.clearings:
			var at := root.global_transform * Vector3(clear.x, 0.0, clear.y)
			circles.append([Vector2(at.x, at.z), clear.z, Vector2(1.5, view_z + root.position.z), _share])
		if crowd != null:
			var at := root.global_transform * Vector3(0.0, 0.0, plane())
			circles.append([Vector2(at.x, at.z), CROWD_REACH, Vector2(1.5, view_z + root.position.z), _share])
		return circles

	static func size_of(layer: StageLayerDef) -> Vector2:
		return Vector2(layer.height * layer.texture.get_width() / float(layer.texture.get_height()), layer.height)

	func add_finds(ids: Array[StringName], action: StringName) -> void:
		for id: StringName in ids:
			if not _finds.has(id):
				_finds[id] = _find_panel(id)
				_shown_by[id] = []
				_seen.append(id)
				root.add_child(_finds[id])
			if not _shown_by[id].has(action):
				_shown_by[id].append(action)

	## Of these finds, the ones the wind takes that do not show here yet.
	func missing_blown(ids: Array[StringName]) -> Array[StringName]:
		return ids.filter(func(id: StringName) -> bool: return model != null and not _seen.has(id) and _entry_of(id).find.blown)

	func wait_for_wind(ids: Array[StringName]) -> void:
		for id: StringName in ids:
			_waiting.append(id)
			_solid(id).visible = false

	func waiting_for_wind() -> Array[StringName]:
		return _waiting.duplicate()

	func on_the_wind(id: StringName) -> bool:
		return _waiting.has(id) or _dragged.has(id)

	## The wind drags it from down the stop to its place.
	func blow_in(id: StringName) -> void:
		_waiting.erase(id)
		_dragged.append(id)
		var solid := _solid(id)
		solid.visible = true
		solid.transform = StopModel.blown_at(0.0)
		var drag := solid.create_tween()
		drag.tween_method(func(share: float) -> void: solid.transform = StopModel.blown_at(share), 0.0, 1.0, StopModel.BLOWN_SECONDS)
		drag.tween_callback(_dragged.erase.bind(id))

	func _solid(id: StringName) -> Node3D:
		return _finds[id].get_node(^"Solid") as Node3D

	func turns() -> bool:
		return model != null and model.turns()

	## Turns it, with the finds tied to it; speed is from 0 to 1 of the full one, and
	## seconds, how long the way there took.
	func turn_to(share: float, speed: float, seconds := 0.0) -> void:
		if not turns():
			return
		turned = share
		model.turn(share, speed, seconds)
		for id: StringName in _finds:
			if _goes_round(id):
				_finds[id].position = spot_of(id)
				_finds[id].rotation.y = _facing()

	func _goes_round(id: StringName) -> bool:
		return turns() and _entry_of(id).turns_in_the_dark

	# What turns rests behind, with its back to the carriage.
	func _facing() -> float:
		return wrapf(PI + TAU * turned, -PI, PI)

	func in_front(id: StringName) -> bool:
		return not _goes_round(id) or cos(_facing()) > 0.0

	## The hook took this find, or whatever held it did.
	func take_find(id: StringName) -> void:
		if _finds.has(id):
			forget(_finds[id])
			_finds.erase(id)
			_waiting.erase(id)
			_dragged.erase(id)
			_shown_by.erase(id)

	func copy_of(id: StringName) -> MeshInstance3D:
		return _find_panel(id)

	## Frees a find's panel. Every throw that catches makes one, so a material
	## kept after its panel would be lit and placed every frame for nothing.
	func forget(panel: MeshInstance3D) -> void:
		_materials.erase(panel.material_override)
		panel.queue_free()

	## How deep the finds hang.
	func plane() -> float:
		return -stop.layers[0].distance + FIND_GAP

	func spot_of(id: StringName) -> Vector3:
		if _goes_round(id):
			return model.tied(_entry_of(id))
		if model != null:
			var held := _entry_of(id).model_at
			return Vector3(held.x, Stage.GROUND_HEIGHT + held.y, plane())
		var layer := stop.layers[0]
		var size := size_of(layer)
		var share := Vector2(_entry_of(id).at) / layer.texture.get_size() - Vector2.ONE * 0.5
		var foot := Stage.GROUND_HEIGHT + layer.rise + size.y * 0.5
		return Vector3(share.x * size.x, foot - share.y * size.y, plane())

	## Metres along the road from its place: ahead while the carriage rides to
	## it, behind once it has left.
	func offset(stage_node: Node3D) -> float:
		if stage_node == null:
			return 0.0
		return _left_at - (stage_node.traveled - _traveled_then) if _left else stage_node.ride_left()

	# Where it stands when the carriage leaves: its place, or on the way to it
	# when it leaves before the halt (the core takes no other road on a road, card
	# #156). The stage has already started the
	# new ride, so the last place it was drawn at tells.
	func leave(stage_node: Node3D) -> void:
		_left = true
		_left_at = root.position.z
		_share_then = _share
		_traveled_then = stage_node.traveled if stage_node != null else 0.0
		for id: StringName in _finds:
			_finds[id].visible = _shown_by[id].has(&"")

	# The road runs along the world's z, and the view node has no turn of its own.
	func place(at: float) -> void:
		root.position.z = at
		if model != null:
			var share := presence(at)
			# While it changes, and once more: a find or a visitor may be new.
			if share < 1.0 or _share < 1.0:
				_share = share
				model.presence = share
				RoadView.fade(root, share)
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"presence", StopView.presence_at(at))
		if _bank != null:
			_bank.set_shader_parameter(&"presence", StopView.presence_at(at))
		if crowd != null:
			crowd.presence(StopView.presence_at(at))

	## The two ends of the painting's foot in the world: x and z of each.
	func ends() -> Vector4:
		var layer := stop.layers[0]
		var side := Vector3(size_of(layer).x * 0.5, 0.0, 0.0)
		var middle := Vector3(0.0, 0.0, -layer.distance)
		var left := root.global_transform * (middle - side)
		var right := root.global_transform * (middle + side)
		return Vector4(left.x, left.z, right.x, right.z)

	## The tone of its earth in the light it has now, in linear light, where the
	## panel's shader multiplies the two.
	func earth() -> Vector3:
		var tone := stop.ground_color.srgb_to_linear() * _light.srgb_to_linear()
		return Vector3(tone.r, tone.g, tone.b)

	## `strike` is the lightning's part of it, from 0 to 1.
	func light(color: Color, strike: float) -> void:
		_light = color
		for material: ShaderMaterial in _materials:
			material.set_shader_parameter(&"tint", color)
		if _bank != null:
			# Away from the painting it is the region's ground, and flashes with it.
			_bank.set_shader_parameter(&"tint", Stage.flashed(_fog.ground_color, strike))
			Stage.tone_earth(_bank, PackedVector4Array([ends()]), PackedVector3Array([earth()]), PackedFloat32Array([1.0]))
		if crowd != null:
			crowd.light(color)

	func fog() -> StageDef:
		return _fog

	func show_finds(active: Dictionary) -> void:
		for id: StringName in _finds:
			_finds[id].visible = id != hooked and _shown_by[id].any(func(action: StringName) -> bool: return action == &"" or active[action])

	func free_panels() -> void:
		root.queue_free()

	# It starts behind the faded side of the painting, which thins out onto it.
	func _bank_panel() -> MeshInstance3D:
		var layer := stop.layers[0]
		var width := size_of(layer).x
		var from := width * (0.5 - EDGE_FADE.x)
		var end := width * 0.5
		var foot := Stage.GROUND_HEIGHT + layer.rise
		var points := PackedVector3Array()
		var uvs := PackedVector2Array()
		for step: int in ceili((end - from + BANK_LENGTH) / BANK_STEP) + 1:
			var x := from + step * BANK_STEP
			var left := clampf(1.0 - (x - end) / BANK_LENGTH, 0.0, 1.0)
			var top := stop.earth_height * pow(left, BANK_SLOPE)
			top += BANK_ROUGH * sin(x * 7.3) * sin(x * 3.1) * left
			for y: float in [maxf(top, 0.0), 0.0]:
				points.append(Vector3(x, foot + y, -layer.distance - FIND_GAP))
				uvs.append(Vector2(x, y))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
		var panel := MeshInstance3D.new()
		panel.name = "Bank"
		panel.mesh = mesh
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bank = Stage.ground_material(_fog)
		_bank.set_shader_parameter(&"standing", true)
		panel.material_override = _bank
		return panel

	func _find_panel(id: StringName) -> MeshInstance3D:
		var find := _entry_of(id).find
		var image := find.texture
		var height := find.height
		var panel := _panel(image, Vector2(height * image.get_width() / float(image.get_height()), height))
		panel.name = String(id).replace(".", "_")
		panel.position = spot_of(id)
		if _goes_round(id):
			panel.rotation.y = _facing()
		# In 3D the picture stays, unseen, for what shows, moves and hides it; the
		# model rides on it.
		if model != null:
			panel.add_child(StopModel.find_model(find))
			panel.layers = 0
		return panel

	func _entry_of(id: StringName) -> StopFindDef:
		return stop.finds.filter(func(e: StopFindDef) -> bool: return e != null and e.find != null and e.find.id == id)[0]

	func _panel(image: Texture2D, size: Vector2) -> MeshInstance3D:
		var mesh := QuadMesh.new()
		mesh.size = size
		var panel := MeshInstance3D.new()
		panel.mesh = mesh
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := Stage.panel_material(image, NIGHT, _fog)
		_materials.append(material)
		panel.material_override = material
		return panel
