# Plays the scene of the one taken (card #150) alone, over and over, for the two
# to watch and tune: nothing in the game starts it yet.
#   "$G" --path . res://game/carriage/taken_preview.tscn
# With "-- --once" it plays once and quits, to be filmed with --write-movie.
# Someone gets on by the door as in a run, and is then put out of the carriage in
# the run's state: the rule that will do it comes with its own card. The applause
# before the scene is the siege's hands, slowly, until there is a take of it.
# Not part of the game: no scene of it leads here.
extends Node

const RIDER := &"visitor.lamplighter"
const SEED := 20261222
## Seconds between two claps, how many, and the silence after the last.
const CLAP_EVERY := 1.3
const CLAPS := 3
const SILENCE := 1.1
const AFTER := 2.0
## Where the applause comes from: the road, past the door.
const ROAD := Vector3(0.0, 1.3, -4.0)

@onready var _carriage: Node3D = $WorldView/World/Carriage
@onready var _taken: TakenScene = $WorldView/World/Carriage/TakenScene


func _ready() -> void:
	while is_inside_tree():
		await _show_once()
		if OS.get_cmdline_user_args().has("--once"):
			get_tree().quit()
			return


func _show_once() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(Game.content.regions()[0].id))
	var visitor: VisitorInstance = Game.rules.state.visitors[RIDER]
	visitor.knock_again()
	Game.submit(OpenDoor.new(RIDER))
	var walker := _carriage.get_node("Walker") as CabinWalker
	var riders := _carriage.get_node("BenchRiders") as BenchRiders
	# Away from the bench until they are on it: nobody appears there in sight.
	walker.angles = Vector2.ZERO
	while riders.rider_of(RIDER) == null:
		await get_tree().process_frame
	walker.angles = Vector2(-0.1, PI * 0.8)
	for clap: int in CLAPS:
		await get_tree().create_timer(CLAP_EVERY).timeout
		(_carriage.get_node("Sounds") as GameSounds).play(GameSounds.SIEGE_HAND, ROAD)
	await get_tree().create_timer(SILENCE).timeout
	_taken.play(RIDER)
	visitor.place = VisitorInstance.AWAY
	Game.state_changed.emit()
	await _taken.ended
	await get_tree().create_timer(AFTER).timeout
