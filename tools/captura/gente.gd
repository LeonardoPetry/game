# Pictures of the people outside the carriage (card #229): the crowd at both windows
# in the siege, and whoever rides on the step, by day, in a flash and in the dark.
# It also prints what a frame costs in each view, to compare before and after a change.
# Opens a window; run it as tools/captura/estrada.gd is, best through
# tools/captura/oculto.py:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/gente.gd -- <pasta> cerco [<id de quem vai no estribo>...]
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/gente.gd -- <pasta> estribo <id do visitante> [<id do segundo>]
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/gente.gd -- <pasta> subida <id de quem está> <id de quem sobe>
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/gente.gd -- <pasta> soltura <id do primeiro> <id de quem se solta, e depois cai>
extends SceneTree

const SEED := 5
const FRAMES_MEASURED := 90
## From where, which way (yaw, pitch) and how wide.
const VIEWS := {
	"posto": [Vector3(1.0, 1.2, 0.42), -56.0, 5.5, 48.0],
	"direita_de_pe": [Vector3(0.45, 1.2, 0.45), -80.0, -4.0, 70.0],
	"direita_perto": [Vector3(0.95, 1.2, 0.35), -35.0, -8.0, 70.0],
	"direita_banco": [Vector3(0.0, 0.95, 3.2), -20.0, 0.0, 60.0],
	"esquerda_de_pe": [Vector3(-0.35, 1.2, 0.3), 92.0, -4.0, 70.0],
	"esquerda_perto": [Vector3(-0.9, 1.2, 0.2), 90.0, -8.0, 70.0],
	"esquerda_de_lado": [Vector3(0.6, 1.2, 0.9), 72.0, -2.0, 60.0],
}
const OUTSIDE := {
	"fora": [Vector3(3.6, 0.9, -2.6), 133.0, -8.0, 55.0],
	"fora_lado": [Vector3(4.0, 0.7, -0.4), 90.0, 0.0, 50.0],
	"fora_esquerda": [Vector3(-3.6, 0.9, -2.2), -125.0, -8.0, 55.0],
	"fora_tras": [Vector3(1.6, 0.9, -4.0), 175.0, -6.0, 50.0],
}

var _out := ""
var _game: Node
var _world: SubViewport
var _camera: Camera3D


func _initialize() -> void:
	create_timer(150.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _submit(command: String, args: Array = []) -> void:
	if not _game.submit(load("res://core/commands/%s.gd" % command).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % command)


func _arrive() -> void:
	while _game.rules.on_road():
		_quiet()
		await process_frame
	await create_timer(0.5).timeout


# Nobody knocks and nobody comes after the carriage.
func _quiet() -> void:
	_game.rules.state.next_knock = RunState.NO_KNOCK
	_game.rules.state.pursuit = Pursuit.new()
	_game.rules.state.weather = RunState.WEATHER_DRY


func _shot(name: String, view: Array, flash := false) -> void:
	_camera.position = view[0]
	_camera.rotation = Vector3(deg_to_rad(view[2]), deg_to_rad(view[1]), 0.0)
	_camera.fov = view[3]
	_camera.make_current()
	for frame: int in 6:
		if flash:
			_world.get_node("Carriage/StopView")._since_strike = 0.0
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


# The mean of a frame's work, in milliseconds: the scripts, and the world drawn.
func _cost(name: String, view: Array) -> void:
	await _shot(name, view)
	var world := _world.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(world, true)
	var sums := Vector3.ZERO
	for frame: int in FRAMES_MEASURED + 10:
		await process_frame
		if frame >= 10:
			sums += Vector3(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(world), RenderingServer.viewport_get_measured_render_time_gpu(world))
	sums /= FRAMES_MEASURED
	var drawn := RenderingServer.viewport_get_render_info(world, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("CUSTO %s: scripts %.2f ms, cpu %.2f ms, gpu %.2f ms, %d desenhos" % [name, sums.x, sums.y, sums.z, drawn])


func _board(id: StringName) -> void:
	_game.rules.state.visitors[id].place = VisitorInstance.ON_STEP
	_game.fact_recorded.emit(_game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": id}))
	_game.state_changed.emit()


# The step moved by hand between two pictures, so each shows a moment, not a chance.
func _sequence(what: String, first: StringName, second: StringName) -> void:
	var riders: Node3D = _world.get_node("Carriage/StepRiders")
	riders.set_process(false)
	_board(first)
	riders._process(60.0)
	_board(second)
	if what == "subida":
		var tick := 0.0
		while riders._moves.has(first) or tick == 0.0:
			await _moment("subida_a_abre_lugar_%.1fs" % tick)
			tick += 0.4
			riders._process(0.4)
		riders._process(riders._coming[second] - riders.COMES_SECONDS)
		tick = 0.0
		while riders._coming.has(second):
			tick += 0.28
			riders._process(0.28)
			await _moment("subida_b_chega_%.2fs" % tick)
		return
	riders._process(60.0)
	# The first is on the strap now.
	for how: String in ["larga", "cai"]:
		if how == "cai":
			_board(second)
			riders._process(60.0)
			_board(first)
			riders._process(60.0)
			riders._process(60.0)
		var gone: StringName = riders._places.find_key(1)
		await _moment("soltura_%s_0_antes" % how)
		_game.rules.state.visitors[gone].place = VisitorInstance.LOST
		if how == "cai":
			_game.rules.state.facts.record(FactTypes.VISITOR_FELL, 1, {"visitor": gone})
		_game.state_changed.emit()
		for step: int in 3:
			riders._process(0.15)
			await _moment("soltura_%s_%d_a_vista" % [how, step + 1])
		_camera.position = VIEWS["posto"][0]
		_camera.rotation.y = PI * 0.5
		await process_frame
		riders._process(1.0)
		await _moment("soltura_%s_4_olhou_de_novo" % how)


func _moment(name: String) -> void:
	await _shot(name + "_fora", [Vector3(3.6, 1.1, 0.7), 62.0, -8.0, 50.0])
	await _shot(name + "_posto", VIEWS["posto"])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or args[1] not in ["cerco", "estribo", "subida", "soltura"]:
		push_error("uso: -- <pasta> cerco|estribo|subida|soltura [<id>...]")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(960, 540))
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Node = load("res://game/main.tscn").instantiate()
	for posts: Node in main.find_children("*", "", true, false):
		if &"drives_mouse" in posts:
			posts.drives_mouse = false
	root.add_child(main)
	for frame: int in 30:
		await process_frame
	main.find_child("Pause", true, false).free()
	_game = root.get_node("Game")
	_game.content = load("res://tests/helpers/old_ring.gd").content()
	_game.start_run(SEED)
	_world = main.get_node("WorldView/World")
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 400.0
	_world.get_node("Carriage").add_child(_camera)
	_submit("enter_region", [&"region.feira"])
	Engine.time_scale = 8.0
	await create_timer(8.5).timeout
	var riders := args.slice(2)
	var besieged := args[1] == "cerco"
	_game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.ferris_wheel"
	_quiet()
	_submit("travel_road", [&"road.feira.gate_camp"])
	await _arrive()
	if besieged:
		_submit("travel_road", [&"road.feira.ferris_wheel_camp"])
		await _arrive()
	Engine.time_scale = 1.0
	if args[1] in ["subida", "soltura"]:
		await _sequence(args[1], StringName(riders[0]), StringName(riders[1]))
		quit(0)
		return
	for id: String in riders:
		_game.rules.state.visitors[StringName(id)].place = VisitorInstance.ON_STEP
		_game.rules.state.facts.record(FactTypes.VISITOR_CLIMBED, 1, {"visitor": StringName(id)})
	_game.state_changed.emit()
	await create_timer(1.0).timeout
	var tag := "cerco" if besieged else String(riders[0]).get_extension()
	if riders.size() > (0 if besieged else 1):
		tag += "_com_" + String(riders[-1]).get_extension()
	for name: String in VIEWS:
		if besieged or not name.begins_with("esquerda"):
			if name in ["posto", "esquerda_de_pe"]:
				await _cost("%s_%s" % [tag, name], VIEWS[name])
			else:
				await _shot("%s_%s" % [tag, name], VIEWS[name])
	for name: String in OUTSIDE:
		await _shot("%s_%s" % [tag, name], OUTSIDE[name])
	var tried: Array[String] = ["posto"]
	if besieged:
		tried.append("esquerda_de_pe")
	for name: String in tried:
		await _shot("%s_%s_raio" % [tag, name], VIEWS[name], true)
	_game.rules.state.lantern_lit = false
	_game.state_changed.emit()
	await create_timer(3.0).timeout
	for name: String in tried:
		await _shot("%s_%s_escuro" % [tag, name], VIEWS[name])
		await _shot("%s_%s_escuro_raio" % [tag, name], VIEWS[name], true)
	quit(0)
