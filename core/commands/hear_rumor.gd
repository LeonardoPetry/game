# Someone tells the player a rumor: it becomes a note on the map and reveals
# the point it names. Told at the refuge (#50); the core takes it anywhere.
class_name HearRumor
extends Command

var rumor_id: StringName


func _init(id: StringName) -> void:
	rumor_id = id
