# PROTOTYPE (card #199), not for main: pictures of the scares of the trial stretch as
# the player meets them. Run as estrada.gd, through oculto.py:
#   ... -s <repo>/tools/captura/sustos.gd -- <pasta> <visitante> <janela|lente>
extends SceneTree

var _out := ""


func _initialize() -> void:
	create_timer(50.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "_%s.png" % name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	_out = args[0].path_join("%s_%s" % [args[2].replace(",", "_"), args[1].get_slice(".", 1)])
	DisplayServer.window_set_size(Vector2i(960, 540))
	await process_frame
	var trial: Node = load("res://game/trial/trial.tscn").instantiate()
	root.add_child(trial)
	trial._posts.drives_mouse = false
	trial._main.find_child("Pause", true, false).free()
	trial._spy = StringName(args[1])
	var scares: Node = trial._scares
	scares.on = true
	var walker: Node = trial._walker
	await create_timer(3.0).timeout
	if args[2] == "teto":
		walker.global_position = trial._carriage.to_global(Vector3(0.5, 0.0, 0.75))
		trial.set_process(false)
		walker.angles = Vector2(0.75, 0.0)
		trial._roof.come(StringName(args[1]))
		trial._roof.doing = 2
		for open: float in [0.0, 0.2, 0.5, 0.85]:
			trial._roof.open = open
			trial._roof._until = 9.0
			trial._roof.advance(0.01)
			await _shot("%d" % int(open * 10.0))
		trial._roof._break_in()
		for index: int in 4:
			for step: int in 6:
				trial._roof.advance(0.03)
			await _shot("9%d" % index)
	elif args[2] == "pe":
		walker.global_position = trial._carriage.to_global(Vector3(-0.1, 0.0, 0.9))
		trial.set_process(false)
		var restless: Node = trial._restless
		walker.angles = Vector2(-0.1, 0.0)
		restless.advance(0.1)
		for way: int in 3:
			walker.angles = Vector2(-0.1, 0.0)
			await create_timer(0.3).timeout
			restless.allowed = true
			restless.way = way
			restless.hurry()
			for step: int in 30:
				restless.advance(0.1)
			walker.angles = Vector2(-0.12, PI)
			await create_timer(1.2).timeout
			await _shot("%d" % way)
			restless.undo()
	elif args[2] == "braco":
		walker.global_position = trial._carriage.to_global(Vector3(-0.35, 0.0, 1.9))
		trial.set_process(false)
		scares._who = StringName(args[1])
		scares.allowed = true
		scares._come(false)
		scares._there = 99.0
		walker.angles = Vector2(-0.12, -0.72 if args[1] == "visitor.bride" else -1.35)
		await create_timer(0.3).timeout
		for index: int in 8:
			for step: int in 24:
				scares._there += 1.0 / 60.0
				scares._grope(1.0 / 60.0)
				if scares._hand.is_finite():
					scares._move(scares._body, 1.0 / 60.0, 0.12)
			await _shot("%d" % index)
	elif args[2].begins_with("janela"):
		# janela<x>,<z>: where the player stands. A window at a time, a frame every 0.15 s.
		var at := args[2].trim_prefix("janela").split(",")
		walker.global_position = trial._carriage.to_global(Vector3(float(at[0]), 0.0, float(at[1])))
		trial._figure.visible = false
		var here: Vector3 = walker.eyes.global_position
		scares.window = 1
		scares._who = StringName(args[1])
		scares.allowed = true
		scares._come(float(at[0]) >= 0.0)
		scares._until_tap = 99.0
		for index: int in 8:
			var way: Vector3 = trial._carriage.to_global(Vector3(-1.225 if scares._left else 1.225, 1.1, 0.175)) - walker.eyes.global_position
			walker.angles = Vector2(atan2(way.y, Vector2(way.x, way.z).length()) - 0.08, atan2(-way.x, -way.z))
			await create_timer(0.06).timeout
			await _shot("%d" % index)
	else:
		trial._stage._ride_elapsed = 1000.0
		while trial.part != 1:
			await process_frame
		await create_timer(0.5).timeout
		trial._posts.enter(load("res://core/run/run_state.gd").POST_PERISCOPE)
		while scares.hush <= 0.0:
			await process_frame
		for index: int in 7:
			await create_timer(0.06).timeout
			await _shot("2_rosto_%d" % index)
	quit(0)
