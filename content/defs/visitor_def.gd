# A visitor as content defines it (docs/arquitetura.md, sections 3 and 5): what
# never changes between runs. The nature is drawn per run into a
# VisitorInstance. Text fields hold translation keys, never text. Portrait,
# personality and tells arrive with their cards.
class_name VisitorDef
extends Resource

## Stable id, "visitor." prefix; never renamed once a save or fact uses it.
@export var id: StringName
@export var name_key: String
@export var greeting_key: String
## Chance of being drawn as an impostor at the start of each run.
@export_range(0.0, 1.0) var impostor_chance: float = 0.5
