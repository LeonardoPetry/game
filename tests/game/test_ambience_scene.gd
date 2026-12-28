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
var _previous: RunRules


func before_each() -> void:
	_previous = Game.rules
	Game.rules = null
	_ambience = (load(AMBIENCE_SCENE) as PackedScene).instantiate()
	add_child_autofree(_ambience)


func after_each() -> void:
	Game.rules = _previous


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


# REGRESSÃO — the start screen has no run, so no day: with the rain following the weather it
# went silent there, or kept the rain of the last run (#227, #228).
func test_the_start_screen_rains_whatever_the_day() -> void:
	var menu := (load(AMBIENCE_SCENE) as PackedScene).instantiate()
	menu.set(&"always_rains", true)
	add_child_autofree(menu)
	assert_true((menu.get_node("Rain") as AudioStreamPlayer).playing)
	assert_true((menu.get_node("Drops") as Node3D).visible)
	Game.rules = RunRules.start(Game.content, 1)
	Game.rules.state.weather = RunState.WEATHER_DRY
	Game.state_changed.emit()
	assert_true((menu.get_node("Drops") as Node3D).visible)
	assert_true((menu.get_node("Rain") as AudioStreamPlayer).playing)
	assert_false(_player(&"Rain").playing, "the cabin follows the day")


func test_wind_and_creaks_start_by_themselves() -> void:
	for sound: StringName in [&"Wind", &"Creak"]:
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


func test_no_rain_on_a_dry_day() -> void:
	Game.rules = RunRules.start(Game.content, 228)
	Game.rules.state.weather = RunState.WEATHER_DRY
	Game.state_changed.emit()
	assert_false(_player(&"Rain").playing)


func test_rain_follows_the_day_even_across_runs() -> void:
	Game.rules = RunRules.start(Game.content, 228)
	Game.rules.state.weather = RunState.WEATHER_RAIN
	Game.state_changed.emit()
	await wait_seconds(1.2)
	var sound := _player(&"Rain")
	assert_true(sound.playing)
	var rain_db := sound.volume_db
	Game.rules.state.weather = RunState.WEATHER_STORM
	Game.state_changed.emit()
	assert_eq(sound.volume_db, rain_db)
	await wait_seconds(1.2)
	assert_gt(sound.volume_db, rain_db)
	var loaded := RunState.from_dict(Game.rules.state.to_dict())
	loaded.weather = RunState.WEATHER_DRY
	Game.rules = RunRules.new(Game.content, loaded)
	Game.state_changed.emit()
	assert_true(sound.playing)
	await wait_seconds(1.2)
	assert_false(sound.playing)
