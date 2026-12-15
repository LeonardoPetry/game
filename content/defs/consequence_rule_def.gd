# A consequence rule in data (docs/arquitetura.md, section 4): when its
# checkpoint is reached and its condition holds over the facts, it fires and the
# core records a rule_fired fact. Effects beyond that (scheduling an event, a
# warning, an ending) arrive with the cards that need them. A rule that should
# fire only once says so in its condition, with Not(FactCount(rule_fired)).
class_name ConsequenceRuleDef
extends Resource

## Stable id, "rule." prefix.
@export var id: StringName
## One of Checkpoints.ALL.
@export var checkpoint: StringName
@export var condition: ConditionDef
