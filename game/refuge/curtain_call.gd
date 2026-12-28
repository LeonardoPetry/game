# The end of the show, once the curtain is down (card #180; docs/run.md, section 7),
# before the page that closes the run (morning.gd), which waits for it.
# With the show ended, the player still looks at the stage from the winch: the applause has
# stopped, the Apresentador comes out before the curtain, bows for the last time and is not
# there any more; whoever sat in the front row is gone too, and their masks lie on the
# ground. The candle goes out.
# With only impostors aboard, the player lets go of the winch in a cabin gone dark, and
# when the flame rallies somebody stands before them with the player's mask on.
# Which of the two it is, the core has already decided and written (RunRules.ending): this
# reads it on the fact, so a run loaded after its end opens on the page. Nothing here
# speaks, and nothing but the pause answers a key.
# Decoration (docs/arquitetura.md, sections 2 and 6): it touches no rule and draws from no
# generator.
# Left out on purpose: the scenes the two may still make (docs/run.md, "As cutscenes"), and
# the ends by hunger and by the Apresentador, which have their own.
class_name CurtainCall
extends Node

## It took the player, or is over.
signal playing_changed

## When each beat begins, in seconds: his bow,
const HE_COMES := 1.8
const HE_BOWS := 3.6
const HE_GOES := 7.0
const THEY_GO := 8.0
const CANDLE_OUT := 9.2
const SHOW_OVER := 10.4
## and the one who takes the player's place.
const LETS_GO := 2.0
const FLAME_BACK := 3.0
const TAKES_OVER := 6.6
const REPLACED := 7.4
## Where he bows, in the booth's space: on the ground, before the curtain.
const HE_STANDS := Vector3(0.0, 0.0, 1.75)
## How far from the player's eyes the impostor stands, and where along the cabin they may.
const FACE_TO_FACE := 1.15
const CABIN := Vector2(-0.55, 3.0)

@export var view: StopView
@export var posts: CabinPosts
@export var walker: CabinWalker
@export var riders: BenchRiders
@export var carriage: Node3D
@export var sounds: GameSounds

var _ending := &""
var _time := 0.0
var _him: RingmasterFigure
var _other: Node3D


func _ready() -> void:
	Game.fact_recorded.connect(_on_fact)
	Game.state_changed.connect(_on_state_changed)


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if playing() and not event.is_action(&"pause"):
		get_viewport().set_input_as_handled()


func playing() -> bool:
	return _ending != &""


## Plays on by this many seconds. Public for the tests, which drive time by hand.
func advance(delta: float) -> void:
	if not playing():
		return
	var before := _time
	_time += delta
	if _ending == FactTypes.CURTAIN:
		_last_bow(before, delta)
	else:
		_somebody_else(before, delta)


func _on_fact(fact: Fact) -> void:
	# Only for whoever sees the curtain fall: the end may come by a command with no screen.
	if fact.type != FactTypes.RUN_ENDED or not Game.rules.curtain_fell() or not view.curtain().is_out():
		return
	_ending = Game.rules.ending()
	_time = 0.0
	posts.watching_scene = true
	playing_changed.emit()


# Another run came in halfway.
func _on_state_changed() -> void:
	if playing() and (Game.rules == null or not Game.rules.curtain_fell()):
		_finish()


func _last_bow(before: float, delta: float) -> void:
	var stage := view.show_stage()
	if _him == null:
		_him = RingmasterFigure.new()
		# Out from the booth, toward the carriage: he faces his own +z.
		_him.position = HE_STANDS
		stage.add_child(_him)
		# Only now: entering the tree turns it on.
		_him.set_process(false)
	_him.perform(_time >= HE_COMES and _time < HE_GOES, _time >= HE_BOWS, delta)
	if _passed(THEY_GO, before):
		stage.release_audience()
	if _passed(CANDLE_OUT, before):
		sounds.play(GameSounds.LANTERN_OUT)
	view.dim_show(1.0 - smoothstep(CANDLE_OUT, CANDLE_OUT + 0.5, _time))
	if _time >= SHOW_OVER:
		_finish()


func _somebody_else(before: float, delta: float) -> void:
	if _passed(LETS_GO, before):
		# Already out, it makes no sound going out.
		if Game.rules.lantern_burns():
			sounds.play(GameSounds.LANTERN_OUT)
		view.curtain().stop()
		walker.unlock()
		walker.walking = false
	carriage.set(&"blackout", (_time >= LETS_GO and _time < FLAME_BACK) or _time >= TAKES_OVER)
	carriage.set(&"staged_flame", _time >= FLAME_BACK and _time < TAKES_OVER)
	carriage.set(&"staged_relight", true)
	if _passed(FLAME_BACK, before):
		_stand_before_the_player()
	if _passed(TAKES_OVER, before):
		sounds.play(GameSounds.LANTERN_OUT)
	if _other != null:
		# The dark takes them whole: a shape left in it would be a third answer.
		_other.visible = _time < TAKES_OVER
		# Nearer, too slowly to be sure of it.
		_other.position.z = move_toward(_other.position.z, _eyes().z, 0.05 * delta)
		_look_at_them()
	if _time >= REPLACED:
		_finish()


# Whoever it is stood by the bench or on the step: there they are no more.
func _stand_before_the_player() -> void:
	var id := _usurper()
	var def := Game.content.visitor(id)
	if def == null or def.body == null:
		return
	var rider := riders.rider_of(id)
	if rider != null:
		rider.hide()
	_other = Crowd.body_in(def.body, StandardMaterial3D.new(), Color.WHITE)
	var eyes := _eyes()
	# On the side of the cabin with room for them.
	var ahead := -1.0 if eyes.z - FACE_TO_FACE >= CABIN.x else 1.0
	_other.position = Vector3(eyes.x * 0.5, 0.0, clampf(eyes.z + ahead * FACE_TO_FACE, CABIN.x, CABIN.y))
	# The models face -Z.
	_other.rotation.y = 0.0 if ahead > 0.0 else PI
	carriage.add_child(_other)
	Crowd.pose_arms(_other, 1)
	ShowStage.mask_on(_other)
	_look_at_them()


# The curtain shows what each impostor aboard is, one after the other: the last one.
func _usurper() -> StringName:
	var facts := Game.rules.state.facts.entries().filter(func(fact: Fact) -> bool: return fact.type == FactTypes.IMPOSTOR_REVEALED)
	return StringName(facts[-1].args["visitor"]) if not facts.is_empty() else &""


func _eyes() -> Vector3:
	return carriage.to_local(walker.head().origin)


func _look_at_them() -> void:
	var way := _other.position + Vector3(0.0, 1.32, 0.0) - _eyes()
	walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))


func _passed(beat: float, before: float) -> bool:
	return before < beat and _time >= beat


func _finish() -> void:
	_ending = &""
	for node: Node in [_him, _other]:
		if node != null:
			node.queue_free()
	_him = null
	_other = null
	carriage.set(&"staged_flame", false)
	carriage.set(&"staged_relight", false)
	posts.watching_scene = false
	if Game.rules == null or not Game.rules.curtain_fell():
		carriage.set(&"blackout", false)
		view.dim_show(1.0)
		walker.walking = true
	playing_changed.emit()
