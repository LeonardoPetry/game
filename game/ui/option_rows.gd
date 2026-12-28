# The options' rows, the same on the pause and on the start screen (card #227):
# in three columns, the name, what changes it and what it is at, so every slider
# and every plaque stands under the other.
#
# The volume slider is the Master bus (docs/arquitetura.md, section 12), from
# silence to twice the mix: Matheus wanted to turn it up as well as down (card
# #38). The music has its own (card #186), and the tremble of the sight can be
# turned off, for it can make some people sick (card #187). The whole screen says
# its key beside it, for there is no controller's button for it.
#
# What moves here is heard and seen at once, and written to the player's file
# (game/ui/options.gd) a moment after the last change, or as the rows leave: a
# slider that runs from end to end is forty changes. What the disk refuses, the F11
# too (game/ui/game_window.gd), is tried again from here, which every scene has.
# Left out on purpose: a slider for the other buses.
class_name OptionRows
extends GridContainer

const WRITE_AFTER := 0.4
## Seconds between two tries of what the disk refused.
const TRY_AGAIN_AFTER := 5.0
## The name of the row with the focus, in the lighter tone of the talk's options:
## a slider has no pointing hand (game/ui/plaque_pointer.gd).
const LIT := Color("#dab491")

## Only the volume and the whole screen: what someone needs before a first run
## (docs/run.md, section 9). The rest is in the pause.
@export var brief := false
## The scene's window, whose key changes the whole screen under these rows.
var window: GameWindow:
	set(value):
		window = value
		if window != null:
			window.changed.connect(refresh)

# Seconds until what changed is written.
var _wait := 0.0

@onready var _volume: HSlider = %VolumeSlider
@onready var _volume_value: Label = %VolumeValue
@onready var _music: HSlider = %MusicSlider
@onready var _music_value: Label = %MusicValue
@onready var _tremble: Button = %TrembleButton
@onready var _fullscreen: Button = %FullscreenButton


func _ready() -> void:
	for extra: Control in [%MusicLabel, _music, _music_value, %TrembleLabel, _tremble, %TrembleSpace]:
		extra.visible = not brief
	refresh()
	for row: Array in [[%VolumeLabel, _volume], [%MusicLabel, _music], [%TrembleLabel, _tremble], [%FullscreenLabel, _fullscreen]]:
		(row[1] as Control).focus_entered.connect((row[0] as Label).add_theme_color_override.bind(&"font_color", LIT))
		(row[1] as Control).focus_exited.connect((row[0] as Label).remove_theme_color_override.bind(&"font_color"))
	_volume.value_changed.connect(_on_volume_changed.bind(Options.MASTER))
	_music.value_changed.connect(_on_volume_changed.bind(Options.MUSIC))
	_tremble.pressed.connect(_on_tremble_pressed)
	_fullscreen.pressed.connect(_on_fullscreen_pressed)


# The pause's rows go on under the game, for what the disk refused.
func _process(delta: float) -> void:
	if not Options.pending:
		return
	_wait -= delta
	if _wait <= 0.0:
		write()


func _exit_tree() -> void:
	write()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		write()


## Takes every value again from where it lives.
func refresh() -> void:
	_volume.set_value_no_signal(Options.volume(Options.MASTER))
	_music.set_value_no_signal(Options.volume(Options.MUSIC))
	_show()


func take_focus() -> void:
	_volume.grab_focus()


## Writes what changed, if anything did.
func write() -> void:
	if Options.pending:
		_wait = TRY_AGAIN_AFTER
		Options.save()


func _on_volume_changed(value: float, bus: StringName) -> void:
	Options.set_volume(bus, value)
	_changed()


func _on_tremble_pressed() -> void:
	Nerves.trembles = not Nerves.trembles
	_changed()


func _on_fullscreen_pressed() -> void:
	if window != null:
		window.set_fullscreen(not GameWindow.fullscreen)
	_changed()


func _changed() -> void:
	_show()
	Options.pending = true
	_wait = WRITE_AFTER


func _show() -> void:
	_volume_value.text = _percent(_volume)
	_music_value.text = _percent(_music)
	_tremble.text = _on_or_off(Nerves.trembles)
	_fullscreen.text = _on_or_off(GameWindow.fullscreen)


func _on_or_off(on: bool) -> String:
	return "ui.pause.on" if on else "ui.pause.off"


func _percent(slider: HSlider) -> String:
	return tr("ui.pause.volume_value").format({"percent": roundi(slider.value * 100.0)})
