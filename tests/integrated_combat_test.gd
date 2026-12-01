extends SceneTree
## Ensayo funcional E3: una autoridad, contenido provisional y dos Defensores por ID.
const Play = preload("res://scripts/game/integrated_combat_play.gd")
const F = preload("res://tests/integrated_combat_fixtures.gd")
const E2 = preload("res://tests/local_competitive_fixtures.gd")
const Funding = preload("res://scripts/game/funding_play.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
const SEEDS: Dictionary = {2: 1243, 3: 4349, 4: 1593}
var checks: int = 0
var failures: int = 0
var serial: int = 0
var cards: Dictionary = {}

class Source extends Play.SnapshotSource:
	var entry: Dictionary
	func _init(value: Dictionary) -> void:
		entry = value.duplicate(true)
	func latest(_match_id: String, _profile_id: String) -> Dictionary:
		return entry.duplicate(true)

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func action(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	serial += 1
	var id_prefix: String = "inicio_" if kind == Play.START_TURN_ACTION else ("limpieza_" if kind == Play.CLEANUP_ACTION else "accion_")
	return {"version_accion": 1, "match_id": s.match_id, "expected_revision": s.revision, "action_id": id_prefix + str(serial), "tipo": kind, "payload": payload}

func send(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> Dictionary:
	var owner: String = e.get_authority_snapshot().turn.active_id if actor.is_empty() else actor
	var intent: Dictionary = action(e, kind, payload, owner)
	var result: Dictionary = e.start_turn(owner, intent) if kind == Play.START_TURN_ACTION else (e.finish_cleanup(owner, intent) if kind == Play.CLEANUP_ACTION else e.submit(owner, intent))
	check(result.ok, "Acción " + kind + " " + str(result))
	return result

func reject(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> void:
	var owner: String = e.get_authority_snapshot().turn.active_id if actor.is_empty() else actor
	var before: Dictionary = e.export_authority_entry()
	var result: Dictionary = e.submit(owner, action(e, kind, payload, owner))
	check(not result.ok and e.export_authority_entry() == before, "Rechazo atómico " + kind)

func restore(e: Play) -> Play:
	var copy: Play = Play.new(F.catalog(), F.manifest())
	check(copy.restore_match(e.get_authority_snapshot().match_id, Source.new(e.export_authority_entry())).ok, "Restauración")
	check(copy.export_authority_entry() == e.export_authority_entry(), "Restauración exacta")
	return copy

func definition(id: String) -> Dictionary:
	return cards.get(id, {})

func origin(s: Dictionary, owner: String, metal: String, excluded: String = "") -> Dictionary:
	var player: Dictionary = Funding._funding_player(s, owner)
	var used: int = 0
	for token: Dictionary in player.metals:
		used += 1 if token.used_this_turn and not player.ability_uses.has("e2_flare_" + token.token_id) else 0
	for token: Dictionary in player.metals:
		if not token.used_this_turn and not token.exhausted and token.metal in [metal, "atium"] and used < player.burn_limit:
			return {"tipo": "ficha", "id": token.token_id}
	for id: String in Play.zone(s, "mano", owner).cards:
		if id != excluded and metal in definition(s.instances[id].definition_id).get("metales", []):
			return {"tipo": "carta", "id": id}
	return {}

func play_hand(e: Play) -> void:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	var hand: Array = Play.zone(s, "mano", owner).cards.duplicate()
	for id: String in hand:
		if s.instances[id].definition_id == "financiacion":
			send(e, Funding.ACTION_ID, {"instance_id": id, "aplicar": true})
	for id: String in hand:
		s = e.get_authority_snapshot()
		if id not in Play.zone(s, "mano", owner).cards:
			continue
		var card: Dictionary = definition(s.instances[id].definition_id)
		if card.get("tipo") == "aliado":
			send(e, "jugar_aliado", {"instance_id": id})
		elif card.get("tipo") in ["accion", "entrenamiento"]:
			var metal: String = card.habilidades[0].condicion.metales[0]
			var source: Dictionary = origin(s, owner, metal, id)
			if not source.is_empty():
				send(e, "jugar_accion" if card.tipo == "accion" else Play.PLAY, {"instance_id": id, "aplicar": true, "metal": metal, "origen": source})

func buy(e: Play, preferred: String) -> bool:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	var coins: int = Funding._funding_player(s, owner).turn_resources.recursos
	var selected: String = ""
	for id: String in s.zones.mercado.cards:
		if s.instances[id].definition_id == preferred and definition(preferred).coste_compra <= coins:
			selected = id
			break
	if selected.is_empty():
		for id: String in s.zones.mercado.cards:
			if definition(s.instances[id].definition_id).coste_compra <= coins:
				selected = id
				break
	if selected.is_empty():
		return false
	send(e, "comprar_carta", {"instance_id": selected, "nivel_ii": false})
	return s.instances[selected].definition_id == preferred

func close_turn(e: Play) -> void:
	send(e, "entrar_combate")
	send(e, "resolver_combate", {"damage": 0, "target_order": [], "pass_target_id": null})
	if e.get_view(e.get_authority_snapshot().turn.active_id).combat.awaiting_target:
		send(e, "pasar_target", {"target_id": null})
	send(e, "entrar_limpieza")
	send(e, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})

func test_peltre_origins() -> void:
	for kind: String in ["ficha", "fulgurar", "carta", "atium"]:
		var e: Play = Play.new(F.catalog(), F.manifest())
		check(e.prepare_match("origen_" + kind, F.seats(2), "p1", 600).ok, "Preparación origen " + kind)
		send(e, Play.START_TURN_ACTION, {"turn_number": 1})
		var s: Dictionary = e.get_authority_snapshot()
		var soldier: String = ""
		for id: String in s.zones.mercado.cards.duplicate():
			if s.instances[id].definition_id == F.Soldado:
				soldier = id
				s.zones.mercado.cards.erase(id)
				s.zones.p1_juego.cards.append(id)
				s.instances[id].owner_id = "p1"
				break
		check(not soldier.is_empty(), "Soldado disponible en fixture")
		var metal_source: Dictionary = {}
		if kind == "carta":
			for id: String in s.zones.mercado.cards.duplicate():
				if s.instances[id].definition_id == "e2_monedas":
					s.zones.mercado.cards.erase(id)
					s.zones.p1_mano.cards.append(id)
					s.instances[id].owner_id = "p1"
					metal_source = {"tipo": "carta", "id": id}
					break
		else:
			if kind == "atium":
				s.players[0].metals.append({"token_id": "atium_ensayo", "metal": "atium", "exhausted": false, "used_this_turn": false})
				s.players[0].persistent.atium += 1
				metal_source = {"tipo": "ficha", "id": "atium_ensayo"}
			else:
				for token: Dictionary in s.players[0].metals:
					if token.metal == "peltre" and not token.exhausted and not token.used_this_turn:
						metal_source = {"tipo": kind, "id": token.token_id}
						break
		while s.zones.mercado.cards.size() < 6:
			s.zones.mercado.cards.append(s.zones.mazo_mercado.cards.pop_back())
		check(not metal_source.is_empty() and e._state.try_load(s).ok, "Escenario técnico estructural " + kind)
		if metal_source.is_empty():
			continue
		var attack: int = Funding._funding_player(e.get_authority_snapshot(), "p1").turn_resources.ataque
		send(e, "quemar_metal", {"metal": "peltre", "origen": metal_source})
		check(Funding._funding_player(e.get_authority_snapshot(), "p1").burned.get("peltre", 0) == 1, "Una quema observada de peltre " + kind)
		send(e, "activar_aliado", {"instance_id": soldier})
		check(Funding._funding_player(e.get_authority_snapshot(), "p1").turn_resources.ataque == attack + 1, "Soldado activado por " + kind)
		reject(e, "activar_aliado", {"instance_id": soldier})

func test_purchase_ii() -> void:
	for pair: Array in [[F.Soldado, 600, 1], [F.Brazo, 1874, 2]]:
		var e: Play = Play.new(F.catalog(), F.manifest())
		check(e.prepare_match("nivel_ii_" + pair[0], F.seats(2), "p1", pair[1]).ok, "Preparación nivel II")
		send(e, Play.START_TURN_ACTION, {"turn_number": 1})
		var s: Dictionary = e.get_authority_snapshot()
		s.players[0].training = 8
		s.players[0].burn_limit = 2
		s.players[0].turn_resources.recursos = 10
		check(e._state.try_load(s).ok, "Escenario técnico nivel II")
		var id: String = ""
		for candidate: String in s.zones.mercado.cards:
			if s.instances[candidate].definition_id == pair[0]:
				id = candidate
		check(not id.is_empty(), "Aliado de nivel II visible")
		if id.is_empty():
			continue
		var before: int = Funding._funding_player(s, "p1").turn_resources.ataque
		send(e, "comprar_carta", {"instance_id": id, "nivel_ii": true})
		var after: Dictionary = e.get_authority_snapshot()
		check(id in after.zones.eliminadas.cards and id not in after.zones.p1_descarte.cards, "Nivel II elimina aliado comprado")
		check(Funding._funding_player(after, "p1").turn_resources.ataque == before + pair[2], "Nivel II aplica primaria sin peltre")
		check(Funding._funding_player(after, "p1").burned.get("peltre", 0) == 0, "Nivel II no quema metal")
		reject(e, "comprar_carta", {"instance_id": after.zones.mercado.cards[0], "nivel_ii": true})

func play_to_final(e: Play) -> Play:
	for turn: int in 220:
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada":
			break
		var s: Dictionary = e.get_authority_snapshot()
		send(e, Play.START_TURN_ACTION, {"turn_number": s.turn.number})
		s = e.get_authority_snapshot()
		var owner: String = s.turn.active_id
		if owner == "p1":
			play_hand(e)
			buy(e, "e2_combate")
		send(e, "entrar_combate")
		s = e.get_authority_snapshot()
		var amount: int = Funding._funding_player(s, owner).turn_resources.ataque if owner == "p1" else 0
		var order: Array = []
		if owner == "p1" and s.target_id != null and s.target_id != owner and e._alive(s).size() > 3 and Funding._funding_player(s, s.target_id).health <= amount:
			order.append(owner)
		send(e, "resolver_combate", {"damage": amount, "target_order": order, "pass_target_id": null})
		s = e.get_authority_snapshot()
		if s.lifecycle == "finalizada":
			break
		if e.get_view(s.turn.active_id).combat.awaiting_target:
			send(e, "pasar_target", {"target_id": null})
		send(e, "entrar_limpieza")
		send(e, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})
	return e

func test_cycle(count: int) -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.is_supported() and e.prepare_match("combat_%d" % count, F.seats(count), "p1", SEEDS[count]).ok, "Preparación integrada")
	if e.get_authority_snapshot().is_empty():
		return
	var bought: Dictionary = {F.Soldado: false, F.Brazo: false}
	var entered: Dictionary = {F.Soldado: false, F.Brazo: false}
	for turn: int in 120:
		if failures > 0:
			return
		var s: Dictionary = e.get_authority_snapshot()
		if s.lifecycle == "finalizada":
			break
		send(e, Play.START_TURN_ACTION, {"turn_number": s.turn.number})
		play_hand(e)
		s = e.get_authority_snapshot()
		var owner: String = s.turn.active_id
		if owner == "p1":
			for id: String in Play.zone(s, "juego", owner).cards:
				if s.instances[id].definition_id in entered:
					entered[s.instances[id].definition_id] = true
			if not bought[F.Soldado]:
				bought[F.Soldado] = buy(e, F.Soldado)
		elif owner == "p2":
			buy(e, "e2_combate")
		if owner == "p1" and bought[F.Soldado] and not bought[F.Brazo]:
			bought[F.Brazo] = buy(e, F.Brazo)
		if entered[F.Soldado] and entered[F.Brazo]:
			check(Play.zone(e.get_authority_snapshot(), "juego", "p1").cards.size() >= 2, "Ambos Defensores en juego")
			break
		close_turn(e)
	check(bought[F.Soldado] and bought[F.Brazo] and entered[F.Soldado] and entered[F.Brazo], "Dos aliados adquiridos y jugados %dp" % count)
	if entered[F.Soldado] and entered[F.Brazo]:
		e = restore(e)
		var view: Dictionary = e.get_view("p2")
		for hidden: String in Play.zone(e.get_authority_snapshot(), "mano", "p1").cards:
			check(not JSON.stringify(view).contains(hidden), "Vista ajena oculta mano propia")
		check(not view.has("authority") and not view.has("instances"), "Vista ajena oculta autoridad")
		var ids: Dictionary = {}
		for id: String in Play.zone(e.get_authority_snapshot(), "juego", "p1").cards:
			var definition_id: String = e.get_authority_snapshot().instances[id].definition_id
			if definition_id in [F.Soldado, F.Brazo]:
				ids[definition_id] = id
		check(ids.size() == 2, "Ambos IDs de Defensor conservados")
		if ids.size() != 2:
			return
		var before: int = Funding._funding_player(e.get_authority_snapshot(), "p1").turn_resources.ataque
		if Funding._funding_player(e.get_authority_snapshot(), "p1").burned.get("peltre", 0) < 1:
			var source: Dictionary = origin(e.get_authority_snapshot(), "p1", "peltre")
			check(not source.is_empty(), "Fuente de peltre disponible")
			if source.is_empty():
				return
			send(e, "quemar_metal", {"metal": "peltre", "origen": source})
		send(e, "activar_aliado", {"instance_id": ids[F.Soldado]})
		send(e, "activar_aliado", {"instance_id": ids[F.Brazo]})
		check(Funding._funding_player(e.get_authority_snapshot(), "p1").turn_resources.ataque == before + 3, "Activaciones independientes +1/+2")
		reject(e, "activar_aliado", {"instance_id": ids[F.Soldado]})
		reject(e, "activar_aliado", {"instance_id": ids[F.Brazo]})
		e = restore(e)
		var resend: Dictionary = e.export_authority_entry().commands.back()
		var unchanged: Dictionary = e.get_authority_snapshot()
		check(e.submit(resend.actor, resend.intent).ok and e.get_authority_snapshot() == unchanged, "Reenvío tras restauración no repite activación")
		close_turn(e)
		var attacked: bool = false
		for later: int in 120:
			if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada":
				break
			var s: Dictionary = e.get_authority_snapshot()
			send(e, Play.START_TURN_ACTION, {"turn_number": s.turn.number})
			play_hand(e)
			s = e.get_authority_snapshot()
			if s.turn.active_id == "p2" and Funding._funding_player(s, "p2").turn_resources.ataque >= 5:
				send(e, "entrar_combate")
				reject(e, "atacar_aliado", {"instance_id": ids[F.Brazo]}, "p1")
				send(e, "atacar_aliado", {"instance_id": ids[F.Soldado]})
				e = restore(e)
				check(Play.zone(e.get_authority_snapshot(), "juego", "p1").cards.has(ids[F.Brazo]), "Segundo Defensor mantiene protección")
				send(e, "atacar_aliado", {"instance_id": ids[F.Brazo]})
				e = restore(e)
				check(ids[F.Soldado] in Play.zone(e.get_authority_snapshot(), "descarte", "p1").cards and ids[F.Brazo] in Play.zone(e.get_authority_snapshot(), "descarte", "p1").cards, "Cada aliado derrotado va a su descarte")
				attacked = true
				send(e, "resolver_combate", {"damage": 0, "target_order": [], "pass_target_id": null})
				e = restore(e)
				send(e, "entrar_limpieza")
				send(e, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})
				break
			close_turn(e)
		check(attacked, "Ataque integrado a ambos Defensores %dp" % count)
		if attacked:
			e = restore(e)
			e = play_to_final(e)
			check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.winner_id == "p1", "Misma partida termina por último superviviente %dp" % count)
			if e.get_authority_snapshot().lifecycle == "finalizada":
				e = restore(e)
				reject(e, "entrar_combate")

func test_target_transition() -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("target_integrado", F.seats(4), "p1", SEEDS[4]).ok, "Target integrado preparado")
	send(e, Play.START_TURN_ACTION, {"turn_number": 1})
	var s: Dictionary = e.get_authority_snapshot()
	s.turn.phase = "combate"
	s.target_id = "p3"
	s.players[0].turn_resources.ataque = 4
	s.players[2].health = 1
	check(e._state.try_load(s).ok, "Target técnico validado")
	reject(e, "resolver_combate", {"damage": 2, "target_order": ["p1"], "pass_target_id": null})
	send(e, "resolver_combate", {"damage": 4, "target_order": ["p1"], "pass_target_id": null})
	check(e.get_authority_snapshot().players[1].health == s.players[1].health - 3 and e.get_authority_snapshot().players[3].health == s.players[3].health - 3, "Target propio distribuye remanente íntegro")

func test_closed_identity() -> void:
	var altered: Dictionary = F.catalog()
	for card: Dictionary in altered.cartas:
		if card.id == F.Soldado:
			card.cantidad = 2
	check(not Play.new(altered, F.manifest()).is_supported(), "Cantidad de Soldado alterada rechazada")
	altered = F.catalog()
	for card: Dictionary in altered.cartas:
		if card.id == F.Brazo:
			card.habilidades[0].efectos[0].cantidad = 99
	check(not Play.new(altered, F.manifest()).is_supported(), "Definición de Brazo alterada rechazada")
	var manifest: Dictionary = F.manifest()
	manifest.market_cards[0] = "e2_combate"
	check(not Play.new(F.catalog(), manifest).is_supported(), "ID de mercado omitido rechazado")
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("cruce", F.seats(2), "p1", 600).ok, "Fuente propia preparada")
	var entry: Dictionary = e.export_authority_entry()
	entry.profile_id = "perfil_ajeno"
	var wrong: Play = Play.new(F.catalog(), F.manifest())
	check(not wrong.restore_match("cruce", Source.new(entry)).ok and wrong.get_authority_snapshot().is_empty(), "Carga cruzada rechazada")

func test_protection_guards() -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("guardias", F.seats(4), "p1", SEEDS[4]).ok, "Protección preparada")
	send(e, Play.START_TURN_ACTION, {"turn_number": 1})
	var s: Dictionary = e.get_authority_snapshot()
	var ids: Dictionary = {}
	for id: String in s.instances:
		var definition_id: String = s.instances[id].definition_id
		if definition_id not in [F.Soldado, F.Brazo]:
			continue
		ids[definition_id] = id
		for zone: Dictionary in s.zones.values():
			zone.cards.erase(id)
		s.zones.p1_juego.cards.append(id)
		s.instances[id].owner_id = "p1"
	while s.zones.mercado.cards.size() < 6:
		s.zones.mercado.cards.append(s.zones.mazo_mercado.cards.pop_back())
	s.turn.active_id = "p2"
	s.turn.phase = "combate"
	s.target_id = "p2"
	s.players[1].turn_resources.ataque = 2
	check(ids.size() == 2 and e._state.try_load(s).ok, "Dos Defensores técnicos válidos")
	if ids.size() != 2:
		return
	reject(e, "atacar_aliado", {"instance_id": ids[F.Brazo]}, "p2")
	reject(e, "resolver_combate", {"damage": 2, "target_order": [], "pass_target_id": null}, "p2")
	check(ids[F.Soldado] in Play.zone(e.get_authority_snapshot(), "juego", "p1").cards and ids[F.Brazo] in Play.zone(e.get_authority_snapshot(), "juego", "p1").cards, "Ambigüedad y pago no alteran Defensores")

func _run() -> void:
	for card: Dictionary in F.catalog().cartas:
		cards[card.id] = card
	if not OS.get_cmdline_user_args().has("--origins") and not OS.get_cmdline_user_args().has("--level2") and not OS.get_cmdline_user_args().has("--target"):
		for count: int in [2, 3, 4]:
			test_cycle(count)
	if not OS.get_cmdline_user_args().has("--level2") and not OS.get_cmdline_user_args().has("--target"):
		test_peltre_origins()
	if not OS.get_cmdline_user_args().has("--origins") and not OS.get_cmdline_user_args().has("--target"):
		test_purchase_ii()
	if not OS.get_cmdline_user_args().has("--origins") and not OS.get_cmdline_user_args().has("--level2"):
		test_target_transition()
		test_closed_identity()
		test_protection_guards()
	if failures == 0:
		print("E3_INTEGRATED_COMBAT_OK checks=", checks)
	quit(0 if failures == 0 else 1)
