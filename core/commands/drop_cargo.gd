class_name DropCargo
extends Command

## -1 leaves the incoming object behind.
var slot: int


func _init(index: int) -> void:
	slot = index
