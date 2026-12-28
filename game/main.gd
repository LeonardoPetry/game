# Root of the game (docs/arquitetura.md, sections 7 and 9): holds the world
# SubViewport and the interface layer. It keeps the window title in the player's
# language, since config/name is the project name and is not translated, and
# starts a run when Game has none (the start screen hands over the one that was
# kept, card #227; opened straight, there never is one). Switching stages
# belongs to the flow controller (section 7), which takes this over in its card.
# Until the refuge tells them, the run starts with every rumor of every
# region heard, so the map (#54) has its notes. While the map is open it covers
# the door and the view, so both rest under it: the door is hidden, which also
# turns off its shortcuts (Space would hold the door, F open it, unseen), and
# the cabin's posts and the player on foot stop reading the mouse and the keys
# (review of #54; card #88). The stop's plaque (#55) is hidden with the door,
# and lowers its periscope. While the Apresentador waits to be pointed at someone,
# and through the scene of who goes (card #160, game/ui/point_out.gd), they rest
# the same way. The overlays to come (hold, journal) share this rule when the flow
# controller takes it.
# When the run ends, the morning's page (card #50, game/refuge/morning.gd) covers
# all of it and asks for the next one, which starts these scenes over, or for the
# start screen, where the pause leaves to as well.
# The door's screen raises and lowers the cabin's hand (card #83); the posts
# (card #88, game/carriage/posts.gd) take the player to the door.
extends Node

const TITLE_KEY := "ui.game.title"
const START_SCENE := "res://game/flow/start.tscn"

@onready var _hold := CenterContainer.new()
@onready var _meal := HungerScreen.new()


@onready var _map: Control = $Interface/Map
@onready var _departure: Departure = $Interface/Departure
@onready var _door: Control = $Interface/Door
@onready var _stop: Control = $Interface/Stop
@onready var _point_out: PointOutScreen = $Interface/PointOut
@onready var _carriage: Node = $WorldView/World/Carriage
@onready var _posts: CabinPosts = $Posts


func _ready() -> void:
	var sheet := MapSheet.new()
	sheet.name = "MapSheet"
	_posts.walker.eyes.add_child(sheet)
	_map.set(&"sheet", sheet)
	_map.visibility_changed.connect(_on_map_toggled)
	_point_out.holding_changed.connect(_on_holding_changed)
	$Interface.add_child(_meal)
	_meal.visibility_changed.connect(_cover)
	_departure.visibility_changed.connect(_on_departure_toggled)
	_departure.hunger_warning.connect(_meal.warn)
	_departure.graft_offered.connect(_meal.offer_grafts)
	# The graft was the last thing between the player and the road.
	_meal.grafted.connect(_departure.ask)
	_posts.set_out_asked.connect(_departure.ask)
	_posts.map_taken.connect(_map.show)
	_posts.held_by_the_piece.connect(($Interface/JourneyCaption as JourneyCaption).tell_held)
	_posts.held_by_the_show.connect(($Interface/JourneyCaption as JourneyCaption).tell_show_holds)
	_hold.name = "Cargo"
	_hold.hide()
	$Interface.add_child(_hold)
	_hold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Game.state_changed.connect(_refresh_hold, CONNECT_DEFERRED)
	_refresh_hold()
	_door.approach_changed.connect(_carriage.approach_door)
	_door.contest_changed.connect(_carriage.push_against_door)
	var scares := _carriage.get_node(^"Scares") as Scares
	scares.tapped.connect(($Interface/JourneyCaption as JourneyCaption).tell_taps)
	scares.reached_in.connect(($Interface/JourneyCaption as JourneyCaption).tell_arm)
	scares.walked_above.connect(($Interface/JourneyCaption as JourneyCaption).tell_roof)
	scares.hatch_forced.connect(($Interface/JourneyCaption as JourneyCaption).tell_hatch)
	scares.called.connect(($Interface/JourneyCaption as JourneyCaption).tell_call)
	_posts.rope_pulled.connect(_carriage.hear_rope)
	($Interface/StuckHelp as StuckHelp).nudged.connect(_on_nudged)
	_update_title()
	($CurtainCall as CurtainCall).playing_changed.connect(_cover)
	($Morning as MorningScreen).again.connect(_on_another_run)
	($Morning as MorningScreen).leave_asked.connect(_on_leave_asked.bind(($Morning as MorningScreen).tell_not_erased))
	($Pause as PauseScreen).leave_asked.connect(_on_leave_asked.bind(($Pause as PauseScreen).tell_not_kept))
	($RunKeeper as RunKeeper).not_closed.connect(_on_not_closed)
	($Pause as PauseScreen).visibility_changed.connect(_on_pause_toggled)
	var kept := Game.rules != null
	if not kept:
		_start_run()
	# The proof tools/exportar.sh asks for: this scene opened, and on which run.
	if OS.get_cmdline_user_args().has(StartScreen.STRAIGHT_IN):
		print("run open: %s, seed %d, time %d" % ["kept" if kept else "new", Game.rules.state.run_seed, Game.rules.state.time_of_day])
	# A run gone on with may open on a question already up, from before anything here
	# listened to it.
	_cover()
	if _is_new_run():
		_carriage.first_light.begin()


func _start_run() -> void:
	Game.start_run(Game.new_seed())
	for region: RegionDef in Game.content.regions():
		for rumor: RumorDef in Game.content.rumors_of(region.id):
			Game.submit(HearRumor.new(rumor.id))


# The scenes start over with the run, so nothing they remember of the last one
# (where the player stands, what the fire told) leaks into it. The tests hold
# this scene inside another, which must not be the one to reload.
func _on_another_run() -> void:
	_start_run()
	if get_tree().current_scene == self:
		get_tree().reload_current_scene()


# With the run kept, or erased if it ended. If it could not be, the screen that asked
# says so first, and leaves only when asked again with that written on it. Game holds
# the run until the start screen takes the next: the scenes here still read it in this
# frame.
func _on_leave_asked(anyway: bool, tell: Callable) -> void:
	if ($RunKeeper as RunKeeper).write() != OK and not anyway:
		tell.call()
		return
	if get_tree().current_scene == self:
		get_tree().paused = false
		get_tree().change_scene_to_file(START_SCENE)


# The window's X, with the disk refusing the run: the screen that has the player says it.
func _on_not_closed() -> void:
	if ($Morning as MorningScreen).visible:
		($Morning as MorningScreen).tell_not_erased()
		return
	var pause := $Pause as PauseScreen
	if not pause.visible:
		pause.open()
	pause.tell_not_kept()


func _on_pause_toggled() -> void:
	if not ($Pause as PauseScreen).visible:
		($RunKeeper as RunKeeper).play_on()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		_update_title()


# Nothing happened yet but the rumors it starts with (_start_run).
func _is_new_run() -> bool:
	return Game.rules.state.region == &"" and Game.rules.state.facts.entries().all(func(fact: Fact) -> bool: return fact.type == FactTypes.RUMOR_HEARD)


# The first two steps of the help are the carriage's; a voice with no words is written too.
func _on_nudged(goal: StringName, step: int) -> void:
	_carriage.nudge(goal, step)
	if goal == StuckHelp.ANSWER and step == 2:
		($Interface/JourneyCaption as JourneyCaption).tell_call()


func _on_map_toggled() -> void:
	_cover()
	_posts.carriage.set(&"hands_on_map", _map.visible)
	(_posts.carriage.get_node(^"Cabin/MapOnNail") as MapOnNail).taken = _map.visible
	($Interface/JourneyCaption as JourneyCaption).step_aside(_map.visible)


func _on_departure_toggled() -> void:
	_cover()
	($Interface/JourneyCaption as JourneyCaption).step_aside(_departure.visible)


func _on_holding_changed() -> void:
	_posts.carriage.set(&"held", _point_out.holding() or _hold.visible)
	_cover()


func _cover() -> void:
	var covered := _map.visible or _departure.visible or _point_out.holding() or _hold.visible or _meal.visible or ($CurtainCall as CurtainCall).playing()
	_door.visible = not covered
	_stop.visible = not covered
	_posts.covered = covered
	(_carriage.get_node(^"Cabin/Mouth") as HungryMouth).asking = _meal.visible


# Wait until the hook has finished submitting its command before covering it.
func _refresh_hold() -> void:
	var pending := Game.rules != null and not Game.rules.state.incoming.is_empty()
	if not pending and not _hold.visible:
		return
	for child: Node in _hold.get_children():
		_hold.remove_child(child)
		child.queue_free()
	_hold.visible = pending
	_on_holding_changed()
	if not pending:
		return
	_map.hide()
	var panel := PanelContainer.new()
	_hold.add_child(panel)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var title := Label.new()
	title.text = "cargo.full"
	rows.add_child(title)
	var state := Game.rules.state
	for slot: int in range(-1, state.cargo.size()):
		var item: Dictionary = state.incoming if slot == -1 else state.cargo[slot]
		var found := Game.content.find(StringName(item["find"]))
		var label := tr(found.cargo_name_key) if found != null else String(item["find"])
		var button := Button.new()
		button.text = tr("cargo.leave" if slot == -1 else "cargo.replace") % label
		button.pressed.connect(_drop_cargo.bind(slot))
		rows.add_child(button)
		if slot == -1:
			button.grab_focus()


func _drop_cargo(slot: int) -> void:
	Game.submit(DropCargo.new(slot))


func _unhandled_input(event: InputEvent) -> void:
	if _hold.visible and not event.is_action(&"pause"):
		PlaqueInput.press_focused(_hold, event)
		get_viewport().set_input_as_handled()


func _update_title() -> void:
	get_window().title = tr(TITLE_KEY)
