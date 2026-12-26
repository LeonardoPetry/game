# The watch's simulator (card #162), proved both ways: the game's numbers pass, and
# numbers that would give the impostor away do not.
extends GutTest

const SEED := 1

var _balance: BalanceDef
var _kept: Array[float]


# The catalog's resources are the engine's, shared by every test.
func before_each() -> void:
	_balance = ContentDB.load_dir().balance()
	_kept = [_balance.lookout_wrong_human, _balance.lookout_wrong_impostor]


func after_each() -> void:
	_balance.lookout_wrong_human = _kept[0]
	_balance.lookout_wrong_impostor = _kept[1]


func test_the_errors_alone_do_not_tell_an_impostor_for_sure() -> void:
	var report := LookoutSimulator.run_batch(ContentDB.load_dir(), SEED, LookoutSimulator.SHORT_BATCH)
	assert_true(report.passed(), report.summary())
	assert_gt(report.told[VisitorInstance.HUMAN], LookoutSimulator.SHORT_BATCH * 5)
	assert_eq(report.told[VisitorInstance.HUMAN], report.told[VisitorInstance.IMPOSTOR], "the words' pace tells the nature")
	assert_gt(report.wrong_share(VisitorInstance.IMPOSTOR), report.wrong_share(VisitorInstance.HUMAN))


func test_a_watch_that_gives_the_impostor_away_does_not_pass() -> void:
	# Not only an absurd one: an impostor wrong a little over half of the times is already too much.
	for wrong: Array in [[0.02, 0.9], [0.2, 0.55]]:
		_balance.lookout_wrong_human = wrong[0]
		_balance.lookout_wrong_impostor = wrong[1]
		var report := LookoutSimulator.run_batch(ContentDB.load_dir(), SEED, LookoutSimulator.SHORT_BATCH)
		gut.p(report.summary())
		assert_false(report.passed(), report.summary())
