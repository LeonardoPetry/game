# Base of the condition tree of consequence rules (docs/arquitetura.md, section
# 4). Each kind of node is a subclass with data only; Conditions in core/rules/
# evaluates them, so content never holds behavior. StateCheck waits for the
# first state a rule needs to read.
class_name ConditionDef
extends Resource
