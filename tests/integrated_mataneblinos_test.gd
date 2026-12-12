extends "res://tests/integrated_rebelde_test.gd"
## Reutiliza el jugador de prueba de Rebelde y su ciclo de turnos, no sus escenarios.
const MatTechnical = preload("res://tests/integrated_mataneblinos_technical.gd")
const MatPlay = preload("res://scripts/game/integrated_mataneblinos_play.gd")
const MatF = preload("res://tests/integrated_mataneblinos_fixtures.gd")
const MAT_SEEDS := {2: 211993, 3: 44758, 4: 18934}


func _restore_purchase(e: MatPlay, intent: Dictionary) -> MatPlay:
	var entry := e.export_authority_entry()
	var copy := MatPlay.new(MatF.catalog(), MatF.manifest())
	var loaded := copy.restore_match(entry.snapshot.match_id, Source.new(entry))
	check(loaded.ok, "Restaurar después de comprar una copia")
	if not loaded.ok:
		return e
	check(copy.submit("p1", intent).ok and copy.export_authority_entry() == entry,
			"Reenvío de compra sin adquirir la otra copia")
	return copy


func _natural_pair(count: int) -> void:
	var e := MatPlay.new(MatF.catalog(), MatF.manifest())
	var prepared := e.prepare_match("mat_natural_%d" % count, MatF.seats(count), "p1", MAT_SEEDS[count])
	check(prepared.ok, "Preparación natural de Mataneblinos " + str(prepared.get("errors", [])))
	if not prepared.ok:
		return
	var initial := e.get_authority_snapshot()
	var copies: Array[String] = []
	for id: String in initial.zones.mercado.cards:
		if initial.instances[id].definition_id == MatPlay.MAT_CARD:
			copies.append(id)
	check(copies.size() == 2 and copies[0] != copies[1], "Dos instancias visibles y distintas")
	if failures:
		return
	var bought := 0
	var both_turn := 0
	var persisted := false
	for step: int in 420:
		var state := e.get_authority_snapshot()
		if failures or state.lifecycle == "finalizada":
			break
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			if both_turn > 0:
				persisted = MatPlay.DefenderCombat.protectors(e.get_authority_snapshot(), owner).size() == 2
				check(persisted, "Las dos copias protegen después de limpiar")
			natural_hand(e)
			state = e.get_authority_snapshot()
			var protectors := MatPlay.DefenderCombat.protectors(state, owner)
			if both_turn == 0 and copies[0] in protectors and copies[1] in protectors:
				both_turn = state.turn.number
			if bought < 2:
				var chosen: String = copies[1 - bought]
				var coins: int = state.players[0].turn_resources.recursos
				check(chosen in state.zones.mercado.cards, "Se conserva la copia no comprada")
				if coins >= 4:
					var intent := send(e, owner, "comprar_carta", {"instance_id": chosen, "nivel_ii": false})
					var after := e.get_authority_snapshot()
					check(after.players[0].turn_resources.recursos == coins - 4
							and chosen in after.zones.p1_descarte.cards and after.zones.mercado.cards.size() == 6
							and chosen not in MatPlay.DefenderCombat.protectors(after, owner),
							"Compra de la copia exacta sin protección prematura")
					bought += 1
					if count == 2 and bought == 1 and not failures:
						e = _restore_purchase(e, intent)
			else:
				natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" and persisted else 0)
		if step % 30 == 0:
			print("MAT_PROGRESS count=", count, " step=", step, " bought=", bought, " both=", both_turn)
	var final := e.get_authority_snapshot()
	check(bought == 2 and both_turn > 0 and persisted, "Ambas compras, ciclo y permanencia")
	check(final.lifecycle == "finalizada" and final.outcome.winner_id == "p1", "Victoria con ambos Defensores")
	print("MAT_ROUTE count=", count, " seed=", MAT_SEEDS[count], " both=", both_turn, " turn=", final.turn.number)


func _run() -> void:
	for definition: Dictionary in MatF.catalog().cartas:
		definitions[definition.id] = definition
	var technical := MatTechnical.new()
	technical.run()
	checks += technical.checks
	failures += technical.failures
	print("MAT_TECHNICAL checks=", checks, " failures=", failures)
	if failures or "--technical" in OS.get_cmdline_user_args():
		quit(1 if failures else 0)
		return
	for count: int in [2, 3, 4]:
		_natural_pair(count)
		if failures:
			break
	if failures == 0:
		print("E3_INTEGRATED_MATANEBLINOS_OK checks=", checks)
	quit(1 if failures else 0)
