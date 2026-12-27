# Pictures of the start screen, the pause and the cabin in a window of each size
# (card #227), to judge how the 480×270 picture sits in other screens. Run as
# estrada.gd, through tools/captura/oculto.py:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/telas.gd -- <pasta> <tela> <LxA>...
# tela: comeco, comeco_guardada, comeco_pergunta, comeco_aberto, pausa,
# pausa_foco or cabine. The save it shows is its own, in user://telas/, never the player's.
extends SceneTree

const FOLDER := "user://telas"

# Another game over the same save, for comeco_aberto.
var _other: FileAccess


func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: -- <pasta> <tela> <LxA>...")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DirAccess.make_dir_recursive_absolute(args[0])
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var options: String = FOLDER + "/options.json"
	var save: String = FOLDER + "/run.save"
	for file: String in [options, save]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	var game := root.get_node("Game")
	var scene: Node
	if args[1].begins_with("comeco"):
		scene = load("res://game/flow/start.tscn").instantiate()
		scene.options_path = options
		scene.save_path = save
		if args[1] != "comeco":
			game.start_run(5)
			load("res://core/save/run_save.gd").write(game.rules.state, save)
		if args[1] == "comeco_aberto":
			_other = FileAccess.open(save + ".open", FileAccess.WRITE)
	else:
		scene = load("res://game/main.tscn").instantiate()
		scene.get_node("Posts").drives_mouse = false
		scene.get_node("Posts").set_process_unhandled_input(false)
		if args[1] != "cabine":
			load("res://game/flow/run_keeper.gd").keep(save)
	root.add_child(scene)
	await create_timer(6.0 if args[1] == "cabine" else 1.0).timeout
	if args[1] == "comeco_pergunta":
		scene.find_child("NewButton").pressed.emit()
	elif args[1].begins_with("pausa"):
		scene.get_node("Pause").open()
		if args[1] == "pausa_foco":
			scene.get_node("Pause").find_child("FullscreenButton").grab_focus()
	root.borderless = true
	for wanted: String in args.slice(2):
		var sides := wanted.split("x")
		root.size = Vector2i(sides[0].to_int(), sides[1].to_int())
		for frame: int in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		print("%s %s: imagem %s, interface %s" % [args[1], wanted, image.get_size(), root.get_final_transform()])
		image.save_png(args[0].path_join("%s_%s.png" % [args[1], wanted]))
	quit(0)
