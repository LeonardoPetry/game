# The door (cards #34 and #45): shows who knocks and turns the choices into
# commands for the core. It only asks the core what the player perceives: who
# is at the door and how they bear the investigation, never the nature nor the
# price. The price of an action is never shown (decided by Matheus on 15/12):
# the player deduces it from the visitor's reaction, a line of its own at the
# top, over the door's picture and right of the dialogue's column, apart from
# what the visitor says (card #104: under the line, among the dialogue's
# options, it read as a loose line of talk).
# The investigations come from content, one button each, so a new one needs no
# change here (game/ui/investigation_button.gd).
# The talk at the door (card #89): Talk, or a click on the visitor, starts it,
# and the visitor says their greeting letter by letter, with their voice. A
# click (or Go on) completes the page at once, cutting the voice too, and moves
# to the next page; after the last one the options the core offers come under
# the line, one button each, and the opening shows up there like any other.
# Asking and waiting are those options with a visitor who talks, so their
# plaques leave the door; the "…" keeps the silence of waiting. A visitor with
# no talk is asked as before. The lantern, the gap and the periscope stay beside
# the talk, which waits on its options while they show.
# A knock shows no plaque (card #83, Matheus's design of 17/12): the player
# walks to the door and takes its post (card #88, game/carriage/posts.gd), and
# approach_changed raises the hand (game/carriage/carriage.gd). Only then the
# plaques come up: the choices on the right, the investigations on the left,
# and what the visitor says as a subtitle in the lower left, letter by letter,
# with the dialogue's options under it. Cancel or leave_post gets the player up
# from the door,
# and so does a door left with nobody at it; a click outside the plaques does
# not, since a player reading the line clicks on it (card #102). The
# plaques offer only the actions taken from the door: one with a post of its own
# (the periscope, InvestigationDef.post) is taken there, and raising the lantern
# is offered only to a player who carries it (decided by Leonardo on 18/12).
# Waiting (card #90, decided by Leonardo on 18/12) keeps the player quiet for
# WAIT_SECONDS with every plaque off, while the time runs and may bring a
# lightning; it is offered again after that, since each wait is another chance.
# The way back to the refuge is only on the map (decided by Leonardo on 19/12,
# card #103, docs/hud.md, section 3): at the door the moment is the visitor's.
# Walking, nothing of this screen holds the focus, or interact would press it
# instead of what the sight points at.
# The HUD of card #103 (docs/hud.md): the choices on the right, each with its
# key beside it (game/ui/key_cap.gd), the investigations in the upper left with
# theirs, the visitor's line and the talk's options as a list in a dark box in
# the lower left, the reaction at the top, and "[R] Levantar" in the lower
# right corner. A choice out of room says why under it ("Cabine cheia (2 de
# 2)"), never a price. Every choice has its own action, so a controller
# reaches it with no focus (door_climb on RT, door_ignore on LT): the choices
# answer in _shortcut_input (an axis never reaches it: the triggers come to
# _unhandled_input), and a trigger is one press however far it goes.
# Text is set as translation keys, which the controls translate on their own
# and again when the language changes.
# The full-screen root lets the mouse through to the world, but at the door the
# plaques' backdrop takes the cursor and its left click, which is interact too
# and would reach the world: there it is the click on the visitor, which talks
# (card #89). It only passes the mouse on, so a right click still reaches
# leave_post.
# The focus comes to the talk (Talk, Go on or its first option, else an
# investigation), never to a choice while one is offered: interact, Enter and
# the controller's A press the focused button, and the player who came to the
# door with interact presses it again to talk (card #102), which answered the
# door.
# While a scene plays out (the visitor going, the player's silence, the contest)
# the choices and the investigations leave the screen and only the visitor's
# line stays: shown off, they read as a frozen game (card #102).
# The visitor's portrait, with the tells seen on it, is drawn in the world by
# game/door/portrait.tscn (card #44), not here.
# Since card #94 every answer is a departure: the plaque keeps the visitor with
# what came of it (Portrait.farewell_key) and offers nothing until they are
# gone. Opening and letting climb are off while their place is full
# (RunRules.has_room); the core refuses them too.
# Holding the door against one who forces it starts the contest (card #94,
# game/door/hold_contest.gd): for hold_seconds the visitor pushes and says
# their line, the plaques leave the screen, and each press of door_hold,
# interact (the left click among them) or ui_accept counts. Leaving the door
# ends it with the presses so far; the core decides, but for the Apresentador
# getting the player up (card #160): he waits, the core refuses those presses, and
# the visitor is held again from the start. Only the visitor's line
# stays, and the key of door_hold, big and beating, in the middle.
# The choices keep right of the door's opening, where the face in the gap shows
# the tells: 131 px fit there, and "Espaço" beside a longer "Segurar a porta"
# covered half of the face (card #141). So that plaque says only "Segurar", its
# key is the drawn space bar, which leaves the pointing hand out of the opening
# too (card #144), and the reasons out of room fit one line.
# Left out on purpose: voice and sound, which carry the reaction in card #46.
# The fact list is a debug aid: hidden until F3 (debug_facts) shows it, and only
# in the editor's binary, so an exported build never reveals facts. Shown from
# the start it lay under the left plaques and cut their text (card #86).
extends Control

## The player went to the door, or left it.
signal approach_changed(at_door: bool)
## The contest of holding the door began, or ended: the cabin's door rattles.
signal contest_changed(pushed: bool)

## Seconds the plaque of the one beside takes no press after a turn: the second of a double
## one would turn back.
const TURN_GUARD_SECONDS := 0.4
const LOOK_GAP_KEY := "ui.door.look_gap"
const Portrait := preload("res://game/door/portrait.gd")
const HoldContest := preload("res://game/door/hold_contest.gd")
const LANTERN := &"investigation.lantern"
const WAIT := &"investigation.wait"
const RAIN_CLUE := &"tell.rain_does_not_wet"
const SENSATIONS := {
	VisitorVoice.MISPLACED: "ui.door.near_voice",
	VisitorVoice.DOUBLE: "ui.door.double_voice",
	VisitorVoice.SLIP: "ui.door.pitch_slips",
	RAIN_CLUE: "ui.door.dry_face",
}
## How long a wait keeps the player quiet at the door (card #90).
const WAIT_SECONDS := 4.0
## How long, once the options come, a press takes none (_reply_guard_left).
const REPLY_GUARD_SECONDS := 0.4
## How long the plaque shows a sigh the time brought (card #91).
const SIGH_SECONDS := 3.0
## Seconds per letter of what the visitor says: the portrait's pace, which a
## departure waits for (card #86).
const LETTER_TIME := Portrait.LETTER_TIME
const NOBODY_KEY := "ui.door.nobody"
const CABIN_FULL_KEY := "ui.door.cabin_full"
const STEP_FULL_KEY := "ui.door.step_full"
## The choices' own actions, each answering its button (_shortcut_input).
const CHOICE_ACTIONS: Array[StringName] = [&"door_open", &"door_climb", &"door_hold", &"door_ignore"]
const PUSH_BACK_KEY := "ui.door.push_back"
const MOOD_KEYS := {
	RunRules.MOOD_UNEASY: "ui.door.mood.uneasy",
	RunRules.MOOD_IMPATIENT: "ui.door.mood.impatient",
	RunRules.MOOD_AT_LIMIT: "ui.door.mood.at_limit",
}

# The visitor the screen shows: a choice answers this one, even if the door
# changed between the last refresh and the click.
var _shown_visitor := &""
var _investigation_buttons: Array[InvestigationButton] = []
# Seconds left of the departure of a visitor an action sent away (cards #74 and
# #86): the portrait still shows them, so the plaque keeps them with what they
# said as they went and offers no choice, or a quick key would answer whoever
# comes next before the player saw them.
var _departure_left := 0.0
# Seconds left of the answer a departing visitor says before the plaque says
# what became of them, and that text (card #113). Kept from the start of the
# departure: a run replaced in the middle no longer knows it.
var _answer_left := 0.0
var _farewell := ""
# Seconds left of the player's silence after waiting: the plaques stay off.
var _silence_left := 0.0
# The sighs of the visitor on screen already shown, and the seconds left of the
# last one (card #91): the core counts them, the screen shows each new one.
var _sighs_heard := 0
var _sigh_left := 0.0
# The player turned to talk with the visitor on screen (card #89): what the
# visitor says shows from then on. A screen matter, not the core's: the talk
# stands where the choices took it whether or not the player looks.
var _talking := false
# The page of the visitor's line on screen, and the line's pages and the turn of
# the talk it came with: a new turn brings a new line from its first page, but
# a silence that keeps the same line keeps the page.
var _page := 0
var _said_pages: Array[String] = []
var _turn := -1
# The day the screen followed the dialogue on: a visitor still knocking on the
# next day is in a new encounter (card #94), whose dialogue starts over.
var _dialogue_day := -1
# Seconds left in which a press takes no option, just after they come: the
# press that completed the line (or skipped its spelling) must not choose the
# option the focus moves to, which may cost patience (review of #89, the trap
# of card #102 again).
var _reply_guard_left := 0.0
var _at_door := false
var _spoken_text := ""
var _turned_at := -INF
var _letters: Tween
var _contest: HoldContest
# Who the contest is held against, and in which run: a run replaced during it
# takes no answer meant for the old one.
var _contest_visitor := &""
var _contest_rules: RunRules
# The choices' actions on a controller's trigger held past its dead zone: the
# trigger sends an event for each step of its travel, and only the first one is
# a press.
var _triggers_down := {}

## The player carries the lantern (game/carriage/posts.gd): only then it can be
## raised at the visitor.
var lantern_in_hand := false:
	set(value):
		lantern_in_hand = value
		if is_node_ready():
			_refresh()

@onready var _plaque: Control = %Plaque
@onready var _choices: Control = $Plaque/Choices
@onready var _inquiry: Control = $Plaque/Inquiry
@onready var _visitor_name: Label = %VisitorName
@onready var _greeting: Label = %Greeting
@onready var _sense: Label = %Sense
@onready var _offered_page: TextureRect = %OfferedPage
@onready var _voice: VisitorVoice = $Voice
@onready var _mood: Label = %Mood
@onready var _sore_point: Label = %SorePoint
@onready var _sigh: Label = %Sigh
@onready var _open: Button = %OpenButton
@onready var _climb: Button = %ClimbButton
@onready var _hold: Button = %HoldButton
@onready var _ignore: Button = %IgnoreButton
@onready var _beside: Button = %BesideButton
@onready var _open_full: Label = %OpenFull
@onready var _climb_full: Label = %ClimbFull
@onready var _investigations: Container = %Investigations
@onready var _rule: Control = %Rule
@onready var _replies: Container = %Replies
@onready var _talk_row: Control = %TalkRow
@onready var _talk: Button = %TalkButton
@onready var _talk_key: KeyCap = %TalkRow.get_node("Key")
@onready var _contest_box: Control = %Contest
@onready var _contest_key: KeyCap = %ContestKey
@onready var _leave: Control = %Leave
@onready var _facts: Label = %Facts


func _ready() -> void:
	set_process(false)
	# The key of interact stands by Talk only while Talk has the focus: interact
	# presses the focused button, which may be an investigation (review of #103).
	_talk.focus_entered.connect(_on_focus_changed)
	_talk.focus_exited.connect(_on_focus_changed)
	_contest = HoldContest.new()
	_contest.name = "HoldContest"
	_contest.finished.connect(_on_contest_finished)
	add_child(_contest)
	_open.pressed.connect(_answer.bind(OpenDoor))
	_climb.pressed.connect(_answer.bind(LetClimb))
	_hold.pressed.connect(_hold_door)
	_ignore.pressed.connect(_answer.bind(IgnoreVisitor))
	_beside.pressed.connect(_turn_to_the_other)
	_talk.pressed.connect(_advance)
	_make_investigation_buttons()
	_on_focus_changed()
	Game.state_changed.connect(_refresh)
	# Shown again when the map (#54) closes: the focus left with the map.
	visibility_changed.connect(_keep_focus)
	_facts.visible = false
	_plaque.gui_input.connect(_on_backdrop_input)
	add_child(PlaquePointer.new())
	_refresh()


## Whether someone is at the door to go to: a visitor going away is not.
func can_go_to_door() -> bool:
	return not _at_door and _shown_visitor != &"" and _departure_left <= 0.0


## Takes the player to the door, when someone is there to go to.
func go_to_door() -> void:
	if can_go_to_door():
		_set_at_door(true)


## Gets the player up from the door.
func leave_door() -> void:
	if _at_door:
		_set_at_door(false)


func _set_at_door(at_door: bool) -> void:
	_at_door = at_door
	if not at_door:
		_contest.stop()
	if at_door:
		# Spelled again at the door: on the bench nobody read it (review of
		# #83, finding 3).
		_spoken_text = ""
	approach_changed.emit(at_door)
	_refresh()
	# Outside _refresh, which waits while a visitor goes: the
	# plaques must leave with the player even then (review of #83, finding 5).
	_show_where()


func _show_where() -> void:
	_plaque.visible = _at_door
	var playing := _scene_playing()
	_choices.visible = not playing
	_inquiry.visible = not playing
	var contest := _contest.running()
	_contest_box.visible = contest
	_contest_key.beating = contest
	_leave.visible = not contest


# The visitor going, the player's silence or the contest: nothing to choose.
func _scene_playing() -> bool:
	return _departure_left > 0.0 or _silence_left > 0.0 or _contest.running()


# Before the plaques: in the contest a left click is a press, never a way up
# from the door. On the map (the door hidden) a press does not count.
func _input(event: InputEvent) -> void:
	if not _contest.running() or not is_visible_in_tree():
		return
	# interact (the left click among them) and ui_accept too: they are what
	# starts the contest through the focused Hold, and the player keeps pressing
	# the key they started with (review of #94).
	for action: StringName in [&"door_hold", &"interact", &"ui_accept"]:
		if event.is_action_pressed(action):
			_contest.press()
			get_viewport().set_input_as_handled()
			return


# Each choice has its own action, as a button's shortcut would. Keys and
# buttons come here, in the shortcuts' turn; Godot sends no axis to
# _shortcut_input, so the triggers come through _unhandled_input.
func _shortcut_input(event: InputEvent) -> void:
	if _answers_choice_key(event):
		get_viewport().set_input_as_handled()


# The choice this event presses, if any; a trigger counts once from its dead
# zone until it lets go (_trigger_pressed). Off with the plaques: at the hatch
# RT pulls the hook, and must never let anyone climb.
func _answers_choice_key(event: InputEvent) -> bool:
	if not _plaque.is_visible_in_tree():
		_triggers_down.clear()
		return false
	var buttons: Array[Button] = [_open, _climb, _hold, _ignore]
	for index: int in CHOICE_ACTIONS.size():
		var action := CHOICE_ACTIONS[index]
		if not event.is_action(action) or not _trigger_pressed(event, action):
			continue
		var button := buttons[index]
		if not button.disabled and button.is_visible_in_tree():
			button.pressed.emit()
		return true
	return false


# The reason a choice is out of room is put together here, so it is made again
# in the new language (docs/arquitetura.md, section 10).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _on_focus_changed() -> void:
	_talk_key.wanted = _talk.has_focus()


# Whether this event presses the action: a key or a button when it goes down;
# an axis once as it passes the dead zone, again only after it came back.
func _trigger_pressed(event: InputEvent, action: StringName) -> bool:
	if not event is InputEventJoypadMotion:
		return event.is_action_pressed(action)
	var down := event.is_action_pressed(action)
	var was_down: bool = _triggers_down.get(action, false)
	_triggers_down[action] = down
	return down and not was_down


# A trigger is followed also under the map, which hides the door: one let go
# there must not be taken as still held after it (review of #103).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and _answers_choice_key(event):
		get_viewport().set_input_as_handled()
		return
	if not is_visible_in_tree():
		return
	if _at_door and event.is_action_pressed(&"ui_cancel"):
		leave_door()
	elif OS.has_feature("editor") and event.is_action_pressed(&"debug_facts"):
		_facts.visible = not _facts.visible
		_facts.text = _fact_lines() if _facts.visible and Game.rules != null else ""
	elif not PlaqueInput.press_focused(self, event):
		return
	get_viewport().set_input_as_handled()


# Between the plaques the backdrop takes the left click (card #102: it got the
# player up): there the click is on the visitor, and it talks (card #89).
func _on_backdrop_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if click.pressed:
			_advance()


# The click on the visitor, and Talk or Go on: starts the talk, completes the
# page being spelled (its voice cut with it), or moves to the next page. After
# the last page it does nothing: the options answer.
func _advance() -> void:
	if not _has_dialogue() or _scene_playing():
		return
	if not _talking:
		_talking = true
		_refresh()
	elif _letters != null and _letters.is_running():
		_letters.kill()
		_greeting.visible_ratio = 1.0
		_voice.hush()
		_show_dialogue()
		_keep_focus()
	elif _page < _said_pages.size() - 1:
		_page += 1
		_refresh()


# Whether the visitor on screen talks (card #89): with no talk they are asked
# with the plaques, as before.
func _has_dialogue() -> bool:
	var def := Game.content.visitor(_shown_visitor) if Game.rules != null and _shown_visitor != &"" else null
	return def != null and def.greeting != null


# Made once, from the catalog the game started with: the actions taken from the
# door, where the encounter is.
func _make_investigation_buttons() -> void:
	if Game.content == null:
		return
	for action: InvestigationDef in Game.content.investigations():
		if action.post != &"":
			continue
		var button := InvestigationButton.make(action)
		button.pressed.connect(_investigate.bind(action.id))
		_investigations.add_child(InvestigationButton.row(button))
		_investigation_buttons.append(button)


# One who forces the door is held through the contest; anyone else at once.
func _hold_door() -> void:
	if Game.rules == null or _shown_visitor == &"" or _contest.running():
		return
	if Game.rules.presses_to_hold(_shown_visitor) <= 0:
		Game.submit(HoldDoor.new(_shown_visitor))
		return
	_contest_visitor = _shown_visitor
	_contest_rules = Game.rules
	_contest.start(Game.content.balance().hold_seconds)
	contest_changed.emit(true)
	_refresh()


func _on_contest_finished(presses: int) -> void:
	var visitor := _contest_visitor
	_contest_visitor = &""
	contest_changed.emit(false)
	if Game.rules != null and Game.rules == _contest_rules and visitor != &"":
		Game.submit(HoldDoor.new(visitor, presses))
	_contest_rules = null
	# Whoever presses fast passes the end unaware, with no meter: the visitor's
	# departure (at least Portrait.ANSWER_SECONDS) keeps the plaques away, so a
	# late press takes no choice.
	_refresh()


func _answer(command_type: GDScript) -> void:
	if Game.rules != null and _shown_visitor != &"":
		Game.submit(command_type.new(_shown_visitor) as Command)


# The other of two who knock together (card #196).
func _turn_to_the_other() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if Game.rules == null or _scene_playing() or now - _turned_at < TURN_GUARD_SECONDS:
		return
	_turned_at = now
	# The focus goes to the talk, or the next press of interact would turn back.
	_beside.release_focus()
	Game.submit(TurnTo.new(Game.rules.visitor_beside()))


# An action already taken this encounter is not offered again: a second press
# would pay patience for nothing new the player can see.
func _investigate(action_id: StringName) -> void:
	if Game.rules == null or _shown_visitor == &"":
		return
	if action_id == WAIT:
		_submit_quietly(Investigate.new(_shown_visitor, action_id))
	elif not _showing(action_id):
		Game.submit(Investigate.new(_shown_visitor, action_id))


# An option of the dialogue: the "…" is the silence of waiting, as its plaque
# was. A press while the options have just come takes none (_reply_guard_left).
func _choose(choice_id: StringName) -> void:
	var option := Game.content.choice(choice_id) if Game.rules != null else null
	if option == null or _shown_visitor == &"" or _reply_guard_left > 0.0:
		return
	if StringName(option.effect) == ChoiceDef.WAIT:
		_submit_quietly(Choose.new(_shown_visitor, choice_id))
	else:
		Game.submit(Choose.new(_shown_visitor, choice_id))


# The silence starts before the command, so the one repaint the core's answer
# brings shows it, instead of the plaques and options of the new turn being made
# and taken away in the same frame (review of #89).
func _submit_quietly(command: Command) -> void:
	_silence_left = WAIT_SECONDS
	if Game.submit(command):
		set_process(true)
	else:
		_silence_left = 0.0


# What the talk shows under the visitor's line: Talk before it starts, Go on
# while a page is being spelled or another page follows, and the options the
# core offers once the last page is read. Nothing while a scene plays out, or
# a choice would answer a visitor going, or spend patience mid-contest (review
# of #94). The option buttons are made again when the offer changes; the old
# ones stay children until they are freed at the end of the frame, since the
# one pressed is still sending its signal, and _live_replies skips them.
func _show_dialogue() -> void:
	var talks := _has_dialogue() and not _scene_playing()
	var spelling := _letters != null and _letters.is_running()
	var read := talks and _talking and not _said_pages.is_empty() and _page >= _said_pages.size() - 1 and not spelling
	var offered := Game.rules.choices_offered(_shown_visitor) if read else ([] as Array[StringName])
	_talk.visible = talks and (not _talking or (not _said_pages.is_empty() and not read))
	_talk.disabled = not _talk.visible
	_talk.text = "ui.door.go_on" if _talking else "ui.door.talk"
	_talk_row.visible = _talk.visible
	_replies.visible = not offered.is_empty()
	_rule.visible = _talk.visible or _replies.visible
	var shown: Array[StringName] = []
	for button: Button in _live_replies():
		shown.append(button.get_meta(&"choice"))
	if shown == offered:
		return
	for button: Button in _live_replies():
		button.queue_free()
	if not offered.is_empty():
		_reply_guard_left = REPLY_GUARD_SECONDS
		set_process(true)
	for choice_id: StringName in offered:
		var button := Button.new()
		button.name = String(choice_id).replace(".", "_")
		button.text = Game.content.choice(choice_id).text_key
		button.set_meta(&"choice", choice_id)
		button.theme_type_variation = &"TalkOption"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_choose.bind(choice_id))
		_replies.add_child(button)


func _live_replies() -> Array[Button]:
	var live: Array[Button] = []
	for child: Node in _replies.get_children():
		if not child.is_queued_for_deletion():
			live.append(child as Button)
	return live


# The page spelled to its end: the options come.
func _on_spelled() -> void:
	_show_dialogue()
	_keep_focus()


func _showing(action_id: StringName) -> bool:
	return Game.rules.investigated_this_encounter(_shown_visitor, action_id)


## Whether a visitor is on the screen, also while they go.
func shows_visitor() -> bool:
	return _shown_visitor != &""


func _process(delta: float) -> void:
	if _silence_left > 0.0:
		_silence_left -= delta
		if _silence_left <= 0.0:
			_refresh()
	if _answer_left > 0.0:
		_answer_left -= delta
		if _answer_left <= 0.0:
			_say(_farewell)
	if _departure_left > 0.0:
		_departure_left -= delta
		if _departure_left <= 0.0:
			_shown_visitor = &""
			_refresh()
	if _sigh_left > 0.0:
		_sigh_left -= delta
		_sigh.visible = _sigh_left > 0.0
	_reply_guard_left = maxf(0.0, _reply_guard_left - delta)
	if _silence_left <= 0.0 and _departure_left <= 0.0 and _sigh_left <= 0.0 and _reply_guard_left <= 0.0:
		set_process(false)


func _refresh() -> void:
	# Whoever speaks falls silent, and their line is said again when the player is
	# back at the door.
	if Game.rules != null and Game.rules.ringmaster_waits():
		_voice.hush()
	if _departure_left > 0.0:
		return
	if _contest.running() and (Game.rules != _contest_rules or Game.rules.visitor_at_door() != _contest_visitor):
		# The time goes on in the contest: patience run out, or another run, took
		# the visitor away. Nobody is left to hold, so nothing is submitted; the
		# contest's end refreshes the door (review of #94).
		_contest_visitor = &""
		_contest_rules = null
		_contest.stop()
		return
	var has_run := Game.rules != null
	var at_door := Game.rules.visitor_at_door() if has_run else &""
	if at_door != _shown_visitor and Portrait.departure_seconds(Game.rules, _shown_visitor) > 0.0:
		_wait_for_the_departure()
		return
	if at_door != _shown_visitor:
		# Turned to the other of two (card #196), the first one's line is cut.
		_voice.hush()
		if _letters != null:
			_letters.kill()
		_spoken_text = ""
		_talking = false
		_page = 0
		_said_pages = []
		_turn = -1
		_silence_left = 0.0
		# Sighs from another day or before the player came are not news.
		_sighs_heard = Game.rules.visitor_sighs(at_door) if has_run else 0
		_sigh_left = 0.0
	_shown_visitor = at_door
	var def: VisitorDef = Game.content.visitor(_shown_visitor) if _shown_visitor != &"" else null
	if def == null and _at_door:
		_set_at_door(false)
		return
	_visitor_name.text = def.name_key if def != null else NOBODY_KEY
	_follow_dialogue(def)
	_say(def.held_line_key if _contest.running() and def != null else _spoken(def))
	var mood := Game.rules.visitor_mood(_shown_visitor) if def != null else &""
	_mood.text = MOOD_KEYS.get(mood, "")
	_mood.visible = _mood.text != ""
	_sore_point.visible = def != null and Game.rules.last_action_hit_sore_point(_shown_visitor)
	_show_sighs(def)
	for button: Button in [_open, _climb, _hold, _ignore]:
		button.disabled = def == null
	_show_room(_open, _open_full, VisitorInstance.INSIDE, CABIN_FULL_KEY, def != null)
	_show_room(_climb, _climb_full, VisitorInstance.ON_STEP, STEP_FULL_KEY, def != null)
	for button: InvestigationButton in _investigation_buttons:
		# Not offered off: a lantern the player does not carry is no choice at all.
		button.visible = (button.action_id != LANTERN or lantern_in_hand) and not _by_choice(button.action_id)
		button.get_parent().visible = button.visible
		button.disabled = def == null or not _offers(button.action_id)
		if button.action_id == RunRules.DOOR_GAP:
			# Opened for the other of the two (card #196), it is ajar already.
			var ajar := def != null and Game.rules.investigated_this_encounter(Game.rules.visitor_beside(), button.action_id)
			button.text = LOOK_GAP_KEY if ajar else button.name_key
		# What was already done goes (rule 2 of docs/hud.md), but keeps its place:
		# moved up under the cursor, the next one would take a double click and
		# cost patience (card #144). Waiting is never done with: it stays.
		var done := def != null and button.action_id != WAIT and _showing(button.action_id)
		(button.get_parent() as Control).modulate.a = 0.0 if done else 1.0
		button.focus_mode = FOCUS_NONE if done else FOCUS_ALL
	var beside := Game.content.visitor(Game.rules.visitor_beside()) if def != null and Game.rules.visitor_beside() != &"" else null
	_beside.get_parent().visible = beside != null
	_beside.disabled = beside == null
	_beside.text = tr("ui.door.beside").format({"name": tr(beside.name_key)}) if beside != null else ""
	_show_dialogue()
	if _contest.running() and def != null:
		_mood.text = PUSH_BACK_KEY
		_mood.visible = true
		_sore_point.visible = false
	if _silence_left > 0.0 or _contest.running():
		for button: Button in [_open, _climb, _hold, _ignore]:
			button.disabled = true
		for button: InvestigationButton in _investigation_buttons:
			button.disabled = true
	_show_where()
	_keep_focus()
	_facts.text = _fact_lines() if has_run and _facts.visible else ""


# A sigh shows each time the core counts a new one, never a number.
func _show_sighs(def: VisitorDef) -> void:
	var sighs := Game.rules.visitor_sighs(_shown_visitor) if def != null else 0
	if sighs > _sighs_heard:
		_sigh_left = SIGH_SECONDS
		set_process(true)
	_sighs_heard = sighs
	_sigh.visible = def != null and _sigh_left > 0.0


# A new line is spelled out letter by letter, as it is heard through the door,
# and the visitor's voice murmurs for as long (cards #46 and #111); the same line
# is not spelled again on each refresh. Spelled again at the door, it is heard
# again: the voice lasts what the letters do, so the two never part.
func _say(text: String) -> void:
	_offered_page.visible = Game.rules != null and Game.rules.offered_prop(_shown_visitor) != null and Game.rules.investigated_this_encounter(_shown_visitor, RunRules.DOOR_GAP)
	var seen: Array[StringName] = []
	if Game.rules != null and _shown_visitor != &"":
		seen = Game.rules.seen_tells(_shown_visitor)
		# The log spans days. A returning face can be dry for good reason.
		if Game.rules.state.weather == RunState.WEATHER_DRY:
			seen.erase(RAIN_CLUE)
	var details := PackedStringArray()
	for clue: StringName in SENSATIONS:
		if seen.has(clue):
			details.append(tr(SENSATIONS[clue]))
	_sense.text = " ".join(details)
	_sense.visible = not details.is_empty()
	_greeting.text = text
	if text == _spoken_text:
		return
	_spoken_text = text
	if _letters != null:
		_letters.kill()
	_greeting.visible_ratio = 0.0
	_letters = create_tween()
	_letters.tween_property(_greeting, ^"visible_ratio", 1.0, LETTER_TIME * tr(text).length())
	_letters.finished.connect(_on_spelled)
	var def := Game.content.visitor(_shown_visitor) if _shown_visitor != &"" and text != "" else null
	_voice.say(tr(text), def.voice if def != null else null, LETTER_TIME, seen)


# Follows the core's dialogue (the lesson of #88: the screen reconciles with the
# state, not with the presses it saw). A new encounter of the same visitor (the
# next day, card #94, or a turn count that went back) starts the screen's talk
# over, unspoken. A new turn brings a new line from its first page, spelled even
# if its text is the one on screen; a silence with no line of its own keeps the
# line and its page (ChoiceDef.WAIT).
func _follow_dialogue(def: VisitorDef) -> void:
	if def == null or def.greeting == null:
		return
	var turn := Game.rules.dialogue_turn(_shown_visitor)
	if Game.rules.state.day != _dialogue_day or turn < _turn:
		_dialogue_day = Game.rules.state.day
		_talking = false
		_page = 0
		_turn = -1
	if turn != _turn:
		var kept := _turn >= 0 and turn == _turn + 1 and Game.rules.last_choice_kept_the_line(_shown_visitor)
		if not kept:
			_page = 0
			_spoken_text = ""
		_turn = turn
	_said_pages = Game.rules.line_pages(_shown_visitor)


# The page of the visitor's line on screen, once the player turned to talk.
# Nothing before the talk, once it ended, and from a visitor with no dialogue.
func _spoken(def: VisitorDef) -> String:
	if def == null or def.greeting == null or not _talking or _said_pages.is_empty():
		return ""
	return _said_pages[mini(_page, _said_pages.size() - 1)]


# The lantern is offered only to a player who carries it (card #88), and waiting
# always (card #90); any other action while it is not already showing this
# encounter. What the dialogue takes is its options, never a plaque.
func _offers(action_id: StringName) -> bool:
	if (action_id == LANTERN and not lantern_in_hand) or _by_choice(action_id):
		return false
	if action_id == WAIT:
		return true
	return not _showing(action_id)


# Whether this action is taken through the dialogue with the visitor on screen,
# as the core says it (RunRules.taken_in_dialogue): waiting comes back as a
# plaque once the dialogue has nothing left to offer.
func _by_choice(action_id: StringName) -> bool:
	return Game.rules != null and _shown_visitor != &"" and Game.rules.taken_in_dialogue(_shown_visitor, action_id)


# The encounter's queries stop at the door, so what the visitor said as they
# went, and whether it hit the sore point, come from the action that sent them.
# Their answer to it is read first, then what became of them (card #113): the
# answer alone left the player not knowing whether they left or got in.
func _wait_for_the_departure() -> void:
	_departure_left = Portrait.departure_seconds(Game.rules, _shown_visitor)
	set_process(true)
	_answer_left = Portrait.answer_seconds(Game.rules, _shown_visitor)
	_farewell = Portrait.farewell_key(Game.rules, _shown_visitor)
	var parting := Portrait.parting_text(Game.rules, _shown_visitor)
	_say(parting if parting != "" else _farewell)
	_mood.visible = false
	_sigh_left = 0.0
	_sigh.visible = false
	var def := Game.content.visitor(_shown_visitor)
	_sore_point.visible = def != null and def.sore_point != null and Game.rules.action_that_sent_away(_shown_visitor) == def.sore_point.id
	_show_dialogue()
	for button: Button in [_open, _climb, _hold, _ignore]:
		button.disabled = true
	for button: InvestigationButton in _investigation_buttons:
		button.disabled = true
	_show_where()


# A choice with no room left is off and says why, under it: how many travel
# there and how many fit (rule 2 of docs/hud.md). The core refuses it too.
func _show_room(button: Button, why: Label, place: StringName, key: String, someone: bool) -> void:
	var full := someone and not Game.rules.has_room(place)
	button.disabled = button.disabled or full
	why.visible = full
	if full:
		why.text = tr(key).format({"taken": Game.rules.travellers(place).size(), "room": Game.rules.room(place)})


# A controller moves between buttons through focus, so one enabled button
# always holds it; a disabled one would leave the controller stuck.
func _keep_focus() -> void:
	if not is_visible_in_tree():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	# Walking, interact goes to what the sight points at (card #88).
	if not _at_door:
		if focused != null and is_ancestor_of(focused):
			focused.release_focus()
		return
	# An option button made stale by a new offer is freed at the end of the
	# frame, taking the focus with it (review of #79); Talk hides once the talk
	# starts.
	if focused is Button and is_ancestor_of(focused) and not (focused as Button).disabled and focused.is_visible_in_tree() and not focused.is_queued_for_deletion():
		return
	_focus_choice.call_deferred(_first_offer().get_instance_id())


# The talk first (Talk, Go on, then its first option), then any investigation
# the player can take, and a choice only when none is: the focused button is
# what interact presses (card #102), and the talk is what a player pressing on
# came for. Open is off while the carriage is full (card #94), and a disabled
# button would leave a controller with none.
func _first_offer() -> Button:
	if _talk.visible and not _talk.disabled:
		return _talk
	var replies := _live_replies()
	if _replies.visible and not replies.is_empty():
		return _first_reply(replies)
	for button: InvestigationButton in _investigation_buttons:
		if button.visible and not button.disabled:
			return button
	for choice: Button in [_open, _climb, _hold, _ignore]:
		if not choice.disabled:
			return choice
	return _open


# The option the focus comes to: the first line to say, else the "…", never one
# that decides (giving oil sends the visitor away, ending closes the dialogue),
# as the focus never comes to a decision (card #102; review of #89).
func _first_reply(replies: Array[Button]) -> Button:
	for effect: StringName in [ChoiceDef.SAY, ChoiceDef.WAIT]:
		for button: Button in replies:
			var option := Game.content.choice(button.get_meta(&"choice"))
			if option != null and StringName(option.effect) == effect:
				return button
	return replies[0]


# Deferred, and only then checked: the door's own visibility_changed comes
# before its children learn they are shown again, so a button still reads as
# hidden when the map closes. Passed by id: an option button chosen for
# the focus may be freed before the call comes, when the dialogue's offer
# changes again in the same frame (review of #89).
func _focus_choice(choice_id: int) -> void:
	var choice := instance_from_id(choice_id) as Button
	if choice != null and not choice.is_queued_for_deletion() and not choice.disabled and choice.is_visible_in_tree():
		choice.grab_focus()


func _fact_lines() -> String:
	var lines := PackedStringArray()
	for fact: Fact in Game.rules.state.facts.entries():
		lines.append("%d %s %s" % [fact.day, fact.type, fact.args])
	return "\n".join(lines)
