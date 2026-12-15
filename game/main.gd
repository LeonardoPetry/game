# Root of the game (docs/arquitetura.md, sections 7 and 9): holds the world
# SubViewport and the interface layer. For now it only keeps the window title in
# the player's language, since config/name is the project name and is not
# translated. Flow, run state and scenes come with their own cards.
extends Node

const TITLE_KEY := "ui.game.title"


func _ready() -> void:
	_update_title()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_inside_tree():
		_update_title()


func _update_title() -> void:
	get_window().title = tr(TITLE_KEY)
