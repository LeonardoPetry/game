# The player takes the next piece of the show from the playbill and it goes to its place
# on the stage (card #179): the mask on their own face, the page read aloud, the rope on
# the winch.
class_name SetPiece
extends Command

var piece: StringName


func _init(piece_set: StringName) -> void:
	piece = piece_set
