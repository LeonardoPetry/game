# The winch was wound fast enough to be heard on the road (card #214): this many
# PassTime steps of its loudest, which the screen adds up. The core decides how
# much nearer that brings the Apresentador.
class_name RattleWinch
extends Command

var steps: int


func _init(loud_steps: int) -> void:
	steps = loud_steps
