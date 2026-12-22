# How to get up from the bench or from crouching (card #125; docs/hud.md,
# section 3), low in the right corner, where every post says the same with the
# same key: "[R] Levantar". The lantern's hint, which has that corner while the
# player walks, moves up over it (game/ui/lantern_hint.gd).
# Left out on purpose: a hint to crouch while standing. The screen is empty by
# default (rule 1 of docs/hud.md), and the pause lists the key.
class_name StandUpHint
extends KeyPrompt

@export var posts: CabinPosts


func _init() -> void:
	super()
	action = &"leave_post"
	verb_key = "ui.prompt.stand_up"
	visible = false


func _process(_delta: float) -> void:
	visible = posts.shows_stand_up_key() and key_name() != ""
