# The cabin's ambience of card #38: rain on the roof, the carriage's creak and
# the wind, looping under everything while the player is inside.
#
# A bus name with a typo does not fail in Godot: the player falls back to
# Master and the sound skips the muffling the door will put on its bus
# (docs/arquitetura.md, section 12). So the buses are checked by name here.
extends GutTest

const AMBIENCE_SCENE := "res://game/carriage/ambience.tscn"
const CARRIAGE_SCENE := "res://game/carriage/carriage.tscn"
# What comes from outside goes to Exterior, what the carriage itself makes
# goes to Interior (section 12).
const BUS_BY_SOUND: Dictionary[StringName, StringName] = {
	&"Rain": &"Exterior",
	&"Wind": &"Exterior",
	&"Creak": &"Interior",
}

var _ambience: Node


func before_each() -> void:
	_ambience = (load(AMBIENCE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_ambience)


func test_each_sound_plays_on_its_bus() -> void:
	for sound: StringName in BUS_BY_SOUND:
		var player := _player(sound)
		if player == null:
			continue
		assert_eq(player.bus, BUS_BY_SOUND[sound], "%s on the wrong bus" % sound)
		assert_ne(AudioServer.get_bus_index(player.bus), -1, "bus %s missing" % player.bus)


func test_every_sound_loops_without_a_script() -> void:
	# The loop comes from the import of the WAV (loop_mode in its .import):
	# a reimport with the default settings would play each sound once and stop.
	for sound: StringName in BUS_BY_SOUND:
		var player := _player(sound)
		if player == null:
			continue
		var stream := player.stream as AudioStreamWAV
		assert_not_null(stream, "%s has no WAV stream" % sound)
		if stream != null:
			assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s does not loop" % sound)


func test_the_sounds_start_by_themselves() -> void:
	for sound: StringName in BUS_BY_SOUND:
		var player := _player(sound)
		if player == null:
			continue
		assert_true(player.autoplay, "%s does not autoplay" % sound)


# The pause stops the tree, and a stopped player goes quiet: the ambience runs
# on under it, or the volume slider of the pause would move in silence.
func test_the_sounds_go_on_under_the_pause() -> void:
	get_tree().paused = true
	var playing: Array[StringName] = []
	for sound: StringName in BUS_BY_SOUND:
		var player := _player(sound)
		if player != null and player.can_process():
			playing.append(sound)
	get_tree().paused = false
	assert_eq(playing.size(), BUS_BY_SOUND.size(), "only %s go on under the pause" % [playing])


func _player(sound: StringName) -> AudioStreamPlayer:
	var player := _ambience.get_node_or_null(NodePath(sound)) as AudioStreamPlayer
	if player == null:
		fail_test("no %s player" % sound)
	return player


func test_the_carriage_carries_the_ambience() -> void:
	var carriage: Node = (load(CARRIAGE_SCENE) as PackedScene).instantiate()
	add_child_autofree(carriage)
	var found := carriage.get_node_or_null(^"Ambience")
	assert_not_null(found, "the carriage has no Ambience")
	if found != null:
		assert_eq(found.scene_file_path, AMBIENCE_SCENE)
