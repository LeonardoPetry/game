# Guards the foundation contracts of docs/arquitetura.md that live in project
# settings and in the main scene. Each of these is cheap to change by accident in
# the editor and expensive to notice later: every scene, sound and string depends
# on them. Left out on purpose: shader, content and save checks, which belong to
# their own cards.
extends GutTest

const WORLD_SIZE := Vector2i(480, 270)
const MAIN_SCENE := "res://game/main.tscn"
const START_SCENE := "res://game/flow/start.tscn"

# Section 11: actions are named by intent. Each one needs a keyboard or mouse
# binding and a controller binding, so no scene ever checks a key directly. The
# two-axis intents (move, look, hook_aim) are four actions each, read as a
# vector.
const INTENT_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_forward", &"move_back",
	&"interact", &"leave_post", &"crouch", &"door_open", &"door_climb", &"door_hold", &"door_ignore", &"lantern",
	&"hook_pull", &"hold_toggle", &"pause",
]
# Looking and the hook's aim are the mouse's on the desktop, read straight from
# its motion and its cursor (section 11, card #88), so in the InputMap they hold
# only the right stick. A key there would turn the view while W A S D walk.
const MOUSE_AXIS_ACTIONS: Array[StringName] = [
	&"look_left", &"look_right", &"look_up", &"look_down",
	&"hook_aim_left", &"hook_aim_right", &"hook_aim_up", &"hook_aim_down",
]

# Section 12: fixed buses; Voices must pass through Door so the closed door
# muffles speech.
const BUSES: Array[StringName] = [&"Music", &"Exterior", &"Interior", &"Door", &"Voices", &"UI"]

# Section 13: folders only people read stay out of the Godot import.
const IGNORED_FOLDERS: Array[String] = ["arte", "som", "creditos", "docs", "tools"]


func test_world_renders_at_480x270() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), WORLD_SIZE.x)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), WORLD_SIZE.y)


func test_window_scales_by_whole_numbers() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")


func test_textures_default_to_nearest() -> void:
	assert_eq(
		ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"),
		Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	)


func test_renderer_is_forward_plus() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus")


func test_untyped_declarations_are_errors() -> void:
	# 2 = error in the GDScript warning levels.
	assert_eq(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration"), 2)


func test_portuguese_is_the_fallback_language() -> void:
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback"), "pt_BR")


func test_portuguese_and_english_translations_are_loaded() -> void:
	var files: PackedStringArray = ProjectSettings.get_setting(
		"internationalization/locale/translations", PackedStringArray()
	)
	assert_has(files, "res://i18n/pt_BR.po")
	assert_has(files, "res://i18n/en.po")


func test_every_intent_action_has_keyboard_and_controller() -> void:
	for action: StringName in INTENT_ACTIONS:
		assert_true(InputMap.has_action(action), "missing action %s" % action)
		if not InputMap.has_action(action):
			continue
		var has_desktop := false
		var has_controller := false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				has_desktop = true
			elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
				has_controller = true
				# Device 0 would bind only the first controller plugged in.
				assert_eq(event.device, -1, "%s controller binding is tied to one device" % action)
		assert_true(has_desktop, "%s has no keyboard or mouse binding" % action)
		assert_true(has_controller, "%s has no controller binding" % action)


func test_looking_and_aiming_take_the_mouse_and_the_right_stick_only() -> void:
	for action: StringName in MOUSE_AXIS_ACTIONS:
		assert_true(InputMap.has_action(action), "missing action %s" % action)
		if not InputMap.has_action(action):
			continue
		var events := InputMap.action_get_events(action)
		assert_false(events.is_empty(), "%s has no binding" % action)
		for event: InputEvent in events:
			assert_true(event is InputEventJoypadMotion, "%s holds %s" % [action, event.as_text()])
			if event is InputEventJoypadMotion:
				var axis := (event as InputEventJoypadMotion).axis
				assert_true(axis == JOY_AXIS_RIGHT_X or axis == JOY_AXIS_RIGHT_Y, "%s is off the right stick" % action)
				assert_eq(event.device, -1, "%s controller binding is tied to one device" % action)


# The periscope is a post of the cabin since card #88: the player walks to it,
# and no key looks through it from anywhere.
func test_the_periscope_has_no_action_of_its_own() -> void:
	assert_false(InputMap.has_action(&"periscope"))


# REGRESSÃO — review of #42, finding 2: the arrows turned the camera and also
# moved the focus between the door's buttons, so a later Enter answered the
# door with a choice the player never aimed at. Since card #88 the keys walk
# and the mouse looks, and walking keys must not move the focus either.
func test_walking_never_moves_the_focus() -> void:
	var focus_keys := {}
	for action: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_focus_next", &"ui_focus_prev"]:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				focus_keys[_key_of(event as InputEventKey)] = action
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key := _key_of(event as InputEventKey)
				assert_false(focus_keys.has(key), "%s shares a key with %s" % [action, focus_keys.get(key)])


func _key_of(event: InputEventKey) -> Key:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode


func test_audio_buses_exist() -> void:
	for bus: StringName in BUSES:
		assert_ne(AudioServer.get_bus_index(bus), -1, "missing bus %s" % bus)


func test_voices_pass_through_the_door() -> void:
	var voices := AudioServer.get_bus_index(&"Voices")
	assert_eq(AudioServer.get_bus_send(voices), &"Door")


# The voices sound in a room before the door muffles them (card #46): dry, they
# sounded like a toy.
func test_voices_have_a_room_around_them() -> void:
	var voices := AudioServer.get_bus_index(&"Voices")
	assert_eq(AudioServer.get_bus_effect_count(voices), 1, "Voices bus must have one effect")
	if AudioServer.get_bus_effect_count(voices) > 0:
		assert_is(AudioServer.get_bus_effect(voices, 0), AudioEffectReverb)


# REGRESSÃO — review of #33, finding 2: running the setup twice stacked a second
# low-pass on the Door bus.
func test_the_buses_the_door_muffles_have_exactly_one_low_pass() -> void:
	# One filter only: the door animates its cutoff, and a second filter would
	# keep what is outside muffled with the door open. Each bus has its own: shut,
	# the voice is dulled more than the rain (card #189).
	var filters: Array[AudioEffect] = []
	for bus_name: StringName in [&"Door", &"Exterior"]:
		var bus := AudioServer.get_bus_index(bus_name)
		assert_eq(AudioServer.get_bus_effect_count(bus), 1, "%s bus must have one effect" % bus_name)
		if AudioServer.get_bus_effect_count(bus) > 0:
			filters.append(AudioServer.get_bus_effect(bus, 0))
			assert_is(filters.back(), AudioEffectLowPassFilter)
	if filters.size() == 2:
		assert_ne(filters[0], filters[1], "the two buses share one filter")


# Section 7: the start screen comes before the run (card #227).
func test_the_game_opens_on_the_start_screen() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), START_SCENE)


func test_main_scene_draws_the_world_in_a_480x270_subviewport() -> void:
	assert_true(ResourceLoader.exists(MAIN_SCENE), "%s does not exist" % MAIN_SCENE)
	if not ResourceLoader.exists(MAIN_SCENE):
		return
	# In the tree, so the size checked is the one the container stretches to at
	# runtime, not only the value saved in the scene.
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	var world := main.find_child("World", true, false) as SubViewport
	assert_not_null(world, "main scene has no SubViewport named World")
	if world:
		assert_eq(world.size, WORLD_SIZE)
		# 3D sounds need a listener in the viewport that holds the camera.
		assert_true(world.audio_listener_enable_3d, "World has no 3D audio listener")


# REGRESSÃO — card #227: exporting packs every scene again, and the carriage, which
# hangs from inside the instance of the world view, was left out of the exported
# game (as it would be by saving the scene in the editor) until that instance was
# marked editable.
func test_the_main_scene_packed_again_keeps_the_carriage() -> void:
	var main := (load(MAIN_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var again := PackedScene.new()
	assert_eq(again.pack(main), OK)
	main.free()
	var back := again.instantiate()
	assert_not_null(back.get_node_or_null("WorldView/World/Carriage"))
	back.free()


# REGRESSÃO — review of #33, finding 5: the window title was the fixed project
# name, outside the translation keys.
func test_window_title_is_translated() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	var previous := TranslationServer.get_locale()
	# Compared with each .po file, so the test does not freeze the titles.
	for locale: String in ["en", "pt_BR"]:
		var expected := (load("res://i18n/%s.po" % locale) as Translation).get_message(
			&"ui.game.title"
		)
		assert_ne(String(expected), "", "%s.po has no ui.game.title" % locale)
		TranslationServer.set_locale(locale)
		await wait_process_frames(1)
		assert_eq(get_window().title, String(expected))
	TranslationServer.set_locale(previous)


# Section 7: Game holds the run state, the catalog and the command entry, so no
# scene keeps state the rules need. The flow controller is the only other
# autoload the document allows, and it comes with its own card.
func test_game_is_the_autoload_that_holds_the_run() -> void:
	assert_eq(ProjectSettings.get_setting("autoload/Game", ""), "*res://game/game.gd")
	assert_true(get_tree().root.has_node("Game"), "Game is not loaded")


func test_main_scene_shows_the_door_on_the_interface_layer() -> void:
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child_autofree(main)
	assert_not_null(main.get_node_or_null("Interface/Door"), "main scene has no Interface/Door")


func test_folders_only_people_read_are_ignored_by_godot() -> void:
	for folder: String in IGNORED_FOLDERS:
		assert_true(
			FileAccess.file_exists("res://%s/.gdignore" % folder), "%s/ has no .gdignore" % folder
		)
