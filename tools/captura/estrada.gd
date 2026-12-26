# Pictures of the road and of the stops in 3D as the game draws them, to judge a
# change by eye (card #184). Opens a window (without one Godot does not render).
# Run by its full path, best through tools/captura/oculto.py, which keeps the
# window off the desktop in use:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/estrada.gd -- <pasta> <parada>
# With the Dummy audio: five games at once add up their wind into a roar.
# parada: estrada, wreck, people, mask_theater, carousel, ferris_wheel (com a seed 5, em cerco) ou
# camp. Um processo leva uns 15 s; rode dois ao mesmo tempo, não todos.
extends SceneTree

const SEED := 5
const ROUTES := {
	"estrada": ["to_wreck"],
	"wreck": ["to_wreck"],
	"people": ["to_people"],
	"mask_theater": ["gate_mask_theater"],
	"carousel": ["gate_mask_theater", "mask_theater_carousel"],
	"ferris_wheel": ["gate_camp", "ferris_wheel_camp"],
	"camp": ["gate_camp"],
}

var _out := ""
var _name := ""
var _camera: Camera3D


func _initialize() -> void:
	# By the wall clock: a road takes 45 s of the game's (card #156).
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _submit(command: String, args: Array) -> void:
	if not root.get_node("Game").submit(load("res://core/commands/%s.gd" % command).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % command)


# The road under way, to its end (card #156).
func _arrive() -> void:
	while root.get_node("Game").rules.on_road():
		await process_frame
	await create_timer(0.5).timeout


func _shot(name: String, at: Vector3, yaw: float, pitch: float, fov: float) -> void:
	_camera.global_position = at
	_camera.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0)
	_camera.fov = fov
	_camera.make_current()
	for frame: int in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_name, name]))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not ROUTES.has(args[1]):
		push_error("uso: -- <pasta> <%s>" % "|".join(ROUTES.keys()))
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_name = args[1]
	DisplayServer.window_set_size(Vector2i(960, 540))
	var main: Node = load("res://game/main.tscn").instantiate()
	# Someone may be working on this computer: the game's window takes neither
	# their mouse nor their keys.
	for posts: Node in main.find_children("*", "", true, false):
		if &"drives_mouse" in posts:
			posts.drives_mouse = false
	root.add_child(main)
	for frame: int in 30:
		await process_frame
	# Whoever is at the computer may press Esc on this window: no pause over the pictures.
	main.find_child("Pause", true, false).free()
	# The other stops are only on the maps of later expeditions (card #167): the old ring
	# gets there at once.
	if String(ROUTES[args[1]][0]).begins_with("gate_"):
		root.get_node("Game").content = load("res://tests/helpers/old_ring.gd").content()
	root.get_node("Game").start_run(SEED)
	var world: Node = main.get_node("WorldView/World")
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 400.0
	world.add_child(_camera)
	# The rides go eight times as fast: only the pictures matter here.
	_submit("enter_region", [&"region.feira"])
	Engine.time_scale = 8.0
	await create_timer(8.5).timeout
	if args[1] == "estrada":
		Engine.time_scale = 1.0
		await _shot("1_direita", Vector3(0.85, 1.2, 0.17), -90.0, 0.0, 70.0)
		await _shot("2_esquerda", Vector3(-0.85, 1.2, 0.17), 90.0, 0.0, 70.0)
		await _shot("3_porta", Vector3(0.0, 1.6, -2.2), 0.0, 0.0, 70.0)
		_submit("travel_road", [&"road.feira.to_wreck"])
		await create_timer(3.5).timeout
		await _shot("4_andando", Vector3(0.85, 1.2, 0.17), -75.0, 0.0, 70.0)
		# Where someone stands far off, and where a mask lies by the ruts.
		Engine.time_scale = 8.0
		await _arrive()
		Engine.time_scale = 1.0
		var stage: Node = root.find_child("RoadView", true, false).get_parent()
		for spot: Array in [["5_vulto", 31.0, -0.95, 75.0, 0.0], ["6_mascara", 33.0, -0.95, 90.0, -18.0], ["7_vulto", 124.0, 0.95, -105.0, 0.0]]:
			stage.traveled = spot[1]
			stage._slide()
			await _shot(spot[0], Vector3(spot[2], 1.2, 0.17), spot[3], spot[4], 60.0)
		quit(0)
		return
	for road: String in ROUTES[args[1]]:
		_submit("travel_road", [StringName("road.feira." + road)])
		await _arrive()
	Engine.time_scale = 1.0
	await _shot("1_janela", Vector3(1.0, 1.2, 0.42), -56.0, -8.0, 42.0)
	await _shot("2_cabine", Vector3(0.8, 1.2, 0.45), -65.0, 0.0, 70.0)
	var scope: Camera3D = world.get_node("Carriage/StopView/Mount/Periscope")
	_camera.cull_mask = scope.cull_mask
	await _shot("3_periscopio", scope.global_position, -45.0, -8.0, 50.0)
	# What is not in sight without a search is shown too: these are for the look.
	var painting: RefCounted = world.get_node("Carriage/StopView")._here
	for id: StringName in painting.stop.finds.map(func(entry: StopFindDef) -> StringName: return entry.find.id):
		if not painting._finds.has(id):
			painting.add_finds([id] as Array[StringName], &"")
		else:
			painting._shown_by[id].append(&"")
		var at: Vector3 = painting.root.global_transform * painting.spot_of(id)
		var back := (scope.global_position - at).normalized()
		var from := at + back * 1.9
		await _shot("4_" + String(id).get_slice(".", 1), from, rad_to_deg(atan2(back.x, back.z)), -rad_to_deg(asin(back.y)), 45.0)
	quit(0)
