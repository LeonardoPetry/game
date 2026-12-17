# The player keeps pulling against whatever holds the rope (card #56). The
# screen measures how well they played it, from 0 to 1: pulling while it gives,
# easing while it pulls. The core decides what comes of it.
class_name InsistHook
extends Command

var quality: float


func _init(pull_quality: float) -> void:
	quality = pull_quality
