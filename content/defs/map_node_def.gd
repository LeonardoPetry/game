# A point of a region's map (docs/brainstorm.md, "Mapa"): a place with a name
# and a spot in the drawing, with the stop the carriage makes there, if any. What
# the stop holds is drawn per run; the place itself never changes.
class_name MapNodeDef
extends Resource

## Stable id, "map_node." prefix.
@export var id: StringName
@export var name_key: String
## Where its point is on the map's sheet, in the sheet's units
## (game/map/map_paper.gd, SHEET), under the place's drawing.
@export var position: Vector2i
## The upper left corner of the rumor's slip of paper about this place, in the
## same units.
@export var note_position: Vector2i
## Which drawing of the map's sheet is this place's (tools/art_pipeline/
## map_sheet.py, in the order of its channels), or -1 with none.
@export_range(-1, 4) var drawing := -1
## What the carriage halts in front of here. None at the edge of the region.
@export var stop: StopDef
