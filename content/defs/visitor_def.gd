# A visitor as content defines it (docs/arquitetura.md, sections 3 and 5): what
# never changes between runs. The nature is drawn per run into a
# VisitorInstance. Text fields hold translation keys, never text. The
# personality is fixed (docs/brainstorm.md, "O lado individual de cada
# visitante"): patience, a sore point and quirks, and the portrait seen through
# the gap (card #44). Voice and what makes them open up arrive with their cards.
class_name VisitorDef
extends Resource

## Stable id, "visitor." prefix; never renamed once a save or fact uses it.
@export var id: StringName
@export var name_key: String
@export var greeting_key: String
## Chance of being drawn as an impostor at the start of each run.
@export_range(0.0, 1.0) var impostor_chance: float = 0.5
## Temperament: the patience spent on investigation before the visitor gives
## up (a human leaves, an impostor forces the door).
@export_range(1, 20) var patience: int = 5
## The action that costs double with this visitor, like the lantern in the face
## of the wounded. Optional.
@export var sore_point: InvestigationDef
## Manias: tells this person shows although human (a stutter, blinking a lot).
## The false tells of the brainstorm; an impostor imitating them does not copy
## them, which is what makes rumors about them worth something.
@export var quirks: Array[TellDef] = []
## Who is seen through the gap. Optional for the catalog, so the core tests need
## no images; every visitor of the game has one (tests/content/test_catalog.gd).
@export var portrait: PortraitDef
