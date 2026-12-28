# The stage of the theater for the end of the show (card #179; docs/run.md, section 6):
# the page and the rope in their places once they left the playbill, the curtain as low as
# the winch brought it, and in the front row, smiling, whoever the player lost or gave
# away. All of it is read from the core (RunRules.is_piece_set, curtain_share, audience),
# so a run loaded halfway opens as it was.
# They stand facing the player, who has the show's mask on, and wear the theater's own
# grinning one: a smile that tells nobody's nature. The mask of the show is not on the
# stage: it is on the player's face (game/ui/worn_mask.gd).
# It stands in the space of the booth's model (tools/blender/theater.py), where the places
# below were measured: its front is +z and its counter 1.72 m high.
# Decoration (docs/arquitetura.md, section 6): how they sway draws from no generator.
# Left out on purpose: the claps from inside the carriage (docs/run.md, section 6), which
# wait for a playtest of their own.
class_name ShowStage
extends Node3D

const CURTAIN_AT := Vector3(0.0, 3.4, 0.83)
const PAGE_AT := Vector3(-0.62, 1.9, 0.98)
const PAGE_TURN := Vector3(-0.5, 0.25, 0.0)
const ROPE_AT := Vector3(1.52, 3.05, 1.02)
## Where the rope runs over the top of the mouth, for whoever pulls it.
const PULLEY_AT := Vector3(1.36, 3.46, 1.02)
## The front row, from the middle out: the middle is left clear for the stage.
const ROW: Array[Vector3] = [
	Vector3(-1.05, 0.0, 2.3), Vector3(0.75, 0.0, 2.4), Vector3(-1.85, 0.0, 2.15),
	Vector3(1.6, 0.0, 2.2), Vector3(-2.6, 0.0, 1.95), Vector3(2.5, 0.0, 1.95), Vector3(-0.2, 0.0, 2.45),
]
const BODY_SCALE := 1.15
## Where the mask sits on the head's bone, and how big it is against a face.
const MASK_UP := 0.1
const MASK_OUT := 0.13
const MASK_SIZE := 0.52
const SWAY := 0.035
## How quickly the curtain catches up with the core, which counts it by teeth.
const RATE := 9.0

var curtain := TheaterCurtain.new()

var _page: Node3D
var _rope: Node3D
var _audience: Dictionary[StringName, Node3D] = {}
var _masks: Dictionary[StringName, Node3D] = {}
var _time := 0.0
var _gone := false


func _init() -> void:
	name = "ShowStage"
	curtain.position = CURTAIN_AT
	add_child(curtain)


func _ready() -> void:
	_page = _piece(&"page", PAGE_AT, PAGE_TURN)
	_rope = _piece(&"rope", ROPE_AT, Vector3.ZERO)
	Game.state_changed.connect(refresh)
	refresh()
	curtain.lower(_share())


func _process(delta: float) -> void:
	_time += delta
	var now := lerpf(curtain.down(), _share(), 1.0 - exp(-RATE * delta))
	curtain.lower(_share() if absf(now - _share()) < 0.001 else now)
	for id: StringName in _audience:
		var body := _audience[id]
		body.rotation.z = SWAY * sin(_time * 1.3 + body.position.x * 2.0)


func refresh() -> void:
	var rules := Game.rules
	if rules == null:
		return
	_page.visible = rules.is_piece_set(&"page")
	_rope.visible = rules.is_piece_set(&"rope")
	var seats: Array[StringName] = []
	# They come in with the player's mask on, not before: until then it is an empty theater.
	if rules.is_piece_set(&"mask") and not _gone:
		seats = rules.audience()
	for id: StringName in _audience.keys():
		if not seats.has(id):
			_audience[id].queue_free()
			_audience.erase(id)
			_masks.erase(id)
	for id: StringName in seats:
		if not _audience.has(id) and _audience.size() < ROW.size():
			_seat(id)


## The rope's end over the mouth, in the world.
func pulley() -> Vector3:
	return global_transform * PULLEY_AT


func audience() -> Array[StringName]:
	return _audience.keys()


## The show is over for them too: they are gone, and their masks lie where they stood.
func release_audience() -> void:
	if _gone:
		return
	_gone = true
	for id: StringName in _audience:
		var left := StopModel.find_model(Game.content.find(&"find.mask"))
		left.scale = Vector3.ONE * MASK_SIZE
		left.position = Vector3(_audience[id].position.x, 0.06, _audience[id].position.z)
		left.rotation = Vector3(-PI * 0.42, _audience[id].position.x, 0.0)
		add_child(left)
		_audience[id].queue_free()
	_audience.clear()
	_masks.clear()


func _share() -> float:
	return Game.rules.curtain_share() if Game.rules != null else 0.0


func _piece(piece: StringName, at: Vector3, turn: Vector3) -> Node3D:
	var model := StopModel.find_model(Game.content.find(StringName("find.%s" % piece)))
	model.name = String(piece).capitalize()
	model.position = at
	model.rotation = turn
	add_child(model)
	return model


func _seat(id: StringName) -> void:
	var def := Game.content.visitor(id)
	if def == null or def.body == null:
		return
	var body := Crowd.body_in(def.body, StandardMaterial3D.new(), Color(1.25, 1.2, 1.15))
	body.name = String(id).replace(".", "_")
	body.position = ROW[_audience.size()]
	# The models face -Z, and the carriage is at +z.
	body.rotation.y = PI + body.position.x * 0.16
	body.scale = Vector3.ONE * BODY_SCALE
	add_child(body)
	Crowd.pose_arms(body, _audience.size())
	_audience[id] = body
	_masks[id] = mask_on(body)


## Puts the theater's grinning mask on a visitor's body, which faces -Z.
static func mask_on(body: Node3D) -> Node3D:
	var skeletons := body.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var held := BoneAttachment3D.new()
	held.bone_name = "head"
	skeletons[0].add_child(held)
	var mask := StopModel.find_model(Game.content.find(&"find.mask"))
	mask.scale = Vector3.ONE * MASK_SIZE
	mask.position = Vector3(0.0, MASK_UP, -MASK_OUT)
	mask.rotation.y = PI
	held.add_child(mask)
	return mask
