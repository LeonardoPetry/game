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
# _process off, and the game's clock off too, so no lightning falls: every frame
# is exact, with no breathing, blink or flash at random.
#
# Left out on purpose: being part of the game or of the gate. It lives in
# tools/, which Godot ignores, so it is run by its full path, with a window
# (without one Godot does not render):
#   Godot --path <repo> -s <repo>/tools/art_pipeline/prancha_fresta.gd -- <saida> <ângulos> [<visitantes>]
# The usual way is `python tools/art_pipeline prancha`.
extends SceneTree

# The cabin's script by path, loaded at run time: a preload compiled it with
# this script, before the Game autoload exists, and every capture opened on
# "Identifier not found: Game".
const CARRIAGE_SCRIPT := "res://game/carriage/carriage.gd"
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
## A capture takes about 20 s. An error in the middle stops the coroutine but
## not Godot: past this, the script quits by itself, before prancha.py gives up.
const WATCHDOG_S := 240.0
## The nodes of the main scene the capture moves, by path from it.
const CARRIAGE := "WorldView/World/Carriage"
const NODES: Array[String] = [
	"WorldView", "Posts", CARRIAGE + "/Walker", CARRIAGE + "/Cabin/DoorSpot", CARRIAGE + "/Cabin/DoorHinge",
	CARRIAGE + "/Cabin/Lantern", CARRIAGE + "/Cabin/LanternRest", CARRIAGE + "/Cabin/LanternAtDoor",
	CARRIAGE + "/Portrait/Figure", CARRIAGE + "/Portrait/Shadow", CARRIAGE + "/Portrait/Backdrop",
]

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
## The scale of the game in the window at the last frame taken.
var _scale := 0


func _initialize() -> void:
	create_timer(WATCHDOG_S).timeout.connect(_fail.bind("passou de %d s: veja o erro acima" % WATCHDOG_S))
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		_fail("uso: -- <pasta de saída> <ângulos, como 10,14,26> [<ids de visitantes>]")
		return
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	# The final shader dithers at the window's resolution, so the counts depend
	# on the scale: 3×, the default window, unless the screen is smaller.
	DisplayServer.window_set_size(SCREEN * 3)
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
		var entry := await _capture(visitor, angles)
		if entry.is_empty():
			return
		entries.append(entry)
	var manifest := {
		"escala": _scale,
		"angulo_atual": _current_angle(),
		"angulos": angles,
		"tela": [SCREEN.x, SCREEN.y],
		"visitantes": entries,
	}
	var file := FileAccess.open(_out.path_join("medidas.json"), FileAccess.WRITE)
	if file == null:
		_fail("não deu para gravar em %s: %s" % [_out, error_string(FileAccess.get_open_error())])
		return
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
	return roundi(rad_to_deg(load(CARRIAGE_SCRIPT).get(&"GAP_ANGLE")))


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
	# A run begins with nobody at the door (card #134).
	_game.rules.state.visitors[visitor.id].knock_again()
	_game.state_changed.emit()
	if not await _open_main():
		return {}
	for action: StringName in [DOOR_GAP, LANTERN]:
		if not _game.submit(Investigate.new(visitor.id, action)):
			push_error("prancha: %s recusou %s" % [visitor.id, action])
			return {}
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


## False, after _fail, when the scene lacks a node the capture moves: a
## renamed node must stop the capture with its name, not leave Godot open.
func _open_main() -> bool:
	if _main != null:
		_main.queue_free()
		await process_frame
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	# The clock stays off: since card #90 a lightning falls as time passes, and
	# its flash would light a shot over the values set by hand.
	var clock := _main.get_node_or_null("Clock")
	if clock == null:
		_main.queue_free()
		_main = null
		_fail("a cena principal não tem mais Clock")
		return false
	clock.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(_main)
	await _frames(SETTLE_FRAMES)
	for path: String in NODES:
		if not _main.has_node(path):
			_fail("a cena principal não tem mais %s" % path)
			return false
	# Still grain: two frames that differ only in a tell differ only there.
	_main.get_node("WorldView").set(&"grain_interval", 0.0)
	_carriage = _main.get_node("WorldView/World/Carriage")
	# Since card #88 the gap is seen from the door's post, where the player
	# stands to look; the posts stay off, or they would catch the mouse and
	# stand the player up from a door the capture opens by hand.
	var posts := _main.get_node("Posts")
	posts.set(&"drives_mouse", false)
	posts.process_mode = Node.PROCESS_MODE_DISABLED
	# By call, not typed: this script compiles before the Game autoload exists,
	# and the walker's class would pull in scripts that name it.
	var walker := _carriage.get_node("Walker")
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	walker.call(&"lock_to", _carriage.get_node("%DoorSpot"))
	walker.call(&"place_eyes", 1.0)
	_hinge = _carriage.get_node("%DoorHinge")
	_lantern = _carriage.get_node("%Lantern")
	_portrait = _carriage.get_node("Portrait")
	_figure = _portrait.get_node("Figure")
	_shadow = _portrait.get_node("Shadow")
	_figure_material = _figure.material_override
	_shadow_material = _shadow.material_override
	_backdrop_material = (_portrait.get_node("Backdrop") as MeshInstance3D).material_override
	return true


## One frame of the screen. The portrait at the middle of a breath with open
## eyes unless `params` says otherwise; `shadow` is the shadow's share of the
## flash.
func _shot(angle: int, lantern_raised: bool, params: Dictionary, figure := true, shadow := 0.0) -> Image:
	_hinge.rotation.y = deg_to_rad(angle)
	_lantern.global_transform = (_carriage.get_node("%LanternAtDoor" if lantern_raised else "%LanternRest") as Node3D).global_transform
	var values := {&"rise": BREATH_RISE / 2.0, &"eyes_shut": 0.0, &"shine": 0.0, &"flash": 0.0}
	values.merge(params, true)
	for name: StringName in values:
		_figure_material.set_shader_parameter(name, values[name])
	_shadow_material.set_shader_parameter(&"strength", float(values[&"flash"]) * shadow)
	_backdrop_material.set_shader_parameter(&"flash", values[&"flash"])
	_figure.visible = figure
	_shadow.visible = figure
	await _frames(SETTLE_FRAMES)
	var window := root.get_texture().get_image()
	_scale = mini(window.get_width() / SCREEN.x, window.get_height() / SCREEN.y)
	return _game_picture(window)


## The game's 480×270 picture out of the window's. The window is whatever size
## the screen allowed, and the game sits in it at a whole scale, centred between
## black bars (stretch canvas_items, scale_mode integer): cut that box and bring
## it back to one pixel per game pixel, which is exact at a whole scale.
static func _game_picture(window: Image) -> Image:
	var size := window.get_size()
	var scale := mini(size.x / SCREEN.x, size.y / SCREEN.y)
	if scale < 1:
		return window
	var box := Rect2i((size - SCREEN * scale) / 2, SCREEN * scale)
	var picture := window.get_region(box)
	picture.resize(SCREEN.x, SCREEN.y, Image.INTERPOLATE_NEAREST)
	return picture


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
