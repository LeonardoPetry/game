# One of RunRules.meals(), tied to the expedition that asked for it.
class_name FeedCarriage
extends Command

var expedition: String
var offer: String
var delegate: bool


func _init(trip: String, payment: String, confirmed := false) -> void:
	expedition = trip
	offer = payment
	delegate = confirmed
