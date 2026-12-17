# Root of the game (docs/arquitetura.md, sections 7 and 9): holds the world
# SubViewport and the interface layer. It keeps the window title in the player's
# language, since config/name is the project name and is not translated, and
# starts a run for the raw door of card #34. Starting and switching stages
# belongs to the flow controller (section 7), which takes this over in its card.
# Until the refuge (#50) tells them, the run starts with every rumor of every
# region heard, so the map (#54) has its notes.
extends Node

const TITLE_KEY := "ui.game.title"


func _ready() -> void:
	_update_title()
	if Game.rules == null:
		Game.start_run(Game.new_seed())
		for region: RegionDef in Game.content.regions():
			for rumor: RumorDef in Game.content.rumors_of(region.id):
				Game.submit(HearRumor.new(rumor.id))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		_update_title()


func _update_title() -> void:
	get_window().title = tr(TITLE_KEY)
