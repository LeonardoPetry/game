# Capture of the gap board (card #71; prancha.py builds the page). Runs the
# game's main scene with the final shader, opens the door's gap at each angle
# and saves the 480×270 screen in each state of the portrait's tells:
# breathing, blinking, the eye's shine under the raised lantern and the
# lightning with and without the shadow. It also counts, for each angle, the
# screen pixels each tell changes: the pixels that differ between two frames
# that only differ in that tell.
#
# One visitor at a time, in a catalog of that visitor plus the door's actions
# and balance (as tests/game/test_carriage_scene.gd), so the visitor is the one
# at the door. The angle goes straight into the door's hinge and the portrait's
# shader parameters are set by hand, with the carriage's and the portrait's
# _process off: every frame is exact, with no breathing or blink at random.
#
# Left out on purpose: being part of the game or of the gate. It lives in
# tools/, which Godot ignores, so it is run by its full path, with a window
# (without one Godot does not render):
#   Godot --path <repo> -s <repo>/tools/art_pipeline/prancha_fresta.gd -- <saida> <ângulos> [<visitantes>]
# The usual way is `python tools/art_pipeline prancha`.
extends SceneTree

const Carriage := preload("res://game/carriage/carriage.gd")
const MAIN_SCENE := "res://game/main.tscn"
const DOOR_CONTENT: Array[String] = ["res://content/door", "res://content/balance"]
const TRANSLATION := "res://i18n/pt_BR.po"
const DOOR_GAP := &"investigation.door_gap"
const LANTERN := &"investigation.lantern"
const SEED := 20261214
const SCREEN := Vector2i(480, 270)
## As prancha.py: one breath in this many frames, eyes shut in BLINK_FRAMES.
const ANIM_FRAMES := 16
const BLINK_FRAMES: Array[int] = [6, 7]
## portrait.gd: a breath lifts the head this many pixels of art.
const BREATH_RISE := 2.0
## Frames after a change before the screen shows it (the accent mask follows
## the world a frame later).
const SETTLE_FRAMES := 3

var _out := ""
var _game: Node
var _main: Node
var _carriage: Node3D
var _hinge: Node3D
var _lantern: Node3D
var _portrait: Node3D
var _figure: MeshInstance3D
var _shadow: MeshInstance3D
var _figure_material: ShaderMaterial
var _shadow_material: ShaderMaterial
var _backdrop_material: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		_fail("uso: -- <pasta de saída> <ângulos, como 10,14,26> [<ids de visitantes>]")
		return
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var angles := _angles(args[1])
	if angles.is_empty():
		_fail("nenhum ângulo válido em %s" % args[1])
		return
	_game = root.get_node("Game")
	TranslationServer.set_locale("pt_BR")
	var catalog := ContentDB.load_dir()
	if not catalog.errors.is_empty():
		_fail("o catálogo tem erros: %s" % "; ".join(catalog.errors))
		return
	var visitors := _visitors(catalog, args[2] if args.size() > 2 else "")
	if visitors.is_empty():
		_fail("nenhum visitante com retrato para capturar")
		return
	var entries: Array[Dictionary] = []
	for visitor: VisitorDef in visitors:
		entries.append(await _capture(visitor, angles))
	var manifest := {
		"angulo_atual": _current_angle(),
		"angulos": angles,
		"tela": [SCREEN.x, SCREEN.y],
		"visitantes": entries,
	}
	var file := FileAccess.open(_out.path_join("medidas.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()
	print("prancha: %d visitantes, %d ângulos em %s" % [entries.size(), angles.size(), _out])
	quit(0)


## The angles asked, the game's own and 0 (the shut door, the crop's reference).
func _angles(text: String) -> Array[int]:
	var found := {0: true, _current_angle(): true}
	for part: String in text.split(",", false):
		if not part.strip_edges().is_valid_int():
			return []
		var angle := part.strip_edges().to_int()
		if angle < 1 or angle > 89:
			return []
		found[angle] = true
	var angles: Array[int] = []
	angles.assign(found.keys())
	angles.sort()
	return angles


func _current_angle() -> int:
	return roundi(rad_to_deg(Carriage.GAP_ANGLE))


func _visitors(catalog: ContentDB, ids: String) -> Array[VisitorDef]:
	var chosen: Array[VisitorDef] = []
	var wanted := ids.split(",", false)
	for visitor: VisitorDef in catalog.visitors():
		if visitor.portrait != null and (wanted.is_empty() or wanted.has(String(visitor.id))):
			chosen.append(visitor)
	for id: String in wanted:
		if catalog.visitor(StringName(id)) == null:
			push_error("prancha: visitante %s não está no catálogo" % id)
	return chosen


func _capture(visitor: VisitorDef, angles: Array[int]) -> Dictionary:
	var defs: Array[Resource] = [visitor, visitor.portrait]
	for folder: String in DOOR_CONTENT:
		for file: String in ResourceLoader.list_directory(folder):
			defs.append(load(folder.path_join(file)))
	_game.content = ContentDB.from_defs(defs, load(TRANSLATION) as Translation)
	_game.start_run(SEED)
	await _open_main()
	_game.submit(Investigate.new(visitor.id, DOOR_GAP))
	_game.submit(Investigate.new(visitor.id, LANTERN))
	await _frames(SETTLE_FRAMES)
	_carriage.process_mode = Node.PROCESS_MODE_DISABLED
	_portrait.process_mode = Node.PROCESS_MODE_DISABLED

	var key := String(visitor.id).trim_prefix("visitor.")
	var metrics := {}
	for angle: int in angles:
		var tag := "%s_%02d" % [key, angle]
		var base := await _shot(angle, false, {})
		base.save_png(_out.path_join(tag + "_base.png"))
		if angle == 0:
			continue
		base.save_png(_out.path_join(tag + "_tela.png"))
		var m := {}
		m["figura_px"] = _diff(base, await _shot(angle, false, {}, false))
		m["respiracao_px"] = _diff(await _shot(angle, false, {&"rise": 0.0}), await _shot(angle, false, {&"rise": BREATH_RISE}))
		m["piscar_px"] = _diff(base, await _shot(angle, false, {&"eyes_shut": 1.0}))
		var raised := await _shot(angle, true, {})
		var shine := await _shot(angle, true, {&"shine": 1.0})
		shine.save_png(_out.path_join(tag + "_brilho.png"))
		m["brilho_px"] = _diff(raised, shine)
		var with_shadow := await _shot(angle, false, {&"flash": 1.0}, true, 1.0)
		var without := await _shot(angle, false, {&"flash": 1.0}, true, 0.0)
		with_shadow.save_png(_out.path_join(tag + "_relampago.png"))
		without.save_png(_out.path_join(tag + "_relampago_sem_sombra.png"))
		m["sombra_px"] = _diff(with_shadow, without)
		for i: int in ANIM_FRAMES:
			var rise := BREATH_RISE * (0.5 - 0.5 * cos(TAU * i / ANIM_FRAMES))
			var shut := 1.0 if BLINK_FRAMES.has(i) else 0.0
			var frame := await _shot(angle, false, {&"rise": rise, &"eyes_shut": shut})
			frame.save_png(_out.path_join("%s_anim_%02d.png" % [tag, i]))
		metrics[str(angle)] = m
		print("prancha: %s %s" % [tag, m])
	return {
		"chave": key,
		"id": String(visitor.id),
		"nome": TranslationServer.translate(visitor.name_key),
		"medidas": metrics,
	}


func _open_main() -> void:
	if _main != null:
		_main.queue_free()
		await process_frame
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(SETTLE_FRAMES)
	# Still grain: two frames that differ only in a tell differ only there.
	_main.get_node("WorldView").set(&"grain_interval", 0.0)
	_carriage = _main.get_node("WorldView/World/Carriage")
	var camera := _carriage.get_node("SeatedCamera") as Camera3D
	camera.process_mode = Node.PROCESS_MODE_DISABLED
	camera.rotation = Vector3.ZERO
	_hinge = _carriage.get_node("%DoorHinge")
	_lantern = _carriage.get_node("%Lantern")
	_portrait = _carriage.get_node("Portrait")
	_figure = _portrait.get_node("Figure")
	_shadow = _portrait.get_node("Shadow")
	_figure_material = _figure.material_override
	_shadow_material = _shadow.material_override
	_backdrop_material = (_portrait.get_node("Backdrop") as MeshInstance3D).material_override


## One frame of the screen. The portrait at the middle of a breath with open
## eyes unless `params` says otherwise; `shadow` is the shadow's share of the
## flash.
func _shot(angle: int, lantern_raised: bool, params: Dictionary, figure := true, shadow := 0.0) -> Image:
	_hinge.rotation.y = deg_to_rad(angle)
	_lantern.transform = (_carriage.get_node("%LanternRaised" if lantern_raised else "%LanternRest") as Node3D).transform
	var values := {&"rise": BREATH_RISE / 2.0, &"eyes_shut": 0.0, &"shine": 0.0, &"flash": 0.0}
	values.merge(params, true)
	for name: StringName in values:
		_figure_material.set_shader_parameter(name, values[name])
	_shadow_material.set_shader_parameter(&"strength", float(values[&"flash"]) * shadow)
	_backdrop_material.set_shader_parameter(&"flash", values[&"flash"])
	_figure.visible = figure
	_shadow.visible = figure
	await _frames(SETTLE_FRAMES)
	var image := root.get_texture().get_image()
	if image.get_size() != SCREEN:
		image.resize(SCREEN.x, SCREEN.y, Image.INTERPOLATE_NEAREST)
	return image


func _diff(a: Image, b: Image) -> int:
	var count := 0
	for y: int in a.get_height():
		for x: int in a.get_width():
			if not a.get_pixel(x, y).is_equal_approx(b.get_pixel(x, y)):
				count += 1
	return count


func _frames(count: int) -> void:
	for i: int in count:
		await RenderingServer.frame_post_draw


func _fail(message: String) -> void:
	printerr("prancha: " + message)
	quit(1)
