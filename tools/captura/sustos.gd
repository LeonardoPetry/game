# Pictures of the scares of the run (card #207, game/scares/) as the player meets them,
# to judge a change by eye. Run it as tools/captura/perseguicao.gd is, through
# tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/sustos.gd -- <pasta> <visitante> <janela|lente|banco|braco|escotilha>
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
		push_error("uso: -- <pasta> <visitante> <janela|lente|banco|braco|escotilha>")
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
	if args[2] == "banco":
		_game.rules.state.visitors[StringName(args[1])].place = &"inside"
		_game.submit(load("res://core/commands/choose_traveller.gd").new(StringName(args[1]), &"inside"))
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
	elif args[2] == "banco":
		await _on_the_bench()
	elif args[2] == "escotilha":
		await _the_hatch(StringName(args[1]))
	elif args[2] == "braco":
		await _the_arm(StringName(args[1]))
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


# Each way they may be found: as they were, staring, at the other end, on their feet.
func _on_the_bench() -> void:
	for index: int in 4:
		_walker.angles = Vector2(0.0, 0.0)
		await _frames(4)
		if index > 0:
			_scares.restless.send(RandomNumberGenerator.new())
			_scares.restless.way = index - 1
			for step: int in 20:
				_scares.restless.advance(0.1, true)
		_walker.angles = Vector2(-0.15, PI)
		for frame: int in 60:
			_scares.restless.advance(0.0, true)
			await process_frame
		await _shot("%d" % index)
		_scares.restless.quiet()


# The hand on its way to the lantern in the player's, from the window beside them.
func _the_arm(who: StringName) -> void:
	_walker.angles = Vector2(0.0, PI)
	_scares.window.send(who)
	await _frames(2)
	_scares.window._come(false)
	_scares.window._there = 13.0
	var way: Vector3 = WINDOW_AT - _walker.eyes.global_position
	_walker.angles = Vector2(-0.2, atan2(-way.x, -way.z))
	for index: int in 9:
		for frame: int in 18:
			_scares.window._seen = -1.0
			_scares.window.advance(1.0 / 60.0, true)
			await process_frame
		await _shot("%d" % index)


# The lid shoved up, and the face that hangs in, from under the hatch.
# RoofWalker.Doing by its numbers: 1 walks, 2 shoves, 3 hangs in.
func _the_hatch(who: StringName) -> void:
	var roof: Node3D = _scares.roof
	_walker.angles = Vector2(0.75, 0.0)
	roof.send(who)
	for index: int in 9:
		if index == 0:
			while roof.doing == 1:
				roof.advance(1.0 / 60.0)
		for frame: int in (75 if roof.doing == 2 else 8):
			roof.advance(1.0 / 60.0)
			if roof.doing == 3 and roof._until == 0.0:
				break
		await _frames(3)
		await _shot("%d" % index)
