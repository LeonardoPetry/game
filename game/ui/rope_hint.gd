# How the carriage is set going, told at the refuge until the player does it once (card
# #170; docs/hud.md, section 10): since the map takes the carriage nowhere, nothing else
# says that the ropes by the windows do. In the lower left corner, out of the sight's way
# (card #137), and only while nothing else has a use coming: nobody at the door, nothing
# held up before the player.
# Not down at the camp either (card #97): the ropes are inside.
# Once a rope was pulled it never shows again: at each crossroads the sight's verb is enough.
class_name RopeHint
extends KeyPrompt

const VERB_KEY := "ui.use.pull_rope"

@export var posts: CabinPosts
@export var door: Control

## A rope was pulled: the player knows.
var learned := false


func _init() -> void:
	super()
	action = &"interact"
	verb_key = VERB_KEY
	visible = false


func _ready() -> void:
	super()
	posts.rope_pulled.connect(func(_at: Vector3) -> void: learned = true)


func _process(_delta: float) -> void:
	visible = not learned and _nothing_to_do() and key_name() != ""


func _nothing_to_do() -> bool:
	var rules := Game.rules
	if rules == null or rules.current_region() != &"" or posts.covered or posts.post() != RunState.WALKING:
		return false
	return not posts.walker.outside() and not door.call(&"shows_visitor") and not posts.any_post_usable()
