# A rumor about a point of a map (docs/brainstorm.md, "Mapa"): heard at the
# refuge, it becomes a note on the map and reveals the point. Rumors can lie:
# whether this one is true is drawn per run, when the carriage first enters the
# region, and never shown to the player.
# Left out on purpose: what a true rumor puts at its point, which the stops
# card (#55) reads from the RegionInstance.
class_name RumorDef
extends Resource

## Stable id, "rumor." prefix.
@export var id: StringName
## The note written on the map, a whole sentence (docs/arquitetura.md, 10).
@export var note_key: String
## The point the rumor is about.
@export var node: MapNodeDef
## Chance of being drawn as true in a run.
@export_range(0.0, 1.0) var true_chance: float = 0.5
