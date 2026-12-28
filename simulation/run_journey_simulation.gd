# Manual matched batches (#183). One seed plays every route for every selected
# policy; with --sample each seed plays one route, the next one in the list, so the
# same time covers more luck and less of the map. Console report only, no saved games or exported player data.
extends SceneTree

const Options := preload("res://simulation/run_door_simulation.gd")
const DEFAULT_RUNS := 1


func _init() -> void:
	var args := PackedStringArray(["--runs=%d" % DEFAULT_RUNS])
	var details := false
	var sample := false
	var policies := JourneySimulator.POLICIES.duplicate()
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--routes":
			details = true
		elif arg.begins_with("--looks=") and arg.trim_prefix("--looks=").is_valid_int():
			JourneySimulator.looks_per_road = maxi(0, arg.trim_prefix("--looks=").to_int())
		elif arg == "--sample":
			sample = true
		elif arg.begins_with("--policy="):
			var policy := arg.trim_prefix("--policy=")
			policies = [policy] if policy in JourneySimulator.POLICIES else []
		else:
			args.append(arg)
	var options := Options.parse_args(args)
	if options.is_empty() or policies.is_empty():
		printerr("uso --runs=N --seed=S [--routes] [--sample] [--looks=N] --policy=" + "|".join(JourneySimulator.POLICIES))
		quit(1)
		return
	var content := ContentDB.load_dir()
	if not content.errors.is_empty():
		printerr("\n".join(content.errors))
		quit(1)
		return
	print("Sementes %d a %d. E e D indicam a janela esquerda e direita em cada saída." % [options.seed, options.seed + options.runs - 1])
	print("Médias de minutos, tempo parado, óleo e reverências. Peças em quantidade/minuto médio. Demais colunas em totais.")
	print("Finais em ordem de vitória, substituição, fome e captura. Derrotas por saída (1/2/3) e no teatro.")
	print("Sem aviso conta partidas com perda antes do primeiro aplauso ou vulto. Cobranças são as da fome.")
	print("Política     Rota       Jogos   Min Parado  Óleo Secou Rever. Perdas Cobranças Sem aviso |   Página    Corda  Máscara | Finais       | Derrotas")
	for policy: String in policies:
		var total := Row.new()
		var routes := JourneySimulator.routes()
		for route: String in routes:
			var row := Row.new()
			for run_seed: int in range(options.seed, options.seed + options.runs):
				if sample and routes[posmod(run_seed, routes.size())] != route:
					continue
				var result := JourneySimulator.new(content, run_seed, policy, route).play()
				if not result.error.is_empty():
					printerr(result.failure())
					quit(1)
					return
				row.add(result)
				total.add(result)
			if details and row.n > 0:
				row.show(policy, route)
		total.show(policy, "Todas")
	quit(0)


class Row:
	var n := 0
	var sums := Vector4i.ZERO
	var counts := Vector4i.ZERO
	var endings := Vector4i.ZERO
	var deaths := Vector4i.ZERO
	var pieces := {&"page": Vector2.ZERO, &"rope": Vector2.ZERO, &"mask": Vector2.ZERO}

	func add(result: JourneySimulator.Outcome) -> void:
		n += 1
		sums += Vector4i(result.steps, result.stopped, result.oil, result.bows)
		counts += Vector4i(int(result.dry), result.losses, result.bills, int(result.unwarned))
		for piece: StringName in result.pieces:
			pieces[piece] += Vector2(1, result.pieces[piece][1])
		endings[[FactTypes.CURTAIN, FactTypes.REPLACED, FactTypes.STARVED, FactTypes.PLAYER_TAKEN].find(result.ending)] += 1
		if result.phase != "":
			deaths[3 if result.phase == "teatro" else result.trip - 1] += 1

	func show(policy: String, route: String) -> void:
		var minute := 60.0 * PassTime.STEPS_PER_SECOND
		var found := PackedStringArray()
		for piece: Vector2 in pieces.values():
			found.append("%d/%.1f" % [piece.x, piece.y / maxf(1, piece.x) / minute] if piece.x else "—")
		print("%-12s %-10s %4d %5.1f %6.1f %5.1f %5d %6.1f %6d %9d %9d | %8s %8s %8s | %2d/%2d/%2d/%2d | %d/%d/%d/%d" % [
			policy, route, n, sums.x / n / minute, sums.y / n / minute, float(sums.z) / n, counts.x, float(sums.w) / n,
			counts.y, counts.z, counts.w, found[0], found[1], found[2], endings.x, endings.y, endings.z, endings.w,
			deaths.x, deaths.y, deaths.z, deaths.w])
