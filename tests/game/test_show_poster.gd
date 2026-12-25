# Card #171. The run, not the scene, owns the three pieces.
extends GutTest

const Playbill := preload("res://game/carriage/playbill.gd")


func test_the_bill_is_between_the_door_and_the_corner_in_the_walking_camera() -> void:
	var carriage := (load("res://game/carriage/carriage.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(carriage)
	var bill := carriage.get_node("Cabin/Playbill") as Playbill
	var eye := carriage.get_node("Walker/Eyes") as Camera3D
	var walker := carriage.get_node("Walker") as Node3D
	var distance := walker.position.z + eye.position.z - bill.position.z
	var half_height := distance * tan(deg_to_rad(eye.fov / 2))
	var half_size := Playbill.SIZE * 0.0005
	assert_gt(bill.position.x - half_size.x, 0.4, "overlaps the doorway")
	assert_lt(bill.position.x + half_size.x, 1.12, "overlaps the corner post")
	assert_lt(bill.position.x + half_size.x, half_height * 16.0 / 9.0)
	assert_lt(absf(bill.position.y - eye.position.y) + half_size.y, half_height)


func test_the_bill_rebuilds_from_the_run_and_resets_on_a_new_one() -> void:
	var previous := Game.rules
	var content := ContentDB.load_dir()
	Game.rules = RunRules.start(content, 1)
	var bill := Playbill.new()
	add_child_autofree(bill)
	assert_true(bill._pieces.is_empty())
	assert_eq((bill.mesh as QuadMesh).size, Playbill.SIZE * 0.001)
	for piece: StringName in [&"mask", &"page", &"rope"]:
		Game.rules.state.facts.record(FactTypes.FIND_COLLECTED, 1, {"stop": &"stop.test", "find": StringName("find.%s" % piece)})
		Game.state_changed.emit()
		assert_true(bill._pieces.has(piece))
	assert_eq(bill._pieces, Playbill.PIECES)
	var rebuilt := Playbill.new()
	add_child_autofree(rebuilt)
	assert_eq(rebuilt._pieces, Playbill.PIECES)
	Game.rules = RunRules.start(content, 2)
	Game.state_changed.emit()
	assert_true(bill._pieces.is_empty())
	Game.rules = previous


func test_the_portuguese_copy_fits_the_printed_areas() -> void:
	var translation := load("res://i18n/pt_BR.po") as Translation
	for key: String in Playbill.NAMES + ["playbill.title", "playbill.task", "playbill.finish"]:
		var line := String(translation.get_message(key))
		assert_false(line.is_empty(), key)
		var name_slot := Playbill.NAMES.has(key)
		var size := 36 if name_slot else (78 if key == "playbill.title" else 44)
		var width := Playbill.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		assert_lt(width, 184.0 if name_slot else 574.0, key)
