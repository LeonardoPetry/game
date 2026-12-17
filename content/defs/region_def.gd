# A region as content defines it (docs/arquitetura.md, section 5): a chapter of
# the expedition, with its map. What each of its points holds and which of its
# rumors are true is drawn per run into a RegionInstance, the first time the
# carriage enters it (section 6).
# Left out on purpose: the road mechanic (RoadMechanicDef), the stage layers
# and the visitors of the region, which arrive with the roads (#48), the stops
# (#55) and the Feira (#49).
class_name RegionDef
extends Resource

## Stable id, "region." prefix.
@export var id: StringName
@export var name_key: String
@export var map: MapDef
