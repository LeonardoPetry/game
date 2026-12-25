# How to get up from the bench or from crouching (card #125; docs/hud.md,
# section 3), low in the right corner, where every post says the same with the
# same key: "[R] Levantar". The lantern's hint, which has that corner while the
# player walks, moves beside it (game/ui/lantern_hint.gd). Watching the road (card
# #158) the same key shuts the door, and the corner says so.
# Left out on purpose: a hint to crouch while standing. The screen is empty by
# default (rule 1 of docs/hud.md), and the pause lists the key.
class_name StandUpHint
extends KeyPrompt

const STAND_UP_KEY := "ui.prompt.stand_up"
const SHUT_DOOR_KEY := "ui.prompt.shut_door"

@export var posts: CabinPosts


func _init() -> void:
	super()
	action = &"leave_post"
	verb_key = STAND_UP_KEY
	visible = false


func _process(_delta: float) -> void:
	var watching := posts.watching_road()
	visible = (watching or posts.shows_stand_up_key()) and key_name() != ""
	verb_key = SHUT_DOOR_KEY if watching else STAND_UP_KEY
