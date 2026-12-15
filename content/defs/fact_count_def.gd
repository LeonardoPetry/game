# Holds when the number of facts of one type, filtered by their args, compares
# as asked with count. Example: door_opened with {"visitor": "visitor.hat_man"},
# AT_LEAST 1.
class_name FactCountDef
extends ConditionDef

enum Comparison { AT_LEAST, AT_MOST, EXACTLY }

## One of FactTypes.ALL.
@export var fact_type: StringName
## Arg name to the value the fact must carry; empty counts every fact of the type.
@export var filter: Dictionary = {}
@export var comparison := Comparison.AT_LEAST
@export var count: int = 1
