# Pictures of the carriage's grafts (card #165, game/carriage/cabin_grafts.gd) in the
# cabin, in each of their states, to judge a change by eye. Run it as
# tools/captura/perseguicao.gd is, through tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/enxertos.gd -- <pasta> <lamp|glove>
extends SceneTree

const SEED := 5
## Where the player stands and what they look at: the first near, the second from
## the middle of the cabin.
const VIEWS := {
	"lamp": [[Vector3(-0.35, 0.0, 0.15), Vector3(-0.88, 1.5, -0.94)], [Vector3(0.1, 0.0, 1.3), Vector3(-0.4, 1.4, -0.94)]],
	"glove": [[Vector3(0.15, 0.0, 0.35), Vector3(0.72, 1.62, -0.45)], [Vector3(-0.2, 0.0, 1.4), Vector3(0.6, 1.55, -0.4)]],
}

var _out := ""
var _game: Node


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "_%s.png" % name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not VIEWS.has(args[1]):
		push_error("uso: -- <pasta> <lamp|glove>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DirAccess.make_dir_recursive_absolute(args[0])
	_out = args[0].path_join(args[1])
	DisplayServer.window_set_size(Vector2i(960, 540))
	_game = root.get_node("Game")
	var main: Node = load("res://game/main.tscn").instantiate()
	main.get_node("Posts").drives_mouse = false
	root.add_child(main)
	await _frames(10)
	main.find_child("Pause", true, false).free()
	_game.start_run(SEED)
	_game.submit(load("res://core/commands/enter_region.gd").new(&"region.feira"))
	_game.rules.state.next_knock = -1
	_game.rules.graft = StringName(args[1])
	_game.state_changed.emit()
	var carriage: Node = main.get_node("WorldView/World/Carriage")
	var grafts: Node = carriage.get_node("Cabin/Grafts")
	# The run opens in the dark (card #181).
	await create_timer(9.0).timeout
	for view: int in 2:
		var walker: Node3D = carriage.get_node("Walker")
		walker.global_position = VIEWS[args[1]][view][0]
		await _frames(2)
		var way: Vector3 = VIEWS[args[1]][view][1] - walker.eyes.global_position
		walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
		_game.rules.eye_inward = false
		await _frames(50)
		await _shot("%d_espera" % view)
		if args[1] == "lamp":
			_game.rules.eye_inward = true
			await _frames(60)
			grafts._elapsed = 2.0
			await _frames(2)
			await _shot("%d_jogador" % view)
			continue
		grafts._kept = true
		for step: int in 3:
			while grafts._keeping < [0.2, 0.55, 0.9][step] or grafts._kept:
				await process_frame
			await _shot("%d_guarda%d" % [view, step])
	quit(0)
