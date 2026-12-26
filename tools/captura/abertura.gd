# Pictures of how a run begins, from the player's own eyes (card #181): the dark, the light
# that finds the playbill first, and the cabin after it. Run as estrada.gd, through
# tools/captura/oculto.py:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/abertura.gd -- <pasta>
# Left out on purpose: the way there of the eyes, which only the player moves.
extends SceneTree

const AT: Array[float] = [0.3, 1.2, 2.0, 2.8, 3.6, 4.6, 9.0]


func _initialize() -> void:
	create_timer(40.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("uso: -- <pasta>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(960, 540))
	DirAccess.make_dir_recursive_absolute(args[0])
	var main: Node = load("res://game/main.tscn").instantiate()
	for posts: Node in main.find_children("*", "", true, false):
		if &"drives_mouse" in posts:
			posts.drives_mouse = false
			# A controller left plugged in reaches even a hidden desktop.
			posts.set_process_unhandled_input(false)
	root.add_child(main)
	main.find_child("Pause", true, false).free()
	main.get_node("WorldView/World/Carriage/Walker").process_mode = Node.PROCESS_MODE_DISABLED
	var passed := 0.0
	for index: int in AT.size():
		while passed < AT[index]:
			await process_frame
			passed += root.get_process_delta_time()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join("%d_%.1fs.png" % [index + 1, AT[index]]))
	quit(0)
