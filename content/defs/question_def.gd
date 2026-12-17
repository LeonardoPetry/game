# One question of a visitor's script, offered when the player asks (card #79;
# docs/brainstorm.md, "O lado individual de cada visitante"). The tone is
# hidden from the player: it is what the visitor's opening condition counts,
# so the opening comes from the player's posture and never from a button.
# A question lives inside its visitor's .tres, where the author reads the whole
# script at once; the catalog indexes it by id like any other definition.
# Left out on purpose: questions shared between visitors and answers that change
# with the nature; an impostor imitates the person's script, and its tells come
# from the investigation, never from the text.
class_name QuestionDef
extends Resource

const NEUTRAL := &"neutral"
const WELCOME := &"welcome"
const CONFRONT := &"confront"
const TONES: Array[StringName] = [NEUTRAL, WELCOME, CONFRONT]

## Stable id, "question." prefix: facts name it, so it is never renamed.
@export var id: StringName
## What the player asks, as shown in the list.
@export var text_key: String
## What the visitor answers.
@export var answer_key: String
## Hidden from the player; one of TONES.
@export_enum("neutral", "welcome", "confront") var tone: String = "neutral"
