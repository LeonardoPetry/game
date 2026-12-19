# What a region does to the expedition beyond its map (docs/arquitetura.md,
# section 5): a region points to one of these, and the core asks which kind it
# is instead of asking which region it is in. Each mechanic is a subclass with
# the scene that shows it.
# Left out on purpose: the mechanics of the regions after the prototype (the
# Vale Mudo's sound, the Charco's ground), which arrive with their regions.
class_name RoadMechanicDef
extends Resource
