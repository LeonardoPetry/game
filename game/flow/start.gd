# The screen the game opens on (card #227; docs/run.md, section 9): go on with the
# run that was kept, begin another, the volume, the whole screen and leaving. It is
# what someone from outside needs to play without help, and not the title screen,
# which stays frozen until the playtest: the name is plain text.
#
# It comes before the run and is no stage of it, so it switches none (section 7):
# it hands the run to Game, or leaves it without one for Main to begin, and opens
# game/main.tscn. It is also what turns the keeping on, of the options and of the
# run (Options.keep, RunKeeper.keep): Main opened straight, as the tests and the
# capture tools do, plays as always and writes nothing.
#
# Beginning another run over one that was kept asks first, with the focus on no.
# So does one over a file that cannot be read, and the screen says so: a damaged
# save is never replaced without the player knowing (core/save/run_save.gd).
# Two games open would write over each other's run, so only the first one plays
# (game/flow/one_game.gd): the other says so, and plays once the first is closed.
# Left out on purpose: the music's volume and the tremble, which are in the pause;
# a list of saves; the credits, which go beside the executable
# (tools/exportar.sh).
class_name StartScreen
extends Control

const MAIN_SCENE := "res://game/main.tscn"
const TITLE_KEY := "ui.game.title"
## The picture behind, when there is one (card #169): 480×270, drawn on the grid, with its
## left half dark for the menu, which stands there and leaves the carriage in sight.
const BACKGROUND := "res://assets/graphics/ui/start.png"

## After "--" on the command line: straight into the run, the kept one if there is
## one. An exported game takes no scene by name, and tools/exportar.sh must see that
## what it built opens the whole game.
const STRAIGHT_IN := "--jogar"

@export var options_path := Options.PATH
@export var save_path := RunSave.PATH

var _kept: RunState
var _leaving := false

@onready var _window: GameWindow = $GameWindow
@onready var _background: TextureRect = %Background
@onready var _menu: Control = %Menu
@onready var _continue: Button = %ContinueButton
@onready var _new: Button = %NewButton
@onready var _options: OptionRows = %Options
@onready var _quit: Button = %QuitButton
@onready var _unreadable: Label = %Unreadable
@onready var _already_open: Label = %AlreadyOpen
@onready var _confirm: Control = %Confirm
@onready var _yes: Button = %YesButton
@onready var _no: Button = %NoButton
@onready var _loading: Label = %Loading


func _ready() -> void:
	Options.keep(options_path)
	_look_again()
	_window.settle()
	_options.window = _window
	_options.refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ResourceLoader.exists(BACKGROUND):
		_background.texture = load(BACKGROUND)
	_continue.pressed.connect(_go_on)
	_new.pressed.connect(_ask_for_another)
	_quit.pressed.connect(_on_quit)
	_yes.pressed.connect(_begin)
	_no.pressed.connect(_back_to_menu)
	add_child(PlaquePointer.new())
	_back_to_menu()
	_update_title()
	if OS.get_cmdline_user_args().has(STRAIGHT_IN):
		(_continue if _continue.visible else _new).pressed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		_update_title()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if _confirm.visible and event.is_action_pressed(&"ui_cancel"):
		_back_to_menu()
		get_viewport().set_input_as_handled()
	else:
		PlaqueInput.press_focused(self, event)


# What is there to go on with now, and whether this is the game that writes it. Asked
# again at each press that would play: another window may have played, or closed,
# since this screen opened. Only that game writes, the options too.
func _look_again() -> bool:
	var ours := OneGame.take(save_path)
	Options.path = options_path if ours else ""
	RunKeeper.keep(save_path if ours else "")
	var state := RunSave.read(save_path)
	_unreadable.visible = ours and state == null and RunSave.exists(save_path)
	_kept = state if state != null and not _is_over(state) else null
	if ours and state != null and _kept == null:
		RunSave.erase(save_path)
	_already_open.visible = not ours
	_continue.visible = _kept != null
	return ours


# One that ended is not one to go on with: a game closed by force on its last page
# may have left it, or the disk refused to erase it and the file still has it alive.
func _is_over(state: RunState) -> bool:
	var last := Game.rules
	if last != null and last.run_ended() and last.state.run_seed == state.run_seed:
		return true
	return RunRules.new(Game.content, state).run_ended()


func _go_on() -> void:
	var ours := _look_again()
	if _kept == null:
		# This plaque is gone, and the focus with it.
		_back_to_menu()
	if not ours or _kept == null:
		return
	Game.take_run(_kept)
	_open_main()


func _ask_for_another() -> void:
	if not _look_again():
		return
	if _kept == null and not _unreadable.visible:
		_begin()
		return
	_menu.hide()
	_confirm.show()
	_no.grab_focus()


func _begin() -> void:
	Game.leave_run()
	_open_main()


func _back_to_menu() -> void:
	_confirm.hide()
	_menu.show()
	if _continue.visible:
		_continue.grab_focus()
	else:
		_new.grab_focus()


# The scenes take a moment to load, and the screen says so before it stops.
func _open_main() -> void:
	if _leaving:
		return
	_leaving = true
	_menu.hide()
	_confirm.hide()
	_loading.show()
	await get_tree().process_frame
	await get_tree().process_frame
	_change_scene()


# Apart, for the tests, which must not lose the scene they run in.
func _change_scene() -> void:
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(MAIN_SCENE)


func _on_quit() -> void:
	_options.write()
	get_tree().quit()


func _update_title() -> void:
	get_window().title = tr(TITLE_KEY)
