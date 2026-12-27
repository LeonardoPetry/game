# The edges of the curtain's balance (card #179; simulation/run_curtain_simulation.gd): alone
# and well played it can be won, badly played it is lost, and somebody aboard buys the time.
# The numbers are a Proposta for the playtest: a change of them that breaks one of these
# says which of the promises it broke.
extends GutTest

var _content: ContentDB


func before_all() -> void:
	_content = ContentDB.load_dir()


func test_alone_the_bursts_win_with_him_a_minute_away() -> void:
	var out := CurtainSimulator.play(_content, 60.0, CurtainSimulator.Winding.BURSTS, 0)
	assert_eq(out.ending, FactTypes.CURTAIN, "%.0f s, %.2f" % [out.seconds, out.lowest_share])


func test_nearer_only_looking_back_in_time_wins() -> void:
	assert_eq(CurtainSimulator.play(_content, 45.0, CurtainSimulator.Winding.BURSTS, 0).ending, FactTypes.PLAYER_TAKEN)
	assert_eq(CurtainSimulator.play(_content, 45.0, CurtainSimulator.Winding.BURSTS, 1).ending, FactTypes.CURTAIN)


func test_holding_on_without_a_care_loses_from_anywhere() -> void:
	for behind: float in [45.0, 92.0]:
		var out := CurtainSimulator.play(_content, behind, CurtainSimulator.Winding.HELD, 0)
		assert_eq(out.ending, FactTypes.PLAYER_TAKEN)
		assert_gt(out.yanks, 2)


func test_somebody_aboard_buys_the_time_with_themselves() -> void:
	var out := CurtainSimulator.play(_content, 30.0, CurtainSimulator.Winding.BURSTS, 0, 1)
	assert_eq(out.ending, FactTypes.CURTAIN)
	assert_eq(out.taken, 1)
