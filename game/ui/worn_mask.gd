# The show's mask on the player's face (card #179; docs/run.md, section 6): the dark inside
# of it round the two holes for the eyes. It comes over the sight as the player puts it on,
# for a moment, and is there again at the winch, where they play the last act: in the cabin
# it would only be in the way of walking, and of the door they have to watch.
# Under every word of the interface, which is not behind the mask.
# Left out on purpose: the player's breath in it, which is a sound's.
class_name WornMask
extends ColorRect

const HOLES := preload("res://game/ui/worn_mask.gdshader")
const PUT_ON_SECONDS := 2.6
## How quickly it comes over the sight and leaves it, a share of it a second.
const RATE := 2.4

@export var view: StopView

var _held := 0.0
var _on := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	color = Color.WHITE
	var paint := ShaderMaterial.new()
	paint.shader = HOLES
	material = paint
	hide()


func _ready() -> void:
	Game.fact_recorded.connect(_on_fact)


func _process(delta: float) -> void:
	wear(delta)


## How much of it is over the sight, from 0 to 1.
func on() -> float:
	return _on


## Lets this much time pass: the test drives it by hand.
func wear(seconds: float) -> void:
	_held = maxf(_held - seconds, 0.0)
	# At the winch it is already on: the picture changes to the lens at once.
	var at_winch := view != null and view.curtain().looked_through()
	_on = 1.0 if at_winch else move_toward(_on, 1.0 if _held > 0.0 else 0.0, seconds * RATE)
	visible = _on > 0.0
	(material as ShaderMaterial).set_shader_parameter(&"on", _on)


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.PIECE_SET and StringName(fact.args["piece"]) == &"mask":
		_held = PUT_ON_SECONDS
