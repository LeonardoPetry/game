# Plays the Apresentador's applause (card #154) in the carriage, far, midway and at
# the door, over and over, for the two to tell with their eyes shut which it is:
# nothing in the game claps yet, his pursuit comes with its own card.
#   "$G" --path . res://game/sound/applause_preview.tscn
# The door is shut, as it is for most of the road. The terminal names each one
# after it was heard. With "-- --once" it plays the three in order and quits, to be
# recorded with --write-movie; otherwise the order is drawn.
# Not part of the game: no scene of it leads here.
extends Node

const PLACES: Dictionary[String, float] = {"longe": 0.0, "no meio": 0.5, "perto": 1.0}
const SECONDS_EACH := 8.0
const SILENCE := 2.0
const SEED := 20261222

@onready var _carriage: Node3D = $WorldView/World/Carriage
@onready var _sounds: GameSounds = _carriage.get_node("Sounds")


func _ready() -> void:
	Game.start_run(SEED)
	Game.submit(EnterRegion.new(Game.content.regions()[0].id))
	# At the refuge, where a run begins, it stands open.
	while _carriage.call(&"door_swing") > 0.0:
		await get_tree().process_frame
	print("corte da porta (Hz): ", (AudioServer.get_bus_effect(AudioServer.get_bus_index(&"Door"), 0) as AudioEffectLowPassFilter).cutoff_hz)
	var once := OS.get_cmdline_user_args().has("--once")
	while is_inside_tree():
		var names := PLACES.keys()
		if not once:
			names.shuffle()
		for place: String in names:
			await get_tree().create_timer(SILENCE).timeout
			await _applaud(PLACES[place])
			print(place)
		if once:
			get_tree().quit()
			return


func _applaud(near: float) -> void:
	var pause := GameSounds.seconds_between_claps(near)
	for clap: int in int(SECONDS_EACH / pause):
		_sounds.clap(near)
		await get_tree().create_timer(pause).timeout
