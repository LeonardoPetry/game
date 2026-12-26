# Pictures of the mouth in the cabin's floor (card #218, game/carriage/hungry_mouth.gd),
# in its two sizes, opening and biting, to judge a change by eye. Run it as
# tools/captura/perseguicao.gd is, through tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/boca.gd -- <pasta> <1|2>
extends SceneTree

const SEED := 5
## Where the player stands and what they look at.
const VIEWS := {
	"longe": [Vector3(0.1, 0.0, 1.5), Vector3(0.0, 0.0, -0.05)],
	"perto": [Vector3(0.0, 0.0, 0.7), Vector3(0.0, 0.0, -0.05)],
	"fora": [Vector3(0.6, -1.3, -4.5), Vector3(0.0, 0.0, -0.05)],
}

var _out := ""
var _game: Node
var _walker: Node3D


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "_%s.png" % name)


func _stand(view: String) -> void:
	_walker.set_physics_process(view != "fora")
	_walker.global_position = VIEWS[view][0]
	await _frames(2)
	var way: Vector3 = VIEWS[view][1] - _walker.eyes.global_position
	_walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	await _frames(20)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not ["1", "2"].has(args[1]):
		push_error("uso: -- <pasta> <1|2>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DirAccess.make_dir_recursive_absolute(args[0])
	_out = args[0].path_join("boca" + args[1])
	DisplayServer.window_set_size(Vector2i(960, 540))
	_game = root.get_node("Game")
	var main: Node = load("res://game/main.tscn").instantiate()
	main.get_node("Posts").drives_mouse = false
	root.add_child(main)
	await _frames(10)
	main.find_child("Pause", true, false).free()
	_game.start_run(SEED)
	var enter := load("res://core/commands/enter_region.gd")
	var back := load("res://core/commands/return_to_refuge.gd")
	for trip: int in args[1].to_int():
		if trip > 0:
			_game.submit(load("res://core/commands/feed_carriage.gd").new("1", "keepsake"))
		_game.submit(enter.new(&"region.feira"))
		# The maps only go forward (card #167): from no node of it, it may go back.
		_game.rules.state.map_node = &""
		_game.submit(back.new())
	if _game.rules.hunger == null:
		push_error("captura: a carruagem não pediu a refeição")
		quit(1)
		return
	var screen: Node = main.get_node("Interface/Hunger")
	screen.set_process(false)
	_walker = main.get_node("WorldView/World/Carriage/Walker")
	var mouth: Node = main.get_node("WorldView/World/Carriage/Cabin/Mouth")
	# The run opens in the dark (card #181).
	await create_timer(9.0).timeout
	# As who comes back sees it: the head went down by itself.
	await _shot("tela")
	screen.hide()
	# Without its screen it would shut.
	mouth.asking = true
	for view: String in VIEWS:
		await _stand(view)
		await _shot(view)
	await _stand("perto")
	for share: float in [0.0, 0.3, 0.6]:
		mouth.set_process(false)
		mouth._paint.set_shader_parameter(&"opening", share)
		await _frames(2)
		await _shot("abre%d" % int(share * 10))
	quit(0)
