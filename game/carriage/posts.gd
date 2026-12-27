# The posts of the cabin (card #88; docs/brainstorm.md, "Andar pela cabine e os
# postos"; docs/arquitetura.md, section 7): the player walks, aims the sight at
# the door, the right window, the periscope or the hatch and presses interact,
# and the camera locks there with the cursor free; leave_post gets them up
# again. The cursor stays caught at the periscope and at the hatch, where the mouse
# turns the lens (cards #109 and #175), and over the road watched from the door (below). Entering and leaving are EnterPost and LeavePost for the core, which
# keeps the post (section 2); the walking, the eyes and the cursor are this
# screen's.
#
# A post takes the player only while it has a use: the door while someone is
# there, or on the road with nobody there, to watch what comes behind (below);
# the window while the carriage stands at a stop nobody interrupts, or while an
# ignored visitor's face looks in (card #98), and never with the cloth down over
# it; the periscope then, or while someone knocks, to look at them from the roof; the
# hatch while the hook can be thrown or is out. When that use ends (a knock
# interrupts the stop, the carriage rides on, the visitor goes), the player is
# stood up. At the hatch, leave_post waits while the hook flies or comes back,
# and lets go of the rope while something holds it (decided by Leonardo on
# 19/12, card #103, docs/hud.md, section 5): getting out of what the player is
# doing is the same key at every post. The player stays at the hatch then.
# The core keeps the post in the save: a run loaded at a post opens there, if
# the post still has a use, and walking otherwise (review of #88). A run loaded
# with something on the rope opens on the hook (game/stop/hook_view.gd), and so
# at the hatch.
#
# The lantern is picked up from where it hangs and carried (decided by Leonardo
# on 18/12): in hand is only the screen's, since no rule reads it, and the door
# and the window offer to raise it only to a player who carries it. Hung at the
# window by its search, it leaves the hand, and interact takes it back down from
# there (TakeLanternDown). In the hand of a player walking, its key puts it out
# and lights it (card #92, game/ui/lantern_hint.gd says which): its light is the
# core's (LightLantern, PutOutLantern), since it burns oil and hides from the
# road. At the door and the window the same key raises it, which lights it.
#
# With nobody knocking the player opens the door, wider than the gap, and watches the road
# (card #158). It is the door's post too, but nothing of the door's screen comes up:
# the sight holds still, the cursor stays caught, and interact shuts the door as
# leave_post does. The look is the core's (WatchRoad), sent once the door is open
# enough to see, or he would already be bowing in the first glimpse of him. The map
# over it stops the look; whoever knocks shuts the door and stands the player up, so
# nothing of them is seen for free.
#
# The cloth rolled above the window (card #98, game/carriage/window_cloth.gd)
# is used from walking like the lantern: interact lets it down over the window,
# or rolls it back up. It is the core's (CoverWindow, UncoverWindow), since
# who is outside sees the player only through an uncovered window. The left
# window has one too (card #127), used the same way.
#
# The bench (card #125) is used from walking too, and is no post: sitting on it
# and crouching are only the walker's, since no rule asks for them. leave_post
# gets up from both, as from a post. On the bench the hands use only what is
# within the sight's reach (nothing since card #128 took the bench away from the
# lantern and the cloth), and a post asks to get up first, as from another.
# Each of the three seats is its own Area3D, so whoever rides inside will take
# theirs away (card #126).
#
# Whoever rides on the bench is asked there to keep watch on the road behind, and
# relieved the same way (card #162): the core's (AskLookout, DismissLookout).
#
# At the theater with the three pieces (card #179) the playbill gives them one by one, and
# then the hatch opens on the curtain's rope instead of the hook (curtain_view.gd).
#
# Under the map (#54) nothing here answers; the map
# is a thing held, not a post, so the post is kept (docs/arquitetura.md, section 7):
# the periscope, lowered under it, comes up again when it closes, if the stop
# is still there. Whether a post still has a use is this screen's to judge:
# the core only keeps where the player is (the simulator does not walk).
# The pause (game/ui/pause.gd) frees the cursor itself and stops this node with
# the tree; the next frame after it catches the cursor again where the mouse looks.
# The sight opens wider on something usable and says what using it does
# (card #103, game/ui/crosshair.gd): the verb comes from here, which knows what
# each thing is for.
class_name CabinPosts
extends Node

const PERISCOPE := &"investigation.periscope"
## The uses of the cabin's things that are not posts (the "use" meta of their
## Area3D).
const TAKE_LANTERN := &"lantern"
const HANG_LANTERN := &"lantern_hook"
const WINDOW_CLOTH := &"window_cloth"
const LEFT_WINDOW_CLOTH := &"left_window_cloth"
## How long the ropes answer nothing after the carriage leaves the refuge or gets there. A road taken is not undone, and the second press of a quick double
## one, on the rope or on the plank that covered it, would take the next step unseen.
const ROPE_REST_SECONDS := 1.0
## The map on its nail (card #170, map_on_nail.gd).
const MAP := &"map"
## The playbill by the door, whose pieces go to the theater's stage (card #179).
const PLAYBILL := &"playbill"
## The ropes by the side windows (cards #168 and #170, window_rope.gd): all that moves the
## carriage is asked by them.
const LEFT_ROPE := &"left_rope"
const RIGHT_ROPE := &"right_rope"
const BENCH := &"bench"
## A log by the refuge's fire (card #97), sat on as the bench is.
const LOG_SEAT := &"log_seat"
## Whoever sits on that log (card #133): their "visitor" meta says who.
const TALK := &"talk"
## Whoever rides on the bench (card #162): their "visitor" meta says who.
const LOOKOUT := &"lookout"
## What the sight says using each thing does (card #103).
const USE_VERBS := {
	RunState.POST_DOOR: "ui.use.door",
	RunState.POST_WINDOW: "ui.use.window",
	RunState.POST_PERISCOPE: "ui.use.periscope",
	RunState.POST_HATCH: "ui.use.hatch",
	TAKE_LANTERN: "ui.use.take_lantern",
	HANG_LANTERN: "ui.use.hang_lantern",
	BENCH: "ui.use.sit",
	LOG_SEAT: "ui.use.sit_log",
	TALK: "ui.use.talk",
	MAP: "ui.use.take_map",
}
const COVER_WINDOW_KEY := "ui.use.cover_window"
const UNCOVER_WINDOW_KEY := "ui.use.uncover_window"
const TURN_HERE_KEY := "ui.use.turn_here"
const MOVE_ON_KEY := "ui.use.move_on"
const SET_OUT_KEY := "ui.map.set_out"
const LAST_NIGHT_KEY := "ui.map.last_night"
const RETURN_KEY := "ui.refuge.return"
const HOLD_HATCH_KEY := "ui.use.hold_hatch"
const WATCH_ROAD_KEY := "ui.use.watch_road"
const ASK_LOOKOUT_KEY := "ui.use.lookout"
const DISMISS_LOOKOUT_KEY := "ui.use.dismiss_lookout"
## Seconds the door takes to open enough for the road to be seen (card #158).
const LOOK_AFTER := 0.6
## What each piece on the playbill asks for, at the theater (card #179).
const PIECE_VERBS: Dictionary[StringName, String] = {
	&"mask": "ui.use.wear_mask",
	&"page": "ui.use.read_page",
	&"rope": "ui.use.tie_rope",
}
const PULL_CURTAIN_KEY := "ui.use.pull_curtain"

## The player talks to this one at the refuge's fire (game/refuge/fire_talk.gd).
signal talked(visitor_id: StringName)
## The player pulled the rope by a window, here (card #168).
signal rope_pulled(at: Vector3)
## The rope was pulled at the refuge: what setting out asks comes first
## (game/map/departure.gd).
signal set_out_asked
## The rope was pulled with a piece of the show still to be taken here, which holds the
## carriage (RunRules.piece_holds_the_carriage).
signal held_by_the_piece
## The rope was pulled at the theater, where the show holds it (card #179).
signal held_by_the_show
signal map_taken

@export var carriage: Node3D
@export var walker: CabinWalker
@export var door: Control
@export var stop: Control
@export var view: StopView
@export var crosshair: Crosshair
@export var eyepiece: Eyepiece
## Off in the tests run in a window, which would lose the mouse to the game.
@export var drives_mouse := true

## The player watches a scene (card #160): there is nothing for the cursor to do.
var watching_scene := false

## Under an overlay that keeps the mouse (the map).
var covered := false:
	set(value):
		var uncovered := covered and not value
		covered = value
		walker.covered = value
		# The stop's periscope comes down under the map. The roof's stays up, but
		# the eyes leave its lens: they hold the map, which it cannot see (#137).
		carriage.call(&"hold_visitor_periscope", value)
		if _looking_at_visitor:
			_show_roof(not value)
		if uncovered and _at == RunState.POST_PERISCOPE and not _looking_at_visitor and _at_stop():
			stop.call(&"look_through_periscope")

# The post this screen locked the player at: the core may stand them up on its
# own (a new day, a new run), and the screen follows.
var _at := RunState.WALKING
var _looking_at_visitor := false
# Whom the roof's lens looks at: another at the door is not theirs to see.
var _watched := &""
var _roof: Camera3D
# When the carriage last left the refuge or got there, in the engine's milliseconds.
var _ropes_since := -int(ROPE_REST_SECONDS * 1000.0)
var _lantern_hung := false
# At the door with nobody there, watching the road, and for how long the door has
# been open to it.
var _peeking := false
var _peeked := 0.0


func _ready() -> void:
	door.approach_changed.connect(_on_door_approach)
	Game.state_changed.connect(_on_state_changed)
	Game.fact_recorded.connect(_on_fact)
	eyepiece.hide()
	_on_state_changed()


# The cursor caught for walking goes back with the screen (the tests, later the
# flow controller): left caught, the next screen would have no cursor.
func _exit_tree() -> void:
	# Nobody looks any more: the core would go on counting a look with no screen.
	if _peeking and Game.rules != null and Game.rules.watches_road():
		Game.submit(StopWatchingRoad.new())
	if drives_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_keep_posts_in_step()
	_watch_the_road(delta)
	crosshair.visible = post() == RunState.WALKING and not covered
	var aimed := walker.aimed()
	crosshair.lit = crosshair.visible and can_use(aimed)
	crosshair.verb_key = verb_of(aimed) if crosshair.lit else ""
	if drives_mouse and Input.mouse_mode != mouse_mode_wanted():
		Input.mouse_mode = mouse_mode_wanted()


## The cursor is captured while the player walks, at the periscope and at the hatch,
## for the mouse to look and to aim the hook, and watching the road, where there is nothing to point at. It is
## free at the other posts and under the map.
func mouse_mode_wanted() -> Input.MouseMode:
	var looks := post() == RunState.WALKING or post() == RunState.POST_PERISCOPE or post() == RunState.POST_HATCH or _peeking
	return Input.MOUSE_MODE_CAPTURED if watching_scene or (looks and not covered) else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if covered or Game.rules == null:
		return
	if post() == RunState.WALKING and event.is_action_pressed(&"interact"):
		if not use(walker.aimed()):
			return
	elif shows_lantern_key() and event.is_action_pressed(&"lantern"):
		Game.submit(PutOutLantern.new() if Game.rules.lantern_burns() else LightLantern.new())
	elif shows_stand_up_key() and event.is_action_pressed(&"leave_post"):
		walker.get_up()
	elif post() == RunState.WALKING and event.is_action_pressed(&"crouch"):
		walker.toggle_crouch()
	elif post() != RunState.WALKING and event.is_action_pressed(&"leave_post"):
		leave()
	elif _peeking and event.is_action_pressed(&"interact"):
		leave()
	else:
		return
	get_viewport().set_input_as_handled()


## The post the player stands at, as the core keeps it.
func post() -> StringName:
	return Game.rules.state.post if Game.rules != null else RunState.WALKING


func lantern_in_hand() -> bool:
	return carriage.get(&"lantern_in_hand")


## Whether the lantern's key puts it out and lights it now: in the hand of a
## player walking, in the cabin or at the camp.
func shows_lantern_key() -> bool:
	return Game.rules != null and not covered and post() == RunState.WALKING and lantern_in_hand()


## Whether leave_post gets the player up from the bench or from crouching now.
func shows_stand_up_key() -> bool:
	return Game.rules != null and not covered and post() == RunState.WALKING and (walker.seated or walker.crouched)


## Whether the player holds the door open to watch the road.
func watching_road() -> bool:
	return _peeking and not covered


## Uses what the sight found: takes or hangs the lantern, or goes to a post.
## Answers whether anything happened.
func use(pick: Area3D) -> bool:
	if not can_use(pick):
		return false
	if _hatch_is_forced(pick):
		# Held, not pressed: whoever forces it asks the key itself (roof_walker.gd).
		return true
	match _use_of(pick):
		TAKE_LANTERN:
			# The core first: in the hand while it still hangs at the window, it
			# would be taken back out of it (_on_state_changed).
			if Game.rules != null and Game.rules.lantern_hangs_at_window():
				Game.submit(TakeLanternDown.new())
			_set_lantern_in_hand(true)
			return true
		HANG_LANTERN:
			_set_lantern_in_hand(false)
			return true
		WINDOW_CLOTH, LEFT_WINDOW_CLOTH:
			var left := _use_of(pick) == LEFT_WINDOW_CLOTH
			return Game.submit(UncoverWindow.new(left) if _cloth_is_down(left) else CoverWindow.new(left))
		LEFT_ROPE, RIGHT_ROPE:
			if Time.get_ticks_msec() - _ropes_since < ROPE_REST_SECONDS * 1000.0 or not _pull_rope(_use_of(pick) == LEFT_ROPE):
				return false
			(pick.get_parent() as WindowRope).pull()
			rope_pulled.emit(pick.global_position)
			return true
		MAP:
			map_taken.emit()
			return true
		PLAYBILL:
			return Game.submit(SetPiece.new(Game.rules.piece_to_set()))
		BENCH, LOG_SEAT:
			walker.sit_on(pick)
			return true
		TALK:
			talked.emit(StringName(pick.get_meta(&"visitor")))
			return true
		LOOKOUT:
			return Game.submit(DismissLookout.new() if _keeps_watch(pick) else AskLookout.new(StringName(pick.get_meta(&"visitor"))))
	return enter(_use_of(pick))


## The translation key of what using this thing does; "" for nothing.
func verb_of(pick: Area3D) -> String:
	var use_of := _use_of(pick)
	if use_of == WINDOW_CLOTH or use_of == LEFT_WINDOW_CLOTH:
		return UNCOVER_WINDOW_KEY if _cloth_is_down(use_of == LEFT_WINDOW_CLOTH) else COVER_WINDOW_KEY
	if use_of == LEFT_ROPE or use_of == RIGHT_ROPE:
		return _rope_verb()
	if use_of == RunState.POST_DOOR and not door.call(&"can_go_to_door"):
		return WATCH_ROAD_KEY
	if _hatch_is_forced(pick):
		return HOLD_HATCH_KEY
	if use_of == RunState.POST_HATCH and Game.rules != null and Game.rules.can_lower_curtain():
		return PULL_CURTAIN_KEY
	if use_of == PLAYBILL:
		return PIECE_VERBS.get(Game.rules.piece_to_set(), "")
	if use_of == LOOKOUT:
		return DISMISS_LOOKOUT_KEY if _keeps_watch(pick) else ASK_LOOKOUT_KEY
	return USE_VERBS.get(use_of, "")


## Whether using what the sight found would do anything now: nothing on the way
## to the bench or from it, when the hands are busy with the body.
func can_use(pick: Area3D) -> bool:
	if not walker.settled():
		return false
	match _use_of(pick):
		&"":
			return false
		TAKE_LANTERN:
			return carriage.call(&"lantern_can_be_taken")
		HANG_LANTERN:
			return lantern_in_hand()
		WINDOW_CLOTH, LEFT_WINDOW_CLOTH:
			return Game.rules != null
		LEFT_ROPE, RIGHT_ROPE:
			return not walker.seated and not walker.outside() and Game.rules != null and not Game.rules.ringmaster_waits() \
					and not Game.rules.run_ended() and _rope_answers()
		MAP:
			return not walker.seated and Game.rules != null and not Game.rules.ringmaster_waits() and not Game.rules.run_ended()
		PLAYBILL:
			return not walker.seated and Game.rules != null and Game.rules.piece_to_set() != &"" and view.halted()
		BENCH, LOG_SEAT:
			return not walker.seated
		TALK:
			var def := Game.content.visitor(StringName(pick.get_meta(&"visitor")))
			return def != null and not def.fire_lines.is_empty()
		LOOKOUT:
			# From the bench too: they sit beside the player.
			return Game.rules != null and not Game.rules.ringmaster_waits() and not Game.rules.run_ended() \
					and (_keeps_watch(pick) or Game.rules.can_ask_lookout(StringName(pick.get_meta(&"visitor"))))
	return not walker.seated and (_hatch_is_forced(pick) or usable(_use_of(pick)))


# Whether this is the hatch, with someone forcing it from the roof (card #200).
func _hatch_is_forced(pick: Area3D) -> bool:
	return _use_of(pick) == RunState.POST_HATCH and (carriage.get_node(^"Scares") as Scares).roof.wants_hands()


## Whether this post has a use now, for a player walking to it.
func usable(at: StringName) -> bool:
	if Game.rules == null:
		return false
	match at:
		RunState.POST_DOOR:
			return door.call(&"can_go_to_door") or _road_in_sight()
		RunState.POST_WINDOW:
			return _window_usable()
		RunState.POST_PERISCOPE:
			return door.call(&"can_go_to_door") or _at_stop()
		RunState.POST_HATCH:
			return view.hook().is_out() or view.curtain().is_out() or (_at_stop() and (Game.rules.can_throw_hook() or Game.rules.can_lower_curtain()))
	return false


## Stops at this post, if it has a use and the player is walking.
func enter(at: StringName) -> bool:
	if post() != RunState.WALKING or not usable(at) or not Game.submit(EnterPost.new(at)):
		return false
	_show_post(at)
	return true


# The screen's half of a post: the eyes, and what the post opens.
func _show_post(at: StringName) -> void:
	_at = at
	_peeking = at == RunState.POST_DOOR and not door.call(&"can_go_to_door")
	_peeked = 0.0
	walker.lock_to(carriage.call(&"road_spot" if _peeking else &"post_spot", at) as Node3D)
	match at:
		RunState.POST_DOOR:
			if not _peeking:
				door.call(&"go_to_door")
		RunState.POST_PERISCOPE:
			_look_through_periscope()
		RunState.POST_HATCH:
			if Game.rules.can_lower_curtain():
				view.curtain().take_out()
			elif not view.hook().is_out():
				view.hook().take_out()


## Gets up from the post. Unless forced, not while the hook flies or comes
## back; while the rope is out it lets go of it instead, and the player stays
## at the hatch (card #103).
func leave(forced := false) -> bool:
	var at := post()
	if at == RunState.WALKING:
		return false
	var hook := view.hook()
	if not forced and at == RunState.POST_HATCH and hook.is_out() and hook.phase != HookView.Phase.AIM:
		if hook.phase != HookView.Phase.HELD:
			return false
		hook.stop()
		return true
	# The core first: the door's screen answers leave_door with approach_changed,
	# which must find the player already walking.
	Game.submit(LeavePost.new())
	_stood_up(at)
	return true


func _stood_up(at: StringName) -> void:
	_at = RunState.WALKING
	walker.unlock()
	var hook := view.hook()
	match at:
		RunState.POST_DOOR:
			if _peeking:
				_peeking = false
				carriage.set(&"watching_road", false)
			else:
				door.call(&"leave_door")
		RunState.POST_PERISCOPE:
			_stop_looking_through_periscope()
		RunState.POST_HATCH:
			if hook.phase == HookView.Phase.AIM:
				hook.stop()
			view.curtain().stop()


# The way to the road behind is clear, and nobody is still going from the door.
func _road_in_sight() -> bool:
	return Game.rules.road_behind_clear() and not door.call(&"shows_visitor")


# The look begins once the door is open enough, and again after the map.
func _watch_the_road(delta: float) -> void:
	if not _peeking:
		return
	carriage.set(&"watching_road", not covered)
	if covered:
		_peeked = 0.0
		if Game.rules.watches_road():
			Game.submit(StopWatchingRoad.new())
		return
	_peeked += delta
	if _peeked >= LOOK_AFTER and not Game.rules.watches_road():
		Game.submit(WatchRoad.new())


func _on_fact(fact: Fact) -> void:
	if fact.type == FactTypes.REGION_ENTERED or fact.type == FactTypes.REFUGE_RETURNED:
		_ropes_since = Time.get_ticks_msec()


# The ropes answer whenever the carriage can go somewhere, or is held by what they say.
func _rope_answers() -> bool:
	var rules := Game.rules
	return rules.current_region() == &"" or rules.way_by(true) != &"" or rules.can_return_to_refuge() or rules.piece_holds_the_carriage() or rules.show_holds_the_carriage()


func _rope_verb() -> String:
	var rules := Game.rules
	if rules.current_region() == &"":
		return LAST_NIGHT_KEY if rules.can_spend_last_night() else SET_OUT_KEY
	if rules.way_by(true) == &"" and rules.can_return_to_refuge():
		return RETURN_KEY
	return MOVE_ON_KEY if rules.way_by(true) == rules.way_by(false) else TURN_HERE_KEY


func _pull_rope(left: bool) -> bool:
	var rules := Game.rules
	if rules.current_region() == &"":
		set_out_asked.emit()
		return true
	if rules.way_by(left) != &"":
		return Game.submit(TravelRoad.new(rules.way_by(left)))
	if rules.can_return_to_refuge():
		return Game.submit(ReturnToRefuge.new())
	if rules.show_holds_the_carriage():
		held_by_the_show.emit()
	else:
		held_by_the_piece.emit()
	return true


func _cloth_is_down(left: bool) -> bool:
	if Game.rules == null:
		return false
	return Game.rules.left_window_covered() if left else Game.rules.window_covered()


func _keeps_watch(pick: Area3D) -> bool:
	return Game.rules.lookout() == StringName(pick.get_meta(&"visitor"))


func _use_of(pick: Area3D) -> StringName:
	return pick.get_meta(&"use", &"") if pick != null else &""


# Looking at the stop: in the Feira's siege (card #49) it shows the crowd,
# though nothing there can be searched.
func _at_stop() -> bool:
	return Game.rules.can_watch_stop() and view.halted()


func _window_usable() -> bool:
	return not Game.rules.window_covered() and (_at_stop() or Game.rules.face_at_window() != &"")


# The door's screen ends the door's post on its own: cancel, a door left with
# nobody at it.
func _on_door_approach(at_door: bool) -> void:
	if not at_door and post() == RunState.POST_DOOR:
		leave(true)


func _keep_posts_in_step() -> void:
	var at := post()
	if _at != RunState.WALKING and at != _at:
		_stood_up(_at)
	elif _at == RunState.WALKING and at != RunState.WALKING:
		# A run loaded (or swapped in) at a post this screen never entered.
		if usable(at):
			_show_post(at)
		else:
			Game.submit(LeavePost.new())
		return
	# Under the map too: left at the door's post, whoever knocks would wear their
	# patience as if they were being answered.
	if at == RunState.POST_DOOR and _peeking and not _road_in_sight():
		leave(true)
		return
	if covered:
		return
	if at == RunState.WALKING and view.hook().is_out():
		enter(RunState.POST_HATCH)
		return
	var kept := true
	match at:
		RunState.POST_WINDOW:
			kept = _window_usable()
		RunState.POST_PERISCOPE:
			kept = _still_watched() if _looking_at_visitor else view.periscope_up and _at_stop()
		RunState.POST_HATCH:
			kept = usable(RunState.POST_HATCH)
	if not kept:
		leave(true)


# Looking at a visitor is the periscope's investigation, paid once per
# encounter; looking again shows them for nothing.
func _look_through_periscope() -> void:
	if door.call(&"can_go_to_door"):
		var visitor := Game.rules.visitor_at_door()
		if not Game.rules.investigated_this_encounter(visitor, PERISCOPE):
			Game.submit(Investigate.new(visitor, PERISCOPE))
		_looking_at_visitor = true
		_watched = visitor
		# Asked once: the carriage aims it at the visitor each time.
		_roof = carriage.call(&"visitor_periscope") as Camera3D
		_show_roof(true)
	else:
		stop.call(&"look_through_periscope")


# Looks through the roof's lens, or back from the player's own eyes.
func _show_roof(through_it: bool) -> void:
	(_roof if through_it else walker.eyes).make_current()
	eyepiece.visible = through_it


# The lens stays on the one it looked at while they go, but not on whoever
# knocks next: that one was never looked at, and the periscope's tells of the
# first would be drawn on a face they were never paid for (review of #88). Nor on
# the empty doorway of one already in (card #215).
func _still_watched() -> bool:
	var at_door := Game.rules.visitor_at_door()
	return door.call(&"shows_visitor") and not carriage.get_node(^"Portrait").get(&"gone_in") and (at_door == _watched or at_door == &"")


func _stop_looking_through_periscope() -> void:
	if _looking_at_visitor:
		_looking_at_visitor = false
		_watched = &""
		_show_roof(false)
	view.lower_periscope()


func _set_lantern_in_hand(in_hand: bool) -> void:
	carriage.set(&"lantern_in_hand", in_hand)
	door.set(&"lantern_in_hand", in_hand)
	stop.set(&"lantern_in_hand", in_hand)


# The lantern's search hangs it at the window: it leaves the hand then, and
# again each time the core hangs it back there after a visitor it was raised at.
func _on_state_changed() -> void:
	var hung := Game.rules != null and Game.rules.lantern_hangs_at_window()
	if hung and not _lantern_hung and lantern_in_hand():
		_set_lantern_in_hand(false)
	_lantern_hung = hung
