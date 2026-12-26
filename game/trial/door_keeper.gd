# Whoever stays inside minding the door while the player is down at the broken cart
# (card #216, on trial), and the door turned round: the player knocks, and is treated
# as they treated this one. One was let in at once and nothing is known of them; the
# other was asked, lit and made to wait, and something was seen of them.
# An impostor puts the light in the window out some time before betraying, and
# betrays only after it: whoever comes back early finds the door honest. The betrayal
# asks for the best find through the gap, or keeps the player waiting; the door always
# opens in the end.
# Left out on purpose: reading how they were treated from the run's facts. Here it is
# drawn, and told as the player chooses; in the game the player will have done it.
class_name DoorKeeper
extends RefCounted

enum Step { NONE, ANSWER, QUESTION, LIGHT, WAIT, PASS, OPEN }

const ANSWER_SECONDS := 2.5
const LIGHT_SECONDS := 3.0
const WAIT_SECONDS := 12.0
const WRONG_SECONDS := 9.0
const KEPT_SECONDS := 15.0
## How long after the player goes down the impostor's light goes out.
const SIGN_AFTER := Vector2(35.0, 60.0)
## Chances that the impostor is the one let in at once, and the one put through it;
## what is left, neither.
const KIND_IMPOSTOR := 0.4
const HARSH_IMPOSTOR := 0.35
const QUESTIONS: Array[String] = ["ui.trial.asked.from", "ui.trial.asked.alone", "ui.trial.asked.name"]
const SEEN_IN_IMPOSTOR: Array[String] = ["ui.trial.seen.eyes", "ui.trial.seen.breath", "ui.trial.seen.story"]
## Of a human too: nothing, or something as odd.
const SEEN_IN_HUMAN: Array[String] = ["ui.trial.seen.nothing", "ui.trial.seen.nothing", "ui.trial.seen.blinks", "ui.trial.seen.stammers"]
const PASS_IT := 0
const KEEP_IT := 1

var visitor: StringName
var impostor := false
var harsh := false
## Which of QUESTIONS the player asked them.
var asked := 0
## What the player saw of them, as a translation key.
var seen := "ui.trial.seen.unchecked"
var sign_after := INF
## The sign: the light in the window is out.
var light_out := false
var step := Step.NONE
## What they say now, as a translation key.
var line := ""
## They asked for the best find and got it.
var takes_find := false

var _minded := 0.0
var _left := 0.0
var _coming: Array[Step] = []
var _with_finds := false


static func draw(ids: Array[StringName], rng: RandomNumberGenerator) -> Array[DoorKeeper]:
	var harsh_one := rng.randi_range(0, 1)
	var roll := rng.randf()
	var keepers: Array[DoorKeeper] = []
	for index: int in 2:
		var keeper := DoorKeeper.new()
		keeper.visitor = ids[index]
		keeper.harsh = index == harsh_one
		keeper.impostor = (roll >= KIND_IMPOSTOR and roll < KIND_IMPOSTOR + HARSH_IMPOSTOR) if keeper.harsh else roll < KIND_IMPOSTOR
		keeper.asked = rng.randi_range(0, QUESTIONS.size() - 1)
		if keeper.harsh:
			var pool := SEEN_IN_IMPOSTOR if keeper.impostor else SEEN_IN_HUMAN
			keeper.seen = pool[rng.randi_range(0, pool.size() - 1)]
		if keeper.impostor:
			keeper.sign_after = rng.randf_range(SIGN_AFTER.x, SIGN_AFTER.y)
		keepers.append(keeper)
	return keepers


## Time with the player down there.
func mind(delta: float) -> void:
	_minded += delta
	if _minded >= sign_after:
		light_out = true


func knock(with_finds: bool) -> void:
	_with_finds = with_finds
	_coming.clear()
	if harsh:
		_coming.assign([Step.QUESTION, Step.LIGHT, Step.WAIT])
	else:
		_coming.assign([Step.ANSWER])
	if impostor and light_out:
		_coming.append(Step.PASS)
	_coming.append(Step.OPEN)
	_next()


## `lit` is whether the player's lantern is on their face, turned to the door.
func advance(delta: float, lit: bool) -> void:
	match step:
		Step.ANSWER, Step.WAIT:
			_left -= delta
		Step.LIGHT:
			_left = _left - delta if lit else LIGHT_SECONDS
		_:
			return
	if _left <= 0.0:
		_next()


## The translation keys of what the player may answer now.
func options() -> Array[String]:
	match step:
		Step.QUESTION:
			return QUESTIONS
		Step.PASS:
			return ["ui.trial.pass_it", "ui.trial.keep_it"]
	return []


func right_answer() -> int:
	return asked


func answer(index: int) -> void:
	if index < 0 or index >= options().size():
		return
	if step == Step.QUESTION and index != asked:
		_wait(WRONG_SECONDS, "ui.trial.says.wrong")
	elif step == Step.PASS and index == KEEP_IT:
		_wait(KEPT_SECONDS, "ui.trial.says.kept")
	else:
		takes_find = step == Step.PASS
		_next()


func _next() -> void:
	step = _coming.pop_front()
	match step:
		Step.ANSWER:
			_left = ANSWER_SECONDS
			line = "ui.trial.says.answer"
		Step.QUESTION:
			line = "ui.trial.says.question"
		Step.LIGHT:
			_left = LIGHT_SECONDS
			line = "ui.trial.says.light"
		Step.WAIT:
			_wait(WAIT_SECONDS, "ui.trial.says.wait")
		Step.PASS:
			line = "ui.trial.says.pass"
			if not _with_finds:
				_wait(KEPT_SECONDS, "ui.trial.says.stuck")
		Step.OPEN:
			line = "ui.trial.says.open"


func _wait(seconds: float, says: String) -> void:
	step = Step.WAIT
	_left = seconds
	line = says
