# What the lantern's key does in the hand of a player walking the cabin (card
# #92; docs/hud.md, section 3), low in the right corner, where a post says how to
# get up: "[Q] Apagar a lanterna", or light it. A lantern that will not light
# keeps the hint, dimmed and with the reason (rule 2 of docs/hud.md): one reason
# for no oil and for the one an impostor put out on the road, so the hint
# denounces nobody (card #96).
# Seated or crouched (card #125), the corner says how to get up, and this hint
# stands beside it (game/ui/stand_up_hint.gd): over it, it was on the row of the
# journey caption, whose long lines reach that far (review of #125).
# Left out on purpose: how much oil is left, which only the flame shows.
class_name LanternHint
extends KeyPrompt

const PUT_OUT_KEY := "ui.use.put_out_lantern"
const LIGHT_KEY := "ui.use.light_lantern"
const WILL_NOT_LIGHT_KEY := "ui.use.lantern_will_not_light"
const BLOCKED := Color(0.6, 0.6, 0.6)
## Pixels between the two hints of the corner.
const APART := 10.0

@export var posts: CabinPosts
@export var stand_up: StandUpHint

@onready var _corner := Vector2(offset_left, offset_right)


func _init() -> void:
	super()
	action = &"lantern"
	visible = false


func _process(_delta: float) -> void:
	visible = posts.shows_lantern_key() and key_name() != ""
	if not visible:
		return
	var aside := stand_up.get_combined_minimum_size().x + APART if posts.shows_stand_up_key() else 0.0
	offset_left = _corner.x - aside
	offset_right = _corner.y - aside
	var rules := Game.rules
	var blocked := not rules.lantern_burns() and not rules.can_light_lantern()
	verb_key = WILL_NOT_LIGHT_KEY if blocked else PUT_OUT_KEY if rules.lantern_burns() else LIGHT_KEY
	modulate = BLOCKED if blocked else Color.WHITE
