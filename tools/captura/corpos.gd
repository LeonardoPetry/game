# Pictures of a visitor's body on the bench, near and farther, to judge a
# change of model by eye (card #213). The one at the window of a siege comes out in
# tools/captura/estrada.gd, with "carousel". Opens a window; run it as that one is,
# best through tools/captura/oculto.py:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/corpos.gd -- <pasta> <id do visitante, ex.: visitor.gravedigger>
extends SceneTree

const SEED := 5
## Where the picture is taken from, from the rider's middle, and where to.
const VIEWS := {"perto": Vector3(0.25, 1.2, -0.75), "banco": Vector3(0.5, 1.45, -1.5)}

var _out := ""
var _game: Node


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _submit(command: String, args: Array = []) -> void:
	if not _game.submit(load("res://core/commands/%s.gd" % command).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % command)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("uso: -- <pasta> <id do visitante>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(960, 540))
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_game = root.get_node("Game")
	var who := StringName(args[1])
	_game.start_run(SEED)
	_submit("enter_region", [&"region.feira"])
	_submit("return_to_refuge")
	_game.rules.state.visitors[who].place = &"inside"
	_submit("choose_traveller", [who, &"inside"])
	_submit("enter_region", [&"region.feira"])
	_submit("travel_road", [&"road.feira.gate_mask_theater"])
	_game.rules.state.next_knock = -1
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	main.get_node("Posts").drives_mouse = false
	root.add_child(main)
	main.find_child("Pause", true, false).free()
	await create_timer(2.0).timeout
	var rider := main.find_child("BenchRiders", true, false).get_child(0) as Node3D
	# The world is drawn in a viewport of its own (WorldView).
	var from := main.get_node("WorldView/World").get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	main.get_node("WorldView/World").add_child(camera)
	camera.cull_mask = from.cull_mask
	camera.fov = 50.0
	for view: String in VIEWS:
		camera.global_position = rider.to_global(VIEWS[view])
		camera.look_at(rider.to_global(Vector3(0.0, 0.85 if view != "perto" else 1.0, -0.1)))
		camera.make_current()
		for frame: int in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [who.get_extension(), view]))
	quit(0)
