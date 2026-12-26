# The last page at the camp (card #211): it lay on earth of its own tone, and came
# some 15 s after the carriage with nothing to tell it. Now the wind drags it in
# while the carriage stands there, and keeps it beating against a crate.
# With the Feira's own content, through the Game autoload, put back after this file.
# Left out on purpose: how well it stands out, which is judged in captures.
extends GutTest

const ROAD := &"road.feira.gate_camp"
const CAMP := &"stop.feira.camp"
const PAGE := &"find.page"
const Portrait := preload("res://game/door/portrait.gd")

var _saved_content: ContentDB
var _saved_rules: RunRules
var _view: StopView
var _view_caller: StringName


func before_all() -> void:
	_saved_content = Game.content
	_saved_rules = Game.rules


func after_all() -> void:
	Game.content = _saved_content
	Game.rules = _saved_rules
	if _saved_rules != null and not _saved_rules.state_changed.is_connected(Game.state_changed.emit):
		_saved_rules.fact_recorded.connect(Game.fact_recorded.emit)
		_saved_rules.state_changed.connect(Game.state_changed.emit)


func before_each() -> void:
	Game.content = ContentDB.load_dir()
	Game.start_run(4)
	Game.submit(EnterRegion.new(&"region.feira"))
	Game.rules.state.regions[&"region.feira"].siege_stop = &"stop.feira.mask_theater"
	Ride.take(Game, ROAD)


func _look() -> void:
	_view = (load("res://game/stop/stop_view.tscn") as PackedScene).instantiate()
	# Time is driven by hand; what the wind drags runs on a tween of its own.
	_view.set_process(false)
	add_child_autofree(_view)
	watch_signals(_view)


# Whoever brought it is turned away, and leaves it behind.
func _turn_away() -> void:
	Game.submit(PassTime.new(Game.rules.state.next_knock - Game.rules.state.time_of_day))
	_view_caller = Game.rules.visitor_at_door()
	Game.submit(IgnoreVisitor.new(_view_caller))
	assert_has(Game.rules.finds_in_plain_sight(), PAGE)


# The door shows them go before the player is free to look out.
func _see_them_go() -> void:
	_view.wait_for_the_wind(Portrait.departure_seconds(Game.rules, _view_caller))


func _solid(id: StringName) -> Node3D:
	return _view._here._finds[id].get_node("Solid")


# REGRESSÃO — card #211: it popped up out of nothing, with the carriage there.
func test_the_wind_drags_the_page_in_while_the_carriage_stands_there() -> void:
	_look()
	assert_signal_not_emitted(_view, "find_blew_in")
	_turn_away()
	_see_them_go()
	assert_signal_emit_count(_view, "find_blew_in", 1)
	assert_gt(_solid(PAGE).position.length(), 2.0, "it popped up in its place")
	Game.submit(PassTime.new(1))
	assert_signal_emit_count(_view, "find_blew_in", 1, "it is told again at every change")
	await wait_seconds(StopModel.BLOWN_SECONDS + 0.3)
	assert_true(_solid(PAGE).transform.is_equal_approx(Transform3D.IDENTITY), "it does not come to rest in its place")


# REGRESSÃO — review of #211: it crossed the camp, and its caption showed, over the
# farewell of whoever left it.
func test_the_wind_waits_for_the_farewell() -> void:
	_look()
	_turn_away()
	var farewell := Portrait.departure_seconds(Game.rules, _view_caller)
	assert_gt(farewell, 1.0)
	_view.wait_for_the_wind(farewell - 0.5)
	assert_signal_not_emitted(_view, "find_blew_in")
	assert_false(_solid(PAGE).visible, "it is seen before it comes")
	_view.wait_for_the_wind(0.6)
	assert_signal_emit_count(_view, "find_blew_in", 1)
	assert_true(_solid(PAGE).visible)


# REGRESSÃO — review of #211: the hook lit up over the crate with the page still
# four metres away.
func test_the_hook_waits_for_the_wind_to_leave_it() -> void:
	_look()
	_turn_away()
	assert_false(_view.in_reach(PAGE))
	_see_them_go()
	assert_false(_view.in_reach(PAGE))
	await wait_seconds(StopModel.BLOWN_SECONDS + 0.3)
	assert_true(_view.in_reach(PAGE))


# REGRESSÃO — review of #211: each rope that slipped told the arrival again.
func test_what_the_rope_let_go_of_is_back_in_its_place() -> void:
	_look()
	_turn_away()
	_see_them_go()
	Game.fact_recorded.emit(Fact.new(FactTypes.FIND_LOST, 1, {"stop": CAMP, "find": PAGE}))
	Game.state_changed.emit()
	_view.wait_for_the_wind(60.0)
	assert_signal_emit_count(_view, "find_blew_in", 1)
	assert_eq(_solid(PAGE).position, Vector3.ZERO)
	assert_true(_solid(PAGE).visible)
	assert_true(_view.in_reach(PAGE))


func test_a_page_lying_there_when_the_carriage_comes_is_not_told() -> void:
	_turn_away()
	_look()
	assert_signal_not_emitted(_view, "find_blew_in")
	assert_eq(_solid(PAGE).position, Vector3.ZERO)


# On the way there, nothing is told: it is seen lying there at the arrival.
func test_a_page_that_shows_during_the_ride_is_not_told() -> void:
	_look()
	_view.stage = Riding.new()
	add_child_autofree(_view.stage)
	_turn_away()
	_see_them_go()
	assert_signal_not_emitted(_view, "find_blew_in")
	assert_eq(_solid(PAGE).position, Vector3.ZERO)
	assert_true(_solid(PAGE).visible)


func test_only_what_the_wind_takes_beats_in_it() -> void:
	_turn_away()
	_look()
	_view._here.add_finds([&"find.lamp_oil"] as Array[StringName], &"")
	assert_true(_in_the_wind(PAGE), "the page is still")
	assert_false(_in_the_wind(&"find.lamp_oil"), "the can beats in the wind")


func _in_the_wind(id: StringName) -> bool:
	for mesh: MeshInstance3D in _solid(id).find_children("*", "MeshInstance3D", true, false):
		var material := mesh.get_surface_override_material(0) as ShaderMaterial
		if material != null and material.shader == StopModel.WIND:
			return true
	return false


# REGRESSÃO — card #211: the page is the tone of the earth: the crate behind it is its dark ground.
func test_the_page_has_the_crate_right_behind_it() -> void:
	var stop := Game.content.stop(CAMP)
	var entry: StopFindDef = stop.finds.filter(func(e: StopFindDef) -> bool: return e.find.id == PAGE)[0]
	var plane := -stop.layers[0].distance + StopView.FIND_GAP
	var crate: StopPieceDef = stop.model.pieces.filter(func(p: StopPieceDef) -> bool: return p.model.resource_path.ends_with("/crate.glb"))[0]
	assert_almost_eq(crate.at.x, entry.model_at.x, 0.15)
	assert_between(plane - crate.at.y, 0.36, 0.55, "through the crate, or too far from it")


func test_who_plays_without_sound_reads_that_it_came() -> void:
	_look()
	var caption := JourneyCaption.new()
	caption.process_mode = Node.PROCESS_MODE_DISABLED
	caption.view = _view
	add_child_autofree(caption)
	assert_false(caption.visible)
	_view.find_blew_in.emit(Vector3.ZERO)
	assert_true(caption.visible)
	assert_eq(caption.text, JourneyCaption.PAPER_KEY)
	assert_ne(tr(JourneyCaption.PAPER_KEY), JourneyCaption.PAPER_KEY)


func test_the_game_wires_the_caption_to_the_view() -> void:
	var main := (load("res://game/main.tscn") as PackedScene).instantiate()
	var caption: JourneyCaption = main.get_node("Interface/JourneyCaption")
	assert_eq(caption.view, main.get_node("WorldView/World/Carriage/StopView"))
	main.free()


# A stage still riding to the stop, as far as the view asks it.
class Riding:
	extends Node3D

	var riding := true
	var traveled := 0.0

	func ride_left() -> float:
		return 5.0

	func make_room(_reach: float, _room: float) -> void:
		pass

	func keep_clear(_circles: Array[Array]) -> void:
		pass

	func light_up(_strike: float) -> void:
		pass

	func earth_of_stops(_ends: PackedVector4Array, _tones: PackedVector3Array, _presences: PackedFloat32Array) -> void:
		pass
