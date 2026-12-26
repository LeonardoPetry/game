# A visitor as content defines it (docs/arquitetura.md, sections 3 and 5): what
# never changes between runs. The nature is drawn per run into a
# VisitorInstance. Text fields hold translation keys, never text. The
# personality is fixed (docs/brainstorm.md, "O lado individual de cada
# visitante"): patience, a sore point and quirks, and the portrait seen through
# the gap (card #44), the conversation at the door with the opening the
# player's posture unlocks (cards #79 and #89), and the voice heard through the
# door (card #46).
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
## How they knock at the door (card #138), the same for a human and an impostor:
## it says who it is, never what. Optional for the catalog; every visitor of the
## game has one (tests/content/test_catalog.gd).
@export var knock: AudioStream
## How they knock at the limit of their patience, low on the door (card #198): the
## gravedigger's shovel. The same for a human and an impostor. Optional: whoever
## has none goes on with `knock`, only harder.
@export var last_knock: AudioStream
## The whole figure, seen on the bench when they ride inside (card #126).
## Optional: whoever has none yet rides unseen.
@export var body: BodyDef
## What they say at the refuge's fire once recruited (card #133), as translation
## keys, one at a time in this order, then again from the first. The same for a human
## and an impostor. Optional: whoever has none only sits there.
@export var fire_lines: Array[String] = []
## A personal aside on a quiet stretch of road. The same for either nature.
@export var bench_line_key: String
## What they say as they keep watch on the road behind (card #162), as translation
## keys: asked, then of nobody, of someone far and of someone near. The same for
## either nature. All four or none: whoever has none is not asked.
@export var lookout_answer_key: String
@export var lookout_nobody_key: String
@export var lookout_someone_key: String
@export var lookout_near_key: String
## What an impostor of this one leaves behind on the last night (card #50), as
## the translation key of the scene the morning shows. Optional: with none, the
## morning only says what they were.
@export var morning_key: String
## What the others tell of this one at the refuge's fire (card #130), as
## translation keys: the mania and the sore point as they are, and the lie about
## the mania, which only an impostor tells. All three or none.
@export var quirk_rumor_key: String
@export var sore_rumor_key: String
@export var lie_rumor_key: String
## What they say before anything else when they knock again in a later expedition (card
## #196), as translation keys, by what the player did the last time: raised the lantern
## at them, left them outside, never answered, gave them oil or an item. The human's and the
## impostor's alike; whoever was copied in between knows of none and says nothing of
## it. All four or none.
@export var again_lantern_key: String
@export var again_refused_key: String
@export var again_ignored_key: String
@export var again_given_key: String
## What they say when the player turns to talk with them (card #89): the first
## line of the conversation, and through its choices all the others. Optional
## for the catalog, as the portrait is, so the core tests may knock with no
## talk; every visitor of the game has one (tests/content/test_catalog.gd).
## Without one, asking and waiting are plaques of their own, as before #89.
@export var greeting: LineDef


func lookout_keys() -> Array[String]:
	return [lookout_answer_key, lookout_nobody_key, lookout_someone_key, lookout_near_key]


## Whether this one has the words to keep watch.
func can_keep_watch() -> bool:
	return not lookout_keys().has("")


func again_keys() -> Array[String]:
	return [again_lantern_key, again_refused_key, again_ignored_key, again_given_key]


## Whether the others have what to tell of this one. The catalog takes all three
## rumors or none (core/content_db.gd).
func has_rumors() -> bool:
	return quirk_rumor_key != "" and sore_rumor_key != "" and lie_rumor_key != ""
