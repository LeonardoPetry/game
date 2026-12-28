# The winch brought the theater's curtain down by this many teeth of its ratchet (card
# #179). The screen measures the winding, as it does the hook's; the core keeps how far
# the curtain is.
class_name LowerCurtain
extends Command

var teeth: int


func _init(teeth_wound: int) -> void:
	teeth = teeth_wound
