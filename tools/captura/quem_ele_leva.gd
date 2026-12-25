# Pictures of the Apresentador waiting at the carriage and of who he takes (card
# #160), to judge a change by eye: the hand as it comes in, the list, the beats of
# the scene from the bench and from the step, and the page of the player's own end.
# Opens a window; run it as tools/captura/estrada.gd is, best through
# tools/captura/oculto.py:
#   Godot --path <repo> -s <repo>/tools/captura/quem_ele_leva.gd -- <pasta>
extends SceneTree

const SEED := 5
const INSIDE := &"visitor.mother"
const ON_STEP := &"visitor.lamplighter"

var _out := ""
var _main: Node
var _game: Node


func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _submit(command: String, args: Array = []) -> void:
	if not _game.submit(load("res://core/commands/%s.gd" % command).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % command)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % name))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("uso: -- <pasta>")
		quit(1)
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(960, 540))
	_game = root.get_node("Game")
	await _reach()
	await create_timer(1.5).timeout
	await _shot("1_ele_espera")
	await create_timer(4.5).timeout
	await _shot("2_quase_no_fim")
	_submit("point_out", [INSIDE])
	await _film("3_banco", [1.3, 2.4, 3.3, 5.0, 6.5])
	await _reach()
	await create_timer(1.0).timeout
	_submit("point_out", [ON_STEP])
	await _film("4_estribo", [1.3, 2.3, 4.0, 5.5])
	await _reach()
	await create_timer(11.5).timeout
	await _shot("5_levou_o_jogador")
	quit(0)


# A new game on a road of the second expedition, the first in which he gets there,
# with one inside and one on the step, and him at the carriage.
func _reach() -> void:
	paused = false
	if _main != null:
		_main.free()
	_game.start_run(SEED)
	_submit("enter_region", [&"region.feira"])
	_submit("return_to_refuge")
	for rider: Array in [[INSIDE, &"inside"], [ON_STEP, &"on_step"]]:
		_game.rules.state.visitors[rider[0]].place = &"inside"
		_submit("choose_traveller", rider)
	_submit("enter_region", [&"region.feira"])
	_submit("travel_road", [&"road.feira.gate_mask_theater"])
	_game.rules.state.next_knock = -1
	_main = load("res://game/main.tscn").instantiate()
	_main.get_node("Posts").drives_mouse = false
	root.add_child(_main)
	_main.find_child("Pause", true, false).free()
	_main.get_node("WorldView/World/Carriage/Walker").global_position = Vector3(0.0, 0.0, 0.9)
	await create_timer(1.0).timeout
	_game.rules.state.pursuit.come(1)


func _film(name: String, at: Array) -> void:
	var before := 0.0
	for second: float in at:
		await create_timer(second - before).timeout
		before = second
		await _shot("%s_%0.1fs" % [name, second])
