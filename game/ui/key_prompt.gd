# A key and what it does, as the HUD tells it (card #103, docs/hud.md): the box
# of the key (game/ui/key_cap.gd) and the verb beside it, "[R] Levantar". It is
# a hint, not a button: the action itself answers the key, wherever the screen
# that shows the hint handles it. It hides while the device in use has no key
# for the action, so a verb never shows without its key.
# Left out on purpose: a click on the hint; the mouse has its own keys, shown in
# the hint itself.
class_name KeyPrompt
extends HBoxContainer

## Pixels between the box and the verb.
const GAP := 4

## The action whose key is shown.
@export var action: StringName:
	set(value):
		action = value
		if _cap != null:
			_cap.action = value
			_follow_cap()
## The translation key of the verb.
@export var verb_key := "":
	set(value):
		verb_key = value
		if _verb != null:
			_verb.text = value

var _cap: KeyCap
var _verb: Label


static func make(action_name: StringName, verb: String) -> KeyPrompt:
	var prompt := KeyPrompt.new()
	prompt.action = action_name
	prompt.verb_key = verb
	return prompt


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)
	_cap = KeyCap.new()
	_cap.name = "Key"
	add_child(_cap, false, INTERNAL_MODE_FRONT)
	_verb = Label.new()
	_verb.name = "Verb"
	_verb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_verb, false, INTERNAL_MODE_FRONT)
	_cap.visibility_changed.connect(_follow_cap)


func _ready() -> void:
	_cap.action = action
	_verb.text = verb_key
	_follow_cap()


## The name of the key shown now; "" while the device has none for the action.
func key_name() -> String:
	return _cap.key_name()


## The verb as the player reads it.
func verb() -> String:
	return tr(verb_key)


# The verb goes with its key: with no key the hint would read as a broken line.
func _follow_cap() -> void:
	_verb.visible = _cap.visible
