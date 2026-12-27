# The piano under the game (card #186; Leonardo's idea, Matheus's picks): on the
# road, phrases with silences between them; at the refuge, a whole
# piece, sadder than frightening; with someone at the door or the crowd around
# the carriage, nothing. It never plays all the time: the player decides by ear
# (the knock, the voice behind the door, the steps on the roof), and a piano
# over all of it would hide them and soon go unheard.
# It follows only what the player already knows: where the carriage is, a knock,
# the siege. It never changes for an impostor, the stowaway or anything else the
# screen hides. Which phrase and when are decoration, drawn from a generator of
# its own (docs/arquitetura.md, section 6).
# The volumes and the silences are a Proposta until the two listen in the game.
# With the Apresentador on the road it leaves the place to his music
# (game/sound/chase_music.gd), and is silent while he waits at the carriage. It is too
# while the carousel turns (game/stop/carousel_music.gd): two tunes at once are neither,
# and that one is there to be timed.
# Left out on purpose: the main menu's theme, for there is no menu yet.
class_name Piano
extends Node

## A phrase began on the road. The tests, which cannot hear, listen to this.
signal phrase_began(phrase: AudioStream)

const Portrait := preload("res://game/door/portrait.gd")
const CAMP: AudioStreamWAV = preload("res://assets/audio/music/refuge.wav")
const PHRASES: Array[AudioStreamWAV] = [
	preload("res://assets/audio/music/road_1.wav"),
	preload("res://assets/audio/music/road_2.wav"),
	preload("res://assets/audio/music/road_3.wav"),
]
const MUSIC := &"Music"
## In decibels over the files, which keep the recordings' own level: about as
## loud as the rain, as on the page Matheus chose them from (22/12).
const ROAD_DB := -6.0
const CAMP_DB := -9.0
const SILENT_DB := -60.0
## Seconds of silence, at the least and most: as the road begins or once a visitor
## is out of sight, and between two phrases.
const AFTER := Vector2(2.0, 4.0)
const BETWEEN := Vector2(15.0, 35.0)
## Seconds a phrase takes to leave when someone knocks, and the refuge's piece to
## come or go.
const HUSH := 2.0
const CAMP_FADE := 5.0

var _rng := RandomNumberGenerator.new()
var _last: AudioStream
# Seconds of silence left before the next phrase.
var _wait := 0.0
# Whether a phrase may play now, as of the last advance.
var _free := false
# Who was last at the door: gone for the core, they stay in view for a while yet.
var _visitor := &""
# He waited at the carriage: the scene of the one he takes comes before a phrase.
var _he_came := false
# How much of the phrase and of the refuge's piece is heard, from 0 to 1.
var _road_share := 0.0
var _camp_share := 0.0

@onready var _road: AudioStreamPlayer = _player("Road", null)
@onready var _camp: AudioStreamPlayer = _player("Camp", CAMP)


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	advance(delta)


## Moves the piano on by this many seconds. Public for the tests, which drive
## time by hand.
func advance(seconds: float) -> void:
	var at_refuge := Game.rules != null and Game.rules.state.region == &""
	_camp_share = move_toward(_camp_share, 1.0 if at_refuge else 0.0, seconds / CAMP_FADE)
	_hear(_camp, CAMP_DB, _camp_share)
	if _camp_share > 0.0 and not _camp.playing:
		_camp.play()
	elif _camp_share <= 0.0 and _camp.playing:
		_camp.stop()

	var free := Game.rules != null and not at_refuge and _nobody_near()
	if free and not _free:
		_wait = _rng.randf_range(AFTER.x, AFTER.y) + Portrait.departure_seconds(Game.rules, _visitor)
		if _he_came:
			_wait += TakenScene.END
		_he_came = false
	if Game.rules != null and Game.rules.ringmaster_waits():
		_he_came = true
	elif at_refuge:
		_he_came = false
	_free = free
	_visitor = Game.rules.visitor_at_door() if Game.rules != null else &""
	if _road.playing:
		# One that began to leave goes on leaving, though the door is free again.
		if not free or _road_share < 1.0:
			_road_share = move_toward(_road_share, 0.0, seconds / HUSH)
		_hear(_road, ROAD_DB, _road_share)
		if _road_share <= 0.0:
			_road.stop()
		return
	# It reached its own end. One that was already leaving for a visitor has the
	# silence of the visit instead, whether or not they are still there.
	if _road_share >= 1.0:
		_wait = _rng.randf_range(BETWEEN.x, BETWEEN.y)
	_road_share = 0.0
	if free:
		_wait -= seconds
		if _wait <= 0.0:
			_begin_phrase()


func _begin_phrase() -> void:
	var fresh := PHRASES.filter(func(phrase: AudioStream) -> bool: return phrase != _last)
	_last = fresh[_rng.randi() % fresh.size()]
	_road_share = 1.0
	_hear(_road, ROAD_DB, _road_share)
	_road.stream = _last
	_road.play()
	phrase_began.emit(_last)


func _nobody_near() -> bool:
	return Game.rules.visitor_at_door() == &"" and not Game.rules.siege_active() \
			and not ChaseMusic.behind(Game.rules) and not Game.rules.ringmaster_waits() \
			and Game.rules.turn_share() <= 0.0


func _hear(player: AudioStreamPlayer, loudest: float, share: float) -> void:
	player.volume_db = maxf(loudest + linear_to_db(maxf(share, 0.0001)), SILENT_DB)


# The players go on under the pause, so its slider is heard while it moves; the
# silences wait with the game.
func _player(player_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = stream
	player.bus = MUSIC
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player
