# A visitor as content defines it (docs/arquitetura.md, sections 3 and 5): what
# never changes between runs. The nature is drawn per run into a
# VisitorInstance. Text fields hold translation keys, never text. The
# personality is fixed (docs/brainstorm.md, "O lado individual de cada
# visitante"): patience, a sore point and quirks, and the portrait seen through
# the gap (card #44), and the questions of their script with the opening the
# player's posture unlocks (card #79), and the voice heard through the door
# (card #46).
class_name VisitorDef
extends Resource

## How the visitor takes the door held shut against them (card #94): the scene
## of the personality, the same for a human and an impostor.
const HELD_FORCES := &"forces"
const HELD_SAD := &"sad"
const HELD_BLAMES := &"blames"
const HELD_REACTIONS: Array[StringName] = [HELD_FORCES, HELD_SAD, HELD_BLAMES]

## Stable id, "visitor." prefix; never renamed once a save or fact uses it.
@export var id: StringName
@export var name_key: String
@export var greeting_key: String
## The most patience a visitor can have (the patience field's range).
const MOST_PATIENCE := 20

## Chance of being drawn as an impostor at the start of each run.
@export_range(0.0, 1.0) var impostor_chance: float = 0.5
## Temperament: the patience spent on investigation before the visitor gives
## up (a human leaves, an impostor forces the door).
## The range is MOST_PATIENCE's, written out because an export hint takes no
## constant: the contest reads the temper against it.
@export_range(1, 20) var patience: int = 5
## Temperament too (card #91): seconds of waiting at the door that wear one
## point of patience, a fraction a step at a time. 0: the time never wears this
## visitor, as before #91; every visitor of the game has a pace
## (tests/content/test_patience_catalog.gd).
@export_range(0.0, 600.0) var seconds_per_patience: float = 0.0
## One of HELD_REACTIONS. One who forces pushes back, and the player holds by
## pressing fast (HoldDoor.presses); the others only say their line and go.
@export var held_reaction: StringName = HELD_SAD
## What they say when the door is held against them.
@export var held_line_key: String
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
## How they sound through the door (card #46). Optional for the catalog, as the
## portrait is; every visitor of the game has one (tests/content/test_catalog.gd).
@export var voice: VoiceDef
## The script offered when the player asks, in this order. Empty: asking takes
## no question, as before card #79.
@export var questions: Array[QuestionDef] = []
## The question that joins the list, with no sign, while opening_condition
## holds over the facts of the current encounter. Asking it costs less
## (BalanceDef.opening_discount) and its answer is the longest line of the
## script. Optional, but set together with opening_condition.
@export var opening_question: QuestionDef
## Counted over this encounter only: investigated and question_asked facts of
## this visitor since they knocked (e.g. a welcome question and no lantern).
@export var opening_condition: ConditionDef
