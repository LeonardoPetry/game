# The player stops at a post of the cabin (card #87; docs/arquitetura.md,
# section 7): the door, the window, the periscope or the hatch. The camera locks
# there and the cursor is freed. The post is run state, not the camera's,
# because the rules need to know where the player was when the lightning fell.
# Left out on purpose: whether something at the post can be used now (a door
# with nobody knocking, a hatch away from a stop); the cards of each post decide.
class_name EnterPost
extends Command

var post: StringName


func _init(id: StringName) -> void:
	post = id
