# Pictures of the theater as the player sees it, to judge the show's end by eye (card
# #179): the playbill, the window, and the winch's lens with the curtain on its way down.
# Opens a window. Run by its full path, through tools/captura/oculto.py:
#   Godot --audio-driver Dummy --path <repo> -s <repo>/tools/captura/teatro.gd -- <pasta> <cena>
# cena: pecas (each piece going to the stage), pano (the rope), fim (the curtain falls) or
# troca (it falls with an impostor aboard).
# No game class is named here: a script run with -s compiles before the Game autoload is.
extends SceneTree

const STAGE := [&"mask", &"page", &"rope"]

var _out := ""
var _scene := ""
var _main: Node
var _game: Node


func _initialize() -> void:
	create_timer(110.0, true, false, true).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _command(name: String, args: Array = []) -> void:
	if not _game.submit(load("res://core/commands/%s.gd" % name).callv("new", args)):
		push_error("captura: o comando %s foi recusado" % name)


func _shot(name: String, seconds := 0.4) -> void:
	await create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_scene, name]))


# The third expedition, halted at the theater with the three pieces and some already lost.
func _at_theater(aboard: Dictionary) -> void:
	_game.start_run(5)
	var state: RunState = _game.rules.state
	for trip: int in 2:
		state.facts.record(FactTypes.REGION_ENTERED, 1, {"region": "region.feira"})
		state.facts.record(FactTypes.REFUGE_RETURNED, 1)
	for piece: StringName in STAGE:
		state.facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": "stop.test", "find": "find.%s" % piece})
	for lost: String in ["visitor.gravedigger", "visitor.mother", "visitor.lamplighter"]:
		state.visitors[StringName(lost)].place = VisitorInstance.LOST
		state.facts.record(FactTypes.RINGMASTER_TOOK, 1, {"visitor": lost, "place": "inside"})
	_command("enter_region", [&"region.feira"])
	for id: StringName in aboard:
		state.visitors[id].place = VisitorInstance.INSIDE
		state.visitors[id].nature = aboard[id]
		state.facts.record(FactTypes.DOOR_OPENED, 1, {"visitor": id})
	state.facts.record(FactTypes.ROAD_TAKEN, 1, {"road": "road.feira.to_wreck", "from": state.map_node, "lit": "yes"})
	state.map_node = &"map_node.feira.mask_theater"
	state.next_knock = RunState.NO_KNOCK


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_scene = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	seed(1)
	_game = root.get_node("Game")
	_at_theater({&"visitor.bride": &"impostor"} if _scene == "troca" else {&"visitor.bride": &"human"})
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	await create_timer(1.5).timeout
	await call("_%s" % _scene)
	quit()


func _pecas() -> void:
	await _shot("0_chegada")
	var view: Node = _main.find_child("StopView", true, false)
	view.raise_periscope()
	await _shot("0_periscopio")
	view.lower_periscope()
	for piece: StringName in STAGE:
		_command("set_piece", [piece])
		await _shot("1_%s" % piece, 1.2)


# The rope on the winch, at a few heights of the curtain.
func _pano() -> void:
	for piece: StringName in STAGE:
		_command("set_piece", [piece])
	var posts: Node = _main.get_node("Posts")
	posts.enter(RunState.POST_HATCH)
	await _shot("0")
	for teeth: int in [40, 60, 60]:
		_command("lower_curtain", [teeth])
		await _shot(str(_game.rules.state.curtain), 0.9)


# The last teeth, and the scene after them, by its own beats.
func _drop(beats: Array[float]) -> void:
	for piece: StringName in STAGE:
		_command("set_piece", [piece])
	_main.get_node("Posts").enter(RunState.POST_HATCH)
	_command("lower_curtain", [162])
	await _shot("0", 1.5)
	_command("lower_curtain", [14])
	var before := 0.0
	for beat: float in beats:
		await _shot("t%04.1f" % beat, beat - before)
		before = beat


func _fim() -> void:
	await _drop([1.2, 3.2, 5.5, 7.6, 8.8, 9.7, 13.5])


func _troca() -> void:
	await _drop([1.2, 2.6, 3.4, 5.5, 7.0, 10.5])
