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
	_out = args[0].path_join("%s_%s" % [args[2], args[1].get_slice(".", 1)])
	DisplayServer.window_set_size(Vector2i(960, 540))
	await process_frame
	var trial: Node = load("res://game/trial/trial.tscn").instantiate()
	root.add_child(trial)
	trial._posts.drives_mouse = false
	trial._main.find_child("Pause", true, false).free()
	trial._spy = StringName(args[1])
	var scares: Node = trial._scares
	var walker: Node = trial._walker
	await create_timer(3.0).timeout
	if args[2] == "janela":
		walker.angles = Vector2(0.0, PI)
		await create_timer(0.3).timeout
		trial._until_spy = 0.0
		await create_timer(0.5).timeout
		scares.set(&"_until_tap", 99.0)
		# On the way to the face: still outside what counts as seen.
		var side := -1.0 if scares._left else 1.0
		walker.angles = Vector2(-0.05, -side * (PI * 0.5 - 0.62))
		scares.allowed = true
		await create_timer(0.1).timeout
		await _shot("1_espia")
		walker.angles = Vector2(-0.02, -side * (PI * 0.5 + 0.2))
		while scares.hush <= 0.0:
			await process_frame
		for index: int in 3:
			await create_timer(0.05 + 0.18 * index).timeout
			await _shot("2_bote_%d" % index)
		await create_timer(0.35).timeout
		await _shot("3_escuro")
		await create_timer(2.2).timeout
		await _shot("4_depois")
	else:
		trial._stage._ride_elapsed = 1000.0
		while trial.part != 1:
			await process_frame
		await create_timer(0.5).timeout
		trial._posts.enter(load("res://core/run/run_state.gd").POST_PERISCOPE)
		await create_timer(0.8).timeout
		await _shot("1_preto")
		while scares.hush <= 0.0:
			await process_frame
		for index: int in 3:
			await create_timer(0.05 + 0.18 * index).timeout
			await _shot("2_rosto_%d" % index)
		await create_timer(0.7).timeout
		await _shot("3_depois")
	quit(0)
