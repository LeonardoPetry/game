# Root of the game (docs/arquitetura.md, sections 7 and 9): holds the world
# SubViewport and the interface layer. It keeps the window title in the player's
# language, since config/name is the project name and is not translated, and
# starts a run for the raw door of card #34. Starting and switching stages
# belongs to the flow controller (section 7), which takes this over in its card.
# Until the refuge (#50) tells them, the run starts with every rumor of every
# region heard, so the map (#54) has its notes. While the map is open it covers
# the door and the view, so both rest under it: the door is hidden, which also
# turns off its shortcuts (Space would hold the door, F open it, unseen), and
# the seated camera stops reading the look keys (review of #54). The stop's
# plaque (#55) is hidden with the door, and lowers its periscope. The overlays
# to come (hold, journal) share this rule when the flow controller takes it.
# The door's screen and the cabin meet here (card #83): a click on the cabin's
# door goes to the screen, which decides whether there is anyone to go to, and
# the screen takes the cabin's camera and hand to the door and back.
extends Node

const TITLE_KEY := "ui.game.title"


@onready var _map: Control = $Interface/Map
@onready var _door: Control = $Interface/Door
@onready var _stop: Control = $Interface/Stop
@onready var _camera: Node = $WorldView/World/Carriage/SeatedCamera
@onready var _carriage: Node = $WorldView/World/Carriage


func _ready() -> void:
	_map.visibility_changed.connect(_on_map_toggled)
	_carriage.door_pressed.connect(_door.go_to_door)
	_door.approach_changed.connect(_carriage.approach_door)
	_update_title()
	if Game.rules == null:
		Game.start_run(Game.new_seed())
		for region: RegionDef in Game.content.regions():
			for rumor: RumorDef in Game.content.rumors_of(region.id):
				Game.submit(HearRumor.new(rumor.id))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		_update_title()


func _on_map_toggled() -> void:
	_door.visible = not _map.visible
	_stop.visible = not _map.visible
	_camera.process_mode = PROCESS_MODE_DISABLED if _map.visible else PROCESS_MODE_INHERIT


func _update_title() -> void:
	get_window().title = tr(TITLE_KEY)
