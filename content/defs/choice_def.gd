# One option of the player in the conversation at the door (card #89;
# docs/brainstorm.md, "O diálogo com os visitantes"): a line to say, a silence,
# ending the talk, or giving oil. It lives inside its visitor's .tres, in the
# line that offers it, and the catalog indexes it by id, which facts name.
# The tone is hidden from the player: it is what a visitor's opening counts, so
# the opening comes from the player's posture and never from a button (#79).
# A choice that costs patience is the action of its effect (asking for a line,
# waiting for a silence): it pays that action's price with its own cost and
# shows what that action shows. One that costs nothing is only talk: it pays
# nothing, shows no tell and does not count for the insistence, so a short
# reply does not wear out a visitor of little patience.
# Left out on purpose: giving an item, which waits for the hold (#58), and the
# impostor's distorted speech over the text: a line changes for an impostor only
# where its author wrote the slip (LineDef.slip_page_keys, card #192).
class_name ChoiceDef
extends Resource

const NEUTRAL := &"neutral"
const WELCOME := &"welcome"
const CONFRONT := &"confront"
const TONES: Array[StringName] = [NEUTRAL, WELCOME, CONFRONT]

## Say the line: asking, when it costs patience.
const SAY := &"say"
## Say nothing, the "…": waiting, when it costs patience (the plaque of card
## #90 before #89). Offered again after each silence.
const WAIT := &"wait"
## End the talk: the visitor stays at the door, waiting for the answer.
const END := &"end"
## Give the visitor oil from the lantern: they go away satisfied, human or
## impostor (a trade, oil for the risk).
const GIVE_OIL := &"give_oil"
const GIVE_ITEM := &"give_item"
const EFFECTS: Array[StringName] = [SAY, WAIT, END, GIVE_OIL, GIVE_ITEM]

## Stable id, never renamed: facts name it. "choice." prefix; the questions of
## the script before card #89 became choices and keep their "question." ids.
@export var id: StringName
## What the player says, as shown on the option.
@export var text_key: String
## Hidden from the player; one of TONES.
@export_enum("neutral", "welcome", "confront") var tone: String = "neutral"
## One of EFFECTS.
@export_enum("say", "wait", "end", "give_oil", "give_item") var effect: String = "say"
## Patience a line or a silence takes, before the sore point and the
## insistence. 0: free talk. Ending and giving cost none.
@export_range(0, 10) var patience_cost: int = 1
## What the visitor says next. A line needs one; a silence with none leaves the
## visitor's last line standing; giving oil may have one, said as they go.
@export var next: LineDef
## Offered only while this holds over the facts of the current encounter (the
## opening, #79). The option comes and goes with no sign. Optional.
@export var condition: ConditionDef
## Offered only while there is someone on the bench to accuse (card #194).
@export var about_bench := false
## Choosing it is the visitor opening up: it costs BalanceDef.opening_discount
## less, and its answer is the longest of the script. Needs a condition.
@export var opening := false
## The oil it gives, for GIVE_OIL. Offered only while the lantern has it.
@export_range(0, 20) var oil: int = 0
