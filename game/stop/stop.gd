# The HUD of a stop (card #55): the name of the place and what the player can do
# there from the post they stand at (card #88, game/carriage/posts.gd), with the
# periscope's eyepiece around the view while it is up. It turns each choice into
# SearchStop for the core, and raises and lowers the periscope on the view
# (game/stop/stop_view.gd), which shows what came of it.
#
# Since card #103 (docs/hud.md, section 3) nothing stands in a corner plaque:
# the name of the place is in the upper left, what the post offers is a key and
# a verb low in the middle, and "[R] Levantar" is in the lower right corner, as
# at the door. At the right window it offers the searches taken from there (the
# lantern, "[Q] Erguer a lanterna"), only while they serve: the lantern only to
# a player who carries it, and each search while it serves in this visit
# (RunRules.search_serves). The
# lightning is the weather (card #90): nothing calls it, and its flash shows the
# stop to whoever stands at the window or the periscope when it falls.
# The periscope is a post of its own: posts.gd calls look_through_periscope as
# the player stops there, and its eyepiece says how to get up
# (game/ui/eyepiece.gd). At the hatch the hook is out from the start (card #56):
# "[Mouse] Mirar" and "[Clique] Lançar o gancho", then "[Clique] Segure para
# recolher a corda" while the rope is out (card #214). Both are hook_pull, anywhere on
# the view; with the aim put away (Esc) it takes the hook out again, and the
# hatch says so (review of #103). leave_post puts the aim away and gets the
# player up, or lets go of
# the rope while it is out (decided by Leonardo on 19/12): the corner
# says which. While the hook flies or comes back nothing gets the player up, and
# the corner is empty. The corner stands apart from the stop's plaque: at the
# window a face looks in on the road too (card #98), with no stop to name.
# At the theater the hatch has the curtain's rope instead of the hook (card #179):
# "[Clique] Segure para baixar o pano", and leave_post always gets the player up.
# A note says what the player feels: the hurt hand, the hook that is gone; or that
# the light holds still what goes round there (card #175).
# Walking, nothing shows.
#
# In the Feira's siege (card #49) the stop shows the crowd and nothing can be
# searched: the window and the periscope only name the place and, while the
# aim rests on a named visitor of the crowd, "[E] Chamar à porta", which
# interact answers with CallFromCrowd. The aim is the cursor at the window, and
# the middle of the view at the periscope, whose lens the mouse turns (card
# #109), and on a controller.
# Whoever clings to the roof (card #99) is called the same way, from the
# periscope alone, which is where they are seen.
# It shows only while the carriage stands at a stop with nobody at the door; a
# knock lowers the periscope, and posts.gd gets the player up.
# The periscope sees by the lantern's light (card #57): once the lantern is out
# the eyepiece shows nothing, but for the lightning's flash. What a search
# burns shows only on the cabin's flame, never here.
extends Control

const DoorScreen := preload("res://game/door/door.gd")
const AIM_KEY := "ui.prompt.aim"
const LOOK_KEY := "ui.prompt.look"
const THROW_KEY := "ui.stop.hook"
const TAKE_HOOK_KEY := "ui.prompt.take_hook"
const WIND_KEY := "ui.prompt.wind"
const LOWER_CURTAIN_KEY := "ui.prompt.lower_curtain"
const STAND_UP_KEY := "ui.prompt.stand_up"
const LET_GO_KEY := "ui.stop.let_go"
const HURT_KEY := "ui.stop.hand_hurt"
const HOOK_LOST_KEY := "ui.stop.hook_lost"
const LIGHT_HOLDS_KEY := "ui.stop.light_holds"

@export var view: StopView
## The door's plaque, which keeps the screen while it still shows a visitor.
@export var door: Control

var _buttons: Array[InvestigationButton] = []
var _can_search := false
var _can_watch := false
var _can_throw := false
# The visitor the aim rests on and may call: of the siege's crowd, or the one on
# the roof (card #99). &"" for none.
var _target: StringName = &""
var _periscope_sees := true
# The hand hurts, the hook is gone or the light holds the stop: the note says so.
var _feels := false

## The player carries the lantern (game/carriage/posts.gd): only then it can be
## raised at the window.
var lantern_in_hand := false:
	set(value):
		lantern_in_hand = value
		if is_node_ready():
			_refresh()

@onready var _plaque: Control = %Plaque
@onready var _place: Label = %Place
@onready var _searches: Container = %Searches
@onready var _eyepiece: Eyepiece = %Eyepiece
@onready var _aim: KeyPrompt = %Aim
@onready var _pull: KeyPrompt = %Pull
@onready var _call: KeyPrompt = %Call
@onready var _leave: KeyPrompt = %Leave
@onready var _note: Label = %Note
@onready var _hook: HookView = view.hook()
@onready var _curtain: CurtainView = view.curtain()


func _ready() -> void:
	if Game.content != null:
		for action: InvestigationDef in Game.content.investigations():
			if action.searches_stop and action.post == &"":
				var button := InvestigationButton.make(action)
				button.pressed.connect(_search.bind(action.id))
				# A key and a verb, which a click also takes: text, not a plank.
				button.theme_type_variation = &"TalkOption"
				_searches.add_child(InvestigationButton.row(button, true))
				_buttons.append(button)
	add_child(PlaquePointer.new())
	view.periscope_moved.connect(_refresh)
	_hook.changed.connect(_refresh)
	_curtain.changed.connect(_refresh)
	Game.state_changed.connect(_refresh)
	# Under the map (#54) nobody looks through the periscope.
	visibility_changed.connect(_on_covered)
	_refresh()


# The end of the ride out of the refuge and of the lightning come from the screen,
# not from the core, so they are watched here.
func _process(_delta: float) -> void:
	_update()


func _unhandled_input(event: InputEvent) -> void:
	if not _plaque.is_visible_in_tree():
		return
	if _hook.is_out() and event.is_action_pressed(&"hook_pull"):
		_hook.pull()
	elif _curtain.is_out() and event.is_action_pressed(&"hook_pull"):
		_curtain.pull()
	elif _takes_the_hook_out() and event.is_action_pressed(&"hook_pull"):
		_hook.take_out()
	elif _target != &"" and event.is_action_pressed(&"interact"):
		Game.submit(CallStowaway.new(_target) if _target == Game.rules.stowaway() else CallFromCrowd.new(_target))
	elif _hook.phase == HookView.Phase.AIM and event.is_action_pressed(&"ui_cancel"):
		# Esc puts the aim away and keeps the player at the hatch; the
		# controller's B is leave_post too, which the posts hear first, so it
		# gets the player up, stopping the aim (card #102). Esc never lets the
		# rope go: only leave_post does, which the corner names (card #103).
		_hook.stop()
	elif not PlaqueInput.press_focused(self, event):
		return
	get_viewport().set_input_as_handled()


## Whether the eyepiece shows nothing: the periscope is up with the lantern out
## and no flash lighting the stop.
func periscope_blind() -> bool:
	return _eyepiece.blind


## Searches the stop through the periscope and raises it, as the player stops at
## its post. Looking again is the same search, the one of this visit, unless it
## was made blind and there is light now (card #92).
func look_through_periscope() -> void:
	if Game.rules == null or not Game.rules.can_watch_stop():
		return
	# The siege's crowd hides the stop: the periscope looks at it unsearched.
	if Game.rules.can_search_stop() and Game.rules.search_serves(StopView.PERISCOPE) and not Game.submit(SearchStop.new(StopView.PERISCOPE)):
		return
	view.raise_periscope()


## The visitor the player can call at this point of the view in use, as a share
## of it: a named one of the siege's crowd, or whoever clings to the roof (card
## #99); &"" otherwise.
func call_target_at(share: Vector2) -> StringName:
	if Game.rules == null or not (Game.rules.can_call_from_crowd() or Game.rules.can_call_stowaway()):
		return &""
	return view.named_at(view.get_viewport().get_camera_3d(), share)


# At the hatch with the aim put away and a hook to throw.
func _takes_the_hook_out() -> bool:
	return Game.rules != null and Game.rules.state.post == RunState.POST_HATCH and not _hook.is_out() and _can_throw


func _search(action_id: StringName) -> void:
	if not _plaque.visible or _hook.is_out():
		return
	if Game.rules.search_serves(action_id):
		Game.submit(SearchStop.new(action_id))


func _refresh() -> void:
	var rules := Game.rules
	_can_search = rules != null and rules.can_search_stop()
	_can_watch = rules != null and rules.can_watch_stop()
	_can_throw = rules != null and rules.can_throw_hook()
	_periscope_sees = rules == null or rules.search_sees(StopView.PERISCOPE)
	# With the rope out too: it may hurt the hand and stay in it (card #214).
	if _can_watch or (rules != null and rules.held_by() != &""):
		_note.text = HOOK_LOST_KEY if not rules.has_hook() else HURT_KEY if rules.hand_is_hurt() else LIGHT_HOLDS_KEY
		_feels = not rules.has_hook() or rules.hand_is_hurt() or rules.light_holds_the_stop()
		var node := Game.content.map_node(rules.carriage_node())
		_place.text = node.name_key if node != null else ""
	_update()


func _update() -> void:
	var door_taken := door != null and (door as DoorScreen).shows_visitor()
	var post := Game.rules.state.post if Game.rules != null else RunState.WALKING
	var at_window := post == RunState.POST_WINDOW
	var at_hatch := post == RunState.POST_HATCH
	var at_periscope := post == RunState.POST_PERISCOPE and view.periscope_up
	var besieged := _can_watch and not _can_search and not at_hatch
	var shown := (at_window or at_hatch or at_periscope) and (_can_search or besieged or _hook.is_out() or _curtain.is_out()) and view.halted() and not door_taken
	_searches.visible = at_window and not _hook.is_out() and _can_search
	_target = call_target_at(_aim_share()) if shown and (besieged or at_periscope) else &""
	_call.visible = _target != &""
	var crowd := view.crowd()
	if crowd != null:
		crowd.aim(_target)
	for button: InvestigationButton in _buttons:
		var taken := shown and not Game.rules.search_serves(button.action_id)
		# Not offered off: a lantern the player does not carry is no choice at
		# all (card #102), and a search that serves no more goes (#103).
		var carried := button.action_id != StopView.LANTERN or lantern_in_hand
		button.visible = carried and not taken
		button.disabled = not carried or taken
		button.get_parent().visible = button.visible
	var phase := _hook.phase
	# On the curtain's rope the lens only looks around: nothing is aimed at.
	_aim.visible = at_hatch and (phase == HookView.Phase.AIM or _curtain.is_out())
	_aim.action = &"look" if _curtain.is_out() else &"hook_aim"
	_aim.verb_key = LOOK_KEY if _curtain.is_out() else AIM_KEY
	_pull.visible = at_hatch and (phase == HookView.Phase.AIM or phase == HookView.Phase.HELD or _takes_the_hook_out() or _curtain.is_out())
	_pull.verb_key = LOWER_CURTAIN_KEY if _curtain.is_out() else WIND_KEY if phase == HookView.Phase.HELD else TAKE_HOOK_KEY if not _hook.is_out() else THROW_KEY
	# The eyepiece names the way up at the periscope; at the hatch nothing gets
	# the player up while the hook flies or comes back.
	# Not tied to the door: the face at the window is the ignored visitor, whom
	# the door still shows going.
	_leave.visible = at_window or (at_hatch and shown and (not _hook.is_out() or _hook.can_stop()))
	_leave.verb_key = LET_GO_KEY if at_hatch and phase == HookView.Phase.HELD else STAND_UP_KEY
	# At the window too: a lost hook leaves the hatch with no use, and the player
	# is stood up from it before reading why.
	_note.visible = _feels
	_eyepiece.visible = view.periscope_up
	_eyepiece.blind = view.periscope_up and view.flash <= 0.0 and not _periscope_sees
	if _plaque.visible != shown:
		_plaque.visible = shown
	if shown:
		_keep_focus()


# Where the player aims, as a share of the view: the cursor, or the middle
# through the periscope, which has no cursor, and on a controller.
func _aim_share() -> Vector2:
	if view.periscope_up or InputPrompts.device == InputPrompts.Device.PAD:
		return Vector2(0.5, 0.5)
	var viewport := get_viewport()
	return viewport.get_mouse_position() / viewport.get_visible_rect().size


# A controller has the searches' own buttons (X raises the lantern), but
# interact presses the focused one too, as on the door's plaque.
func _keep_focus() -> void:
	if not is_visible_in_tree():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is InvestigationButton and is_ancestor_of(focused) and focused.is_visible_in_tree():
		if not (focused as InvestigationButton).disabled:
			return
	for button: InvestigationButton in _buttons:
		if button.is_visible_in_tree() and not button.disabled:
			button.grab_focus()
			return


func _on_covered() -> void:
	_hook.covered = not is_visible_in_tree()
	_curtain.covered = _hook.covered
	if _hook.covered:
		view.lower_periscope()
