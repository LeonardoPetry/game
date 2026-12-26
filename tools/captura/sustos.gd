# Pictures of the scares of the run (card #207, game/scares/) as the player meets them,
# to judge a change by eye. Run it as tools/captura/perseguicao.gd is, through
# tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/sustos.gd -- <pasta> <visitante> <janela|lente>
extends SceneTree

const SEED := 5
const WINDOW_AT := Vector3(1.225, 1.1, 0.175)

var _out := ""
var _game: Node
var _main: Node
var _scares: Node
var _walker: Node3D


func _initialize() -> void:
	create_timer(90.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _frames(count: int) -> void:
	for frame: int in count:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "_%s.png" % name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("uso: -- <pasta> <visitante> <janela|lente>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DirAccess.make_dir_recursive_absolute(args[0])
	_out = args[0].path_join("%s_%s" % [args[2], args[1].get_slice(".", 1)])
	DisplayServer.window_set_size(Vector2i(960, 540))
	_game = root.get_node("Game")
	_main = load("res://game/main.tscn").instantiate()
	_main.get_node("Posts").drives_mouse = false
	root.add_child(_main)
	await _frames(10)
	_main.find_child("Pause", true, false).free()
	_game.start_run(SEED)
	_game.submit(load("res://core/commands/enter_region.gd").new(&"region.feira"))
	_game.submit(load("res://core/commands/travel_road.gd").new(&"road.feira.gate_mask_theater"))
	_game.rules.state.next_knock = -1
	var carriage: Node = _main.get_node("WorldView/World/Carriage")
	_scares = carriage.get_node("Scares")
	_scares.set_process(false)
	_walker = carriage.get_node("Walker")
	_walker.global_position = Vector3(-0.1, 0.0, 0.9)
	_main.get_node("Posts").use(carriage.get_node("%LanternPick"))
	await _frames(60)
	if args[2] == "janela":
		await _at_the_window(StringName(args[1]))
	else:
		await _at_the_lens(StringName(args[1]))
	quit(0)


# They come while the back is turned, and the player turns to them.
func _at_the_window(who: StringName) -> void:
	_walker.angles = Vector2(0.0, PI)
	_scares.window.send(who)
	await _frames(2)
	_scares.window._come(false)
	var way: Vector3 = WINDOW_AT - _walker.eyes.global_position
	_walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z))
	for index: int in 9:
		for frame: int in 6:
			_scares.window.advance(1.0 / 60.0, true)
			await process_frame
		await _shot("%d" % index)


func _at_the_lens(who: StringName) -> void:
	_game.submit(load("res://core/commands/pass_time.gd").new(_game.rules.state.road_left))
	_game.rules.state.next_knock = -1
	await _frames(90)
	_main.get_node("Posts").enter(&"periscope")
	await _frames(10)
	_scares.lens.meet(who, _scares.view.get_viewport().get_camera_3d())
	for index: int in 9:
		for frame: int in 6:
			_scares.lens.advance(1.0 / 60.0)
			await process_frame
		await _shot("%d" % index)
