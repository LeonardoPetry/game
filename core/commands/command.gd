# A decision the screen asks the core to apply (docs/arquitetura.md, section 2).
# Commands are small data objects: the scene builds one and hands it to
# RunRules.submit, which checks it, applies the rules and records the facts.
# The simulator and the tests feed the core the same commands a player would.
class_name Command
extends RefCounted
