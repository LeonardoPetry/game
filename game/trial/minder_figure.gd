# Whoever minds the door, at the window (card #216, on trial): the body of who spies on
# the player (game/scares/spy_figure.gd), from the inside and at peace. They hold the
# frame, breathe, and the head follows the player around the yard.
# A human and an impostor stand alike: the sign is the candle, and only that.
class_name MinderFigure
extends SpyFigure

## How quickly the head follows.
const FOLLOWS := 2.5

var _follows := Vector3.INF


static func standing(window: Node3D, opening: Vector2, body: BodyDef) -> MinderFigure:
	var figure := MinderFigure.new()
	figure._glass = window
	figure.framed = true
	figure.wood = opening
	figure.bend = 0.34
	figure.eyes = Vector3(0.03, 0.1, 0.0)
	figure._build(body)
	window.add_child(figure)
	return figure


func watch(eyes_of_player: Vector3, delta: float) -> void:
	_follows = eyes_of_player if not _follows.is_finite() else _follows.lerp(eyes_of_player, 1.0 - exp(-FOLLOWS * delta))
	watched = _follows
	advance(delta)


# None of the spy's wrong angles.
func _be_erratic() -> void:
	pass
