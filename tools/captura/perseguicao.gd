# Pictures of the Apresentador on the road as the player sees him through the door
# (cards #158 and #159), to judge a change by eye: far, midway, near and bowing, and
# the dust his claps bring from the shut door. Opens a window; run it as
# tools/captura/estrada.gd is, best through tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/perseguicao.gd -- <pasta>
# With "sequencia" after the folder it takes no picture and plays the approach, a
# look, the bow and the end of it, to be recorded with --write-movie <arquivo>.avi
# (with sound) and compared with the same film muted.
extends SceneTree

const SEED := 5
const FRAMES_TO_SETTLE := 40

var _out := ""
var _main: Node
var _game: Node


func _initialize() -> void:
	create_timer(120.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _submit(command: String, args: Array = []) -> void:
	if not _game.submit(load("res://core/commands/%s.gd" % command).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % command)


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % name))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("uso: -- <pasta> [sequencia]")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(960, 540))
	_game = root.get_node("Game")
	_main = load("res://game/main.tscn").instantiate()
	_main.get_node("Posts").drives_mouse = false
	root.add_child(_main)
	await _frames(10)
	_main.find_child("Pause", true, false).free()
	_game.start_run(SEED)
	_submit("enter_region", [&"region.feira"])
	_submit("travel_road", [&"road.feira.gate_mask_theater"])
	# Nobody interrupts the pictures.
	_game.rules.state.next_knock = -1
	var posts: Node = _main.get_node("Posts")
	var walker: Node3D = _main.get_node("WorldView/World/Carriage/Walker")
	walker.global_position = Vector3(0.0, 0.0, -0.1)
	posts.use(_main.get_node("WorldView/World/Carriage").get_node("%LanternPick"))
	await _frames(FRAMES_TO_SETTLE * 2)
	if args.has("sequencia"):
		await _play(posts)
		quit(0)
		return
	for spot: Array in [["1_longe", 1800], ["2_normal", 900], ["3_meio", 400], ["4_perto", 100], ["5_na_porta", 15]]:
		_game.rules.state.pursuit.come(spot[1])
		# Each bow is shorter than the last: every picture is of a first one.
		_game.rules.state.pursuit.bows = 0
		await _frames(8)
		await _shot("%s_porta_fechada" % spot[0])
		posts.enter(&"door")
		await _frames(20)
		await _shot("%s_andando" % spot[0])
		await _frames(FRAMES_TO_SETTLE * 2)
		await _shot("%s_reverencia" % spot[0])
		posts.leave()
		await _frames(FRAMES_TO_SETTLE)
	quit(0)


func _play(posts: Node) -> void:
	_game.rules.state.pursuit.come(200)
	_game.rules.state.pursuit.bows = 2
	await create_timer(8.0).timeout
	posts.enter(&"door")
	await create_timer(9.0).timeout
	posts.leave()
	await create_timer(4.0).timeout
