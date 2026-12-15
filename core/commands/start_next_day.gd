# A new day begins: whoever is not inside knocks again in a new encounter, and
# the day_start rules are checked.
# Left out on purpose: when a day ends. The flow controller (docs/arquitetura.md,
# section 7) sends this command, and the core accepts it at any time.
class_name StartNextDay
extends Command
