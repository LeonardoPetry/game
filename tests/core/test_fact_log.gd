# The fact log of docs/arquitetura.md, section 4: an append-only record of what
# happened, with a closed vocabulary of fact types.
extends GutTest


func test_records_a_fact_with_its_day_and_args() -> void:
	var log := FactLog.new()
	var fact := log.record(FactTypes.DOOR_OPENED, 2, {"visitor": &"visitor.hat_man"})
	assert_not_null(fact)
	assert_eq(log.size(), 1)
	assert_eq(fact.type, FactTypes.DOOR_OPENED)
	assert_eq(fact.day, 2)
	assert_eq(fact.args, {"visitor": &"visitor.hat_man"})


# The catalog and the save read FactTypes.ARGS for every known type, so a type
# added to ALL without its args would break both.
func test_every_fact_type_lists_its_args() -> void:
	assert_eq_deep(FactTypes.ARGS.keys(), Array(FactTypes.ALL))


func test_rejects_a_type_outside_the_vocabulary() -> void:
	var log := FactLog.new()
	var fact := log.record(&"door_kicked", 1)
	assert_null(fact)
	assert_eq(log.size(), 0)
	assert_push_error("door_kicked")


func test_a_recorded_fact_does_not_change_with_the_caller_dictionary() -> void:
	var log := FactLog.new()
	var args := {"visitor": &"visitor.hat_man"}
	var fact := log.record(FactTypes.DOOR_OPENED, 1, args)
	args["visitor"] = &"visitor.other"
	assert_eq(fact.args["visitor"], &"visitor.hat_man")


# REGRESSÃO — review of #34, finding 4: fields were public and entries() handed
# out the same Fact objects, so any screen could rewrite the history.
func test_a_recorded_fact_cannot_be_rewritten() -> void:
	var log := FactLog.new()
	log.record(FactTypes.DOOR_OPENED, 1, {"visitor": &"visitor.hat_man", "seen": {"tell": &"tell.no_breath"}})
	var fact := log.entries()[0]
	fact.day = 99
	fact.type = FactTypes.DOOR_HELD
	fact.args = {}
	assert_push_error("day cannot change")
	assert_push_error("type cannot change")
	assert_push_error("args cannot change")
	var args := fact.args
	args["visitor"] = &"visitor.other"
	(args["seen"] as Dictionary)["tell"] = &"tell.other"
	var stored := log.entries()[0]
	assert_eq(stored.day, 1)
	assert_eq(stored.type, FactTypes.DOOR_OPENED)
	assert_eq(stored.args, {"visitor": &"visitor.hat_man", "seen": {"tell": &"tell.no_breath"}})


func test_counts_by_type_and_by_args() -> void:
	var log := FactLog.new()
	log.record(FactTypes.DOOR_OPENED, 1, {"visitor": &"visitor.a"})
	log.record(FactTypes.DOOR_OPENED, 1, {"visitor": &"visitor.b"})
	log.record(FactTypes.DOOR_HELD, 1, {"visitor": &"visitor.a"})
	assert_eq(log.count(FactTypes.DOOR_OPENED), 2)
	assert_eq(log.count(FactTypes.DOOR_OPENED, {"visitor": &"visitor.a"}), 1)
	assert_eq(log.count(FactTypes.DOOR_HELD, {"visitor": &"visitor.b"}), 0)
	assert_eq(log.count(FactTypes.VISITOR_IGNORED), 0)


func test_entries_is_a_copy() -> void:
	var log := FactLog.new()
	log.record(FactTypes.REFUGE_RETURNED, 1)
	log.entries().clear()
	assert_eq(log.size(), 1)


func test_round_trips_through_primitives() -> void:
	var log := FactLog.new()
	log.record(FactTypes.DOOR_OPENED, 3, {"visitor": &"visitor.a"})
	log.record(FactTypes.REFUGE_RETURNED, 3)
	var back := FactLog.from_array(log.to_array())
	assert_eq(back.to_array(), log.to_array())
	assert_eq(back.count(FactTypes.DOOR_OPENED, {"visitor": &"visitor.a"}), 1)
