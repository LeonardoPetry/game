# The table of the curtain's simulator, run by hand (card #179); the gate checks its edges
# in tests/simulation/test_curtain_simulator.gd:
#   "$G" --headless --path . -s simulation/run_curtain_simulation.gd
extends SceneTree


func _init() -> void:
	var content := ContentDB.load_dir()
	print("pano de %d dentes; cada linha: segundos dele ao amarrar a corda, jeito de puxar, olhadas, humanos -> fim" % content.balance().curtain_teeth)
	for humans: int in [0, 1]:
		for behind: float in [30.0, 45.0, 60.0, 75.0, 92.0]:
			for winding: CurtainSimulator.Winding in CurtainSimulator.Winding.values():
				var cells := PackedStringArray()
				for looks: int in [0, 1, 2, 3]:
					var out := CurtainSimulator.play(content, behind, winding, looks, humans)
					cells.append("%d: %s %3.0fs %3.0f%% puxão %d levou %d" % [looks, "VENCE" if out.ending == FactTypes.CURTAIN else "perde", out.seconds, out.lowest_share * 100.0, out.yanks, out.taken])
				print("%d hum. %3.0fs %-6s | %s" % [humans, behind, CurtainSimulator.Winding.keys()[winding], " | ".join(cells)])
	quit()
