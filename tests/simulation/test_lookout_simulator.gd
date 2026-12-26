# The watch's simulator (card #162), proved both ways: the game's numbers pass, and
# numbers that would give the impostor away do not.
extends GutTest

const SEED := 1


func test_the_errors_alone_do_not_tell_an_impostor_for_sure() -> void:
	var report := LookoutSimulator.run_batch(ContentDB.load_dir(), SEED, LookoutSimulator.SHORT_BATCH)
	assert_true(report.passed(), report.summary())
	assert_gt(report.told[VisitorInstance.HUMAN], LookoutSimulator.SHORT_BATCH * 5)
	assert_eq(report.told[VisitorInstance.HUMAN], report.told[VisitorInstance.IMPOSTOR], "the words' pace tells the nature")
	assert_gt(report.wrong_share(VisitorInstance.IMPOSTOR), report.wrong_share(VisitorInstance.HUMAN))


func test_a_watch_that_gives_the_impostor_away_does_not_pass() -> void:
	var content := ContentDB.load_dir()
	var balance := content.balance()
	var kept := [balance.lookout_wrong_human, balance.lookout_wrong_impostor]
	balance.lookout_wrong_human = 0.02
	balance.lookout_wrong_impostor = 0.9
	var report := LookoutSimulator.run_batch(content, SEED, 20)
	# The catalog's resources are the engine's, shared by every test.
	balance.lookout_wrong_human = kept[0]
	balance.lookout_wrong_impostor = kept[1]
	assert_false(report.passed(), report.summary())
