# The music of the Apresentador's pursuit (card #185; Matheus's pick): while he walks
# behind the carriage it plays far under everything, louder and faster as he nears;
# it falls back while he bows, comes up as he walks again, and stops dead as he
# reaches the carriage, so the silence comes before he takes anyone.
# It tells nothing the applause does not (RunRules.ringmaster_proximity), and under
# it: the applause is what the player learns to read, and the door that shakes with
# each clap is its sign without sound. With someone at the door it leaves, so no
# voice nor breath is covered, and it gives way to a word of the bench and to a
# noise on the roof. It never changes for an impostor.
# The volumes are measured against the claps through the closed door
# (som/musica/LEIAME.md) and a Proposta until the two listen in the game.
# Left out on purpose: his steps and breath of the trial stretch (card #153), and a
# sound for his drop to the ground or the rope pulled back, which are not in the
# game to be seen.
class_name ChaseMusic
extends Node

const Portrait := preload("res://game/door/portrait.gd")
const CHASE: AudioStreamWAV = preload("res://assets/audio/music/chase.wav")
## In decibels over the file, with him at his farthest and at the door: some 4 dB
## under a clap at every distance.
const DB := Vector2(-26.0, -17.0)
## How fast it plays at each end; the pitch goes with it.
const SPEED := Vector2(0.9, 1.12)
const SILENT_DB := -60.0
## How much lower it is while he bows, and while somebody inside speaks or something
## moves on the roof, and for how long after that began.
const BOW_DB := -12.0
const LISTEN_DB := -10.0
const LISTEN_SECONDS := 4.0
## Decibels a second, as it comes, and as it leaves for a visitor.
const FOLLOW := 14.0
const HUSH := 24.0
const LISTENED: Array[StringName] = [FactTypes.LOOKOUT_ASKED, FactTypes.LOOKOUT_TOLD, FactTypes.STOWAWAY_HEARD]

# The nearest he was told to be: bowing he claps no more, and the core tells none.
var _near := 0.0
var _listening := 0.0
# Seconds until whoever left the door is out of sight, and who was last at it.
var _leaving := 0.0
var _visitor := &""
var _player := AudioStreamPlayer.new()


func _ready() -> void:
	_player.name = "Chase"
	_player.stream = CHASE
	_player.bus = Piano.MUSIC
	_player.volume_db = SILENT_DB
	# As the piano: under the pause its slider is heard while it moves.
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)
	Game.fact_recorded.connect(_on_fact)


func _process(delta: float) -> void:
	advance(delta)


## Whether he is where this music tells of him: on the road, walking or bowing.
static func behind(rules: RunRules) -> bool:
	return rules != null and not rules.run_ended() and rules.ringmaster_seconds() >= 0.0


## Moves the music on by this many seconds. Public for the tests, which drive time by
## hand.
func advance(seconds: float) -> void:
	_listening = maxf(0.0, _listening - seconds)
	_leaving = maxf(0.0, _leaving - seconds)
	var at_door := Game.rules.visitor_at_door() if Game.rules != null else &""
	if at_door == &"" and _visitor != &"" and Game.rules != null:
		_leaving = Portrait.departure_seconds(Game.rules, _visitor)
	_visitor = at_door
	if not behind(Game.rules):
		# The siege's crowd comes over it; everything else about him ends at once.
		if Game.rules != null and Game.rules.siege_active():
			_leave(seconds)
		else:
			_silence()
		return
	var near := Game.rules.ringmaster_proximity()
	if near >= 0.0:
		_near = near
	if at_door != &"" or _leaving > 0.0:
		_leave(seconds)
		return
	if not _player.playing:
		_player.play()
	var wanted := lerpf(DB.x, DB.y, _near)
	if Game.rules.ringmaster_bows():
		wanted += BOW_DB
	if _listening > 0.0:
		wanted += LISTEN_DB
	_player.volume_db = move_toward(_player.volume_db, wanted, FOLLOW * seconds)
	_player.pitch_scale = lerpf(SPEED.x, SPEED.y, _near)


func _leave(seconds: float) -> void:
	_player.volume_db = move_toward(_player.volume_db, SILENT_DB, HUSH * seconds)
	if _player.volume_db <= SILENT_DB:
		_silence()


func _silence() -> void:
	_near = 0.0
	_player.volume_db = SILENT_DB
	if _player.playing:
		_player.stop()


func _on_fact(fact: Fact) -> void:
	if LISTENED.has(fact.type):
		_listening = LISTEN_SECONDS
	elif fact.type == FactTypes.RINGMASTER_REACHED:
		# Not on the next frame: nothing of it is heard once he is there.
		_silence()
