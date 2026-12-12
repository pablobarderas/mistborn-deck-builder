extends SceneTree
## Rebelde integrada: REG-025/026/031/037/038; ensayo cerrado 2–4.
const Play = preload("res://scripts/game/integrated_rebelde_play.gd")
const F = preload("res://tests/integrated_rebelde_fixtures.gd")
const Technical = preload("res://tests/integrated_rebelde_technical.gd")
const Funding = preload("res://scripts/game/funding_play.gd")
var checks: int = 0
var failures: int = 0
var serial: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func action(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	var state: Dictionary = e.get_authority_snapshot()
	serial += 1
	return {"version_accion": 1, "match_id": state.match_id, "expected_revision": state.revision,
		"action_id": ("inicio_" if kind == Play.START_TURN_ACTION else ("limpieza_" if kind == Play.CLEANUP_ACTION else "accion_")) + str(serial),
		"tipo": kind, "payload": payload}

func send(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var intent: Dictionary = action(e, kind, payload)
	var result: Dictionary = e.start_turn(actor, intent) if kind == Play.START_TURN_ACTION else (e.finish_cleanup(actor, intent) if kind == Play.CLEANUP_ACTION else e.submit(actor, intent))
	check(result.ok, "Acción " + kind + " " + str(result))
	return intent

class Source extends Play.SnapshotSource:
	var entry: Dictionary
	func _init(value: Dictionary) -> void:
		entry = value.duplicate(true)
	func latest(_match_id: String, _profile_id: String) -> Dictionary:
		return entry.duplicate(true)

func restored(e: Play) -> Play:
	var copy: Play = Play.new(F.catalog(), F.manifest())
	check(copy.restore_match(e.get_authority_snapshot().match_id, Source.new(e.export_authority_entry())).ok, "Restauración por replay")
	check(copy.export_authority_entry() == e.export_authority_entry(), "Restauración exacta")
	return copy

# Semillas con la copia visible al preparar y M5/M6/M7; sin mover cartas durante la partida.
const NATURAL_SEEDS: Dictionary = {2: 1855, 3: 641, 4: 190}
var definitions: Dictionary = {}

func natural_source(state: Dictionary, owner: String, metal: String, excluded: String) -> Dictionary:
	var player: Dictionary = Funding._funding_player(state, owner)
	var used: int = 0
	for token: Dictionary in player.metals:
		used += 1 if token.used_this_turn and not player.ability_uses.has("e2_flare_" + token.token_id) else 0
	for token: Dictionary in player.metals:
		if token.metal in [metal, "atium"] and not token.used_this_turn and not token.exhausted and used < player.burn_limit:
			return {"tipo": "ficha", "id": token.token_id}
	for id: String in state.zones[owner + "_mano"].cards:
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if id != excluded and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD, Play.INF_CARD, Play.TRI_CARD] and definition.tipo in ["accion", "entrenamiento"] and metal in definition.metales:
			return {"tipo": "carta", "id": id}
	return {}

func natural_hand(e: Play) -> void:
	var state: Dictionary = e.get_authority_snapshot()
	var owner: String = state.turn.active_id
	var hand: Array = state.zones[owner + "_mano"].cards.duplicate()
	for id: String in hand:
		state = e.get_authority_snapshot()
		if id not in state.zones[owner + "_mano"].cards:
			continue
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if definition.id == "financiacion":
			send(e, owner, Funding.ACTION_ID, {"instance_id": id, "aplicar": true})
		elif definition.tipo == "aliado":
			send(e, owner, "jugar_aliado", {"instance_id": id})
		elif definition.tipo in ["accion", "entrenamiento"] and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD, Play.INF_CARD, Play.TRI_CARD]:
			var metal: String = definition.habilidades[0].condicion.metales[0]
			var source: Dictionary = natural_source(state, owner, metal, id)
			if not source.is_empty():
				send(e, owner, "jugar_accion" if definition.tipo == "accion" else Play.PLAY, {"instance_id": id, "aplicar": true, "metal": metal, "origen": source})

func natural_buy(e: Play, preferred: String, fallback: bool = false) -> bool:
	var state: Dictionary = e.get_authority_snapshot()
	var owner: String = state.turn.active_id
	var coins: int = Funding._funding_player(state, owner).turn_resources.recursos
	var selected: String = ""
	for id: String in state.zones.mercado.cards:
		if state.instances[id].definition_id == preferred and definitions[preferred].coste_compra <= coins:
			selected = id
			break
	if selected.is_empty() and fallback:
		for id: String in state.zones.mercado.cards:
			if definitions[state.instances[id].definition_id].coste_compra <= coins and state.instances[id].definition_id in Play.MARKET:
				selected = id
				break
	if selected.is_empty():
		return false
	send(e, owner, "comprar_carta", {"instance_id": selected, "nivel_ii": false})
	if state.instances[selected].definition_id == Play.REB_CARD:
		var acquired: Dictionary = e.get_authority_snapshot()
		check(selected in acquired.zones[owner + "_descarte"].cards and Funding._funding_player(acquired, owner).turn_resources.recursos == coins - 3 and acquired.zones.mercado.cards.size() == 6, "Compra normal paga tres, descarta y repone")
	return state.instances[selected].definition_id == preferred

func finish_turn(e: Play, damage: int = 0) -> void:
	var state: Dictionary = e.get_authority_snapshot()
	var owner: String = state.turn.active_id
	if state.turn.phase == "libre":
		send(e, owner, "entrar_combate")
	var choices: Array = []
	state = e.get_authority_snapshot()
	if damage > 0 and state.target_id != null and state.target_id != owner and e._alive(state).size() > 3 and Funding._funding_player(state, state.target_id).health <= damage:
		choices.append(owner)
	send(e, owner, "resolver_combate", {"damage": damage, "target_order": choices, "pass_target_id": null})
	state = e.get_authority_snapshot()
	if state.lifecycle == "finalizada":
		return
	if e.get_view(state.turn.active_id).combat.awaiting_target:
		send(e, state.turn.active_id, "pasar_target", {"target_id": null})
	send(e, owner, "entrar_limpieza")
	send(e, owner, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})


func card_id(e: Play, definition: String) -> String:
	for id: String in e.get_authority_snapshot().instances:
		if e.get_authority_snapshot().instances[id].definition_id == definition:
			return id
	return ""

func replay_check(e: Play, intent: Dictionary) -> Play:
	var copy: Play = restored(e)
	var entry: Dictionary = copy.export_authority_entry()
	check(copy.submit("p1", intent).ok and copy.export_authority_entry() == entry, "Restauracion/reenvio no duplica efecto")
	var corrupt: Dictionary = entry.duplicate(true)
	corrupt.snapshot.players[0].turn_resources.ataque += 1
	var rejected: Play = Play.new(F.catalog(), F.manifest())
	check(not rejected.restore_match(entry.snapshot.match_id, Source.new(corrupt)).ok and rejected.get_authority_snapshot().is_empty(), "Replay rechaza reservas adulteradas")
	return copy


func test_natural(count: int) -> void:
	var e := Play.new(F.catalog(), F.manifest())
	var prepared: Dictionary = e.prepare_match("reb_natural_%d" % count, F.seats(count), "p1", NATURAL_SEEDS[count])
	check(prepared.ok, "Preparación natural " + str(prepared.get("errors", [])))
	if not prepared.ok:
		return
	var id := card_id(e, Play.REB_CARD)
	check(id in e.get_authority_snapshot().zones.mercado.cards, "Copia visible al preparar")
	var bought := false
	var uses := 0
	var persisted := false
	for turn: int in 420:
		var state: Dictionary = e.get_authority_snapshot()
		if failures > 0 or state.lifecycle == "finalizada":
			break
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			state = e.get_authority_snapshot()
			if uses > 0:
				persisted = id in state.zones.p1_juego.cards
				check(persisted, "Rebelde permanece tras limpieza")
			if id in state.zones.p1_mano.cards:
				send(e, owner, "jugar_aliado", {"instance_id": id})
			state = e.get_authority_snapshot()
			if id in state.zones.p1_juego.cards:
				var origin := natural_source(state, owner, "zinc", id)
				if not origin.is_empty():
					send(e, owner, "quemar_metal", {"metal": "zinc", "origen": origin})
					var before: Dictionary = e.get_authority_snapshot().players[0]
					var intent := send(e, owner, "activar_aliado", {"instance_id": id})
					var after: Dictionary = e.get_authority_snapshot().players[0]
					check(after.turn_resources.ataque == before.turn_resources.ataque + 2
							and after.burned == before.burned, "Beneficio sin otro pago")
					uses += 1
					if count == 2 and uses == 1 and failures == 0:
						e = replay_check(e, intent)
			natural_hand(e)
			if not bought:
				bought = natural_buy(e, Play.REB_CARD)
			elif uses >= 2:
				natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" and uses >= 2 else 0)
	var final: Dictionary = e.get_authority_snapshot()
	print("REB_ROUTE count=", count, " seed=", NATURAL_SEEDS[count], " uses=", uses, " turn=", final.turn.number)
	check(bought and persisted and uses >= 2, "Compra, ciclo, persistencia y usos normales en turnos distintos")
	check(final.lifecycle == "finalizada" and final.outcome.winner_id == "p1", "Victoria natural verificable")
	if count == 2 and failures == 0:
		restored(e)


func _run() -> void:
	for definition: Dictionary in F.catalog().cartas:
		definitions[definition.id] = definition
	var technical := Technical.new()
	technical.run()
	checks += technical.checks
	failures += technical.failures
	print("REB_TECHNICAL checks=", checks, " failures=", failures)
	if failures or "--technical" in OS.get_cmdline_user_args():
		quit(1 if failures else 0)
		return
	for count: int in [2, 3, 4]:
		test_natural(count)
		if failures:
			break
	if failures == 0:
		print("E3_INTEGRATED_REBELDE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
