class_name ChooseGraft
extends Command

const LAMP := &"lamp"
const GLOVE := &"glove"
const NONE := &"none"
const OPTIONS: Array[StringName] = [LAMP, GLOVE, NONE]

var token: StringName


func _init(item: StringName) -> void:
	token = item
