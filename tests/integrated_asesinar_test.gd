extends SceneTree
## Ensayo dirigido provisional del perfil Esconderse integrado.
const Play = preload("res://scripts/game/integrated_asesinar_play.gd")
const F = preload("res://tests/integrated_asesinar_fixtures.gd")
const Funding = preload("res://scripts/game/funding_play.gd")
const SEEDS: Dictionary = {2: 21290, 3: 2175, 4: 7543}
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

func reject(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, action(e, kind, payload)).ok and e.export_authority_entry() == before, "Rechazo atómico " + kind)

func move(state: Dictionary, id: String, owner: String, destination: String) -> void:
	for zone: Dictionary in state.zones.values():
		zone.cards.erase(id)
	state.zones[owner + "_" + destination].cards.append(id)
	state.instances[id].owner_id = owner
	while state.zones.mercado.cards.size() < 6:
		state.zones.mercado.cards.append(state.zones.mazo_mercado.cards.pop_back())

func scenario(count: int, copies: int = 1, second_owner: bool = false) -> Play:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.is_supported() and e.prepare_match("hide_%d_%d" % [count, serial], F.seats(count), "p1", SEEDS[count]).ok, "Perfil Esconderse preparado")
	if e.get_authority_snapshot().is_empty():
		return e
	send(e, "p1", Play.START_TURN_ACTION, {"turn_number": 1})
	send(e, "p1", "entrar_combate")
	var state: Dictionary = e.get_authority_snapshot()
	var found: int = 0
	for id: String in state.instances:
		if state.instances[id].definition_id == Play.HIDE_CARD and found < copies:
			move(state, id, "p3" if second_owner and found == 1 else "p2", "mano")
			found += 1
		elif state.instances[id].definition_id == "mercado_05_f01_derecha":
			move(state, id, "p2", "juego")
	state.players[0].turn_resources.ataque = 5
	check(found == copies and e._state.try_load(state).ok, "Escenario técnico válido")
	return e

func hide_in_hand(e: Play, owner: String) -> Array[String]:
	var result: Array[String] = []
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.zones[owner + "_mano"].cards:
		if state.instances[id].definition_id == Play.HIDE_CARD:
			result.append(id)
	return result

func soldier(e: Play) -> String:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.zones.p2_juego.cards:
		if state.instances[id].definition_id == "mercado_05_f01_derecha":
			return id
	return ""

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

const NATURAL_SEEDS: Dictionary = {2: 112386, 3: 204043, 4: 50811}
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
		if id != excluded and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD] and definition.tipo in ["accion", "entrenamiento"] and metal in definition.metales:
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
		elif definition.tipo in ["accion", "entrenamiento"] and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD]:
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
			if definitions[state.instances[id].definition_id].coste_compra <= coins and state.instances[id].definition_id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD]:
				selected = id
				break
	if selected.is_empty():
		return false
	send(e, owner, "comprar_carta", {"instance_id": selected, "nivel_ii": false})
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

func asesinar_id(e: Play) -> String:
	for id: String in e.get_authority_snapshot().instances:
		if e.get_authority_snapshot().instances[id].definition_id == Play.ASE_CARD:
			return id
	return ""

func ase_scenario(count: int = 2, copies: int = 1, second_owner: bool = false) -> Play:
	var e: Play = scenario(count, copies, second_owner)
	var state: Dictionary = e.get_authority_snapshot()
	state.turn.phase = "libre"
	move(state, asesinar_id(e), "p1", "mano")
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	check(e._state.try_load(state).ok, "Escenario Asesinar válido")
	return e

func steel(state: Dictionary, kind: String = "acero") -> Dictionary:
	for token: Dictionary in state.players[0].metals:
		if token.metal == kind:
			return {"tipo": "ficha", "id": token.token_id}
	return {}

func play_ase(e: Play, target: Variant = null) -> void:
	send(e, "p1", "jugar_asesinar", {"instance_id": asesinar_id(e), "aplicar": true, "origen": steel(e.get_authority_snapshot()), "market_id": target})

func second_source(e: Play) -> Dictionary:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.instances:
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if id != asesinar_id(e) and definition.tipo == "entrenamiento" and "acero" in definition.metales:
			move(state, id, "p1", "mano")
			check(e._state.try_load(state).ok, "Segundo acero desde carta")
			return {"tipo": "carta", "id": id}
	return {}

func test_asesinar(count: int) -> void:
	var e: Play = ase_scenario(count)
	var id: String = asesinar_id(e)
	var ally: String = soldier(e)
	reject(e, "p1", "activar_asesinar", {"instance_id": id, "origen": steel(e.get_authority_snapshot()), "ally_id": ally})
	play_ase(e)
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 8, "+3 sin Empujar")
	reject(e, "p1", "activar_asesinar", {"instance_id": id, "origen": steel(e.get_authority_snapshot()), "ally_id": ally})
	var source: Dictionary = second_source(e)
	var intent: Dictionary = send(e, "p1", "activar_asesinar", {"instance_id": id, "origen": source, "ally_id": ally})
	var state: Dictionary = e.get_authority_snapshot()
	check(state.resolution != null and state.turn.phase == "libre" and ally in state.zones.p2_juego.cards and state.players[0].turn_resources.ataque == 8, "Derrota directa reservada sin gastar combate")
	check(not e.get_view("p1").resolution.has("options"), "Reacción privada ante Asesinar")
	check(e._state.validate_candidate(e.get_authority_snapshot()).ok, "Estado de ventana validado")
	state = e.get_authority_snapshot()
	var hide: String = hide_in_hand(e, "p2")[0]
	reject(e, "p1", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [hide]})
	send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [hide]})
	check(ally in e.get_authority_snapshot().zones.p2_juego.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == 8, "Esconderse salva sin crear combate")
	check(e._state.validate_candidate(e.get_authority_snapshot()).ok, "Estado de ventana validado")
	var before: Dictionary = e.export_authority_entry()
	check(e.submit("p1", intent).ok and e.export_authority_entry() == before, "Reenvío de secundaria no repite pago")
	reject(e, "p1", "activar_asesinar", {"instance_id": id, "origen": source, "ally_id": ally})

func test_asesinar_push_level() -> void:
	var e: Play = ase_scenario()
	var target: String = e.get_authority_snapshot().zones.mercado.cards[0]
	play_ase(e, target)
	check(target in e.get_authority_snapshot().zones.eliminadas.cards and e.get_authority_snapshot().zones.mercado.cards.size() == 6, "Empujar elimina y repone")
	e = ase_scenario()
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.zones.mazo_mercado.cards.duplicate():
		state.zones.mazo_mercado.cards.erase(id)
		state.zones.eliminadas.cards.append(id)
	check(e._state.try_load(state).ok, "Mazo vacío técnico")
	play_ase(e, state.zones.mercado.cards[0])
	check(e.get_authority_snapshot().zones.mercado.cards.size() == 6 and not e.get_authority_snapshot().zones.mazo_mercado.cards.is_empty(), "Empujar recicla Eliminadas")
	e = ase_scenario()
	state = e.get_authority_snapshot()
	var id: String = asesinar_id(e)
	for z: Dictionary in state.zones.values():
		z.cards.erase(id)
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	var removed: String = state.zones.mercado.cards.pop_front()
	state.zones.mazo_mercado.cards.append(removed)
	state.players[0].turn_resources.recursos = 3
	check(e._state.try_load(state).ok, "Compra nivel II técnica")
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true, "market_id": state.zones.mercado.cards[0]})
	state = e.get_authority_snapshot()
	check(id in state.zones.eliminadas.cards and state.players[0].turn_resources.ataque == 8 and state.players[0].burned.is_empty() and state.zones.mercado.cards.size() == 6, "Nivel II primaria gratis, dos reposiciones y eliminación")

func test_asesinar_natural(count: int) -> void:
	print("ASE_STAGE natural ", count)
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("ase_natural_%d" % count, F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparación natural Asesinar")
	var bought: bool = false
	var bought_ally: bool = false
	var bought_hide: bool = false
	var reacted: bool = false
	for turn: int in 360:
		if failures > 0 or reacted:
			break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		state = e.get_authority_snapshot()
		var id: String = asesinar_id(e)
		var ally: String = soldier(e)
		if owner == "p1" and id in state.zones.p1_mano.cards and not ally.is_empty() and not hide_in_hand(e, "p2").is_empty():
			var primary: Dictionary = natural_source(state, owner, "acero", id)
			if not primary.is_empty():
				var pushed: String = state.zones.mercado.cards[0]
				var primary_intent: Dictionary = send(e, owner, "jugar_asesinar", {"instance_id": id, "aplicar": true, "origen": primary, "market_id": pushed})
				check(pushed in e.get_authority_snapshot().zones.eliminadas.cards, "Empujar elegido en historial real")
				e = restored(e)
				var pushed_entry: Dictionary = e.export_authority_entry()
				check(e.submit(owner, primary_intent).ok and e.export_authority_entry() == pushed_entry, "Replay y reenvio de Empujar conservan RNG y reposicion")
				var secondary: Dictionary = natural_source(e.get_authority_snapshot(), owner, "acero", id)
				if not secondary.is_empty():
					send(e, owner, "activar_asesinar", {"instance_id": id, "origen": secondary, "ally_id": ally})
					e = restored(e)
					state = e.get_authority_snapshot()
					var card: String = hide_in_hand(e, "p2")[0]
					send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [card]})
					e = restored(e)
					reacted = true
		natural_hand(e)
		if owner == "p1" and not bought:
			bought = natural_buy(e, Play.ASE_CARD)
			if not bought:
				natural_buy(e, "e2_combate", true)
		elif owner == "p2":
			if not bought_ally:
				bought_ally = natural_buy(e, "mercado_05_f01_derecha")
			elif not bought_hide:
				bought_hide = natural_buy(e, Play.HIDE_CARD)
			if not bought_hide:
				natural_buy(e, "e2_combate", true)
		finish_turn(e)
	check(bought and bought_ally and bought_hide and reacted, "Compra/ciclo/derrota/reacción naturales %dp" % count)
	if not reacted:
		return
	for turn: int in 240:
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada":
			break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			natural_hand(e)
			natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		# Retirar Defensor con combate ordinario tras consumir Esconderse.
		if owner == "p1" and not soldier(e).is_empty() and state.players[0].turn_resources.ataque >= 2:
			send(e, owner, "entrar_combate")
			send(e, owner, "atacar_aliado", {"instance_id": soldier(e)})
			state = e.get_authority_snapshot()
			if state.resolution != null:
				send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": ["pasar"]})
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" else 0)
	check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.winner_id == "p1" and e.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "Victoria p1 por ultimo superviviente %dp" % count)
	if e.get_authority_snapshot().lifecycle == "finalizada":
		e = restored(e)

func test_level_empty_market() -> void:
	var e: Play = ase_scenario()
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = asesinar_id(e)
	for z: Dictionary in state.zones.values():
		z.cards.erase(id)
	var removed: String = state.zones.mercado.cards.pop_front()
	state.zones.p2_descarte.cards.append(removed)
	state.instances[removed].owner_id = "p2"
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	for card: String in state.zones.mazo_mercado.cards.duplicate():
		state.zones.mazo_mercado.cards.erase(card)
		state.zones.p2_descarte.cards.append(card)
		state.instances[card].owner_id = "p2"
	state.players[0].turn_resources.recursos = 3
	check(e._state.try_load(state).ok, "Nivel II sin mazo ni Eliminadas")
	var rng_before: int = state.authority.rng_state
	var target: String = state.zones.mercado.cards[0]
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true, "market_id": target})
	state = e.get_authority_snapshot()
	check(state.authority.rng_state == rng_before and target in state.zones.mercado.cards and id in state.zones.mercado.cards \
		and state.instances[id].owner_id == null and state.zones.mercado.cards.size() == 6, "Dos reciclados de una carta: comprada entra solo tras primaria")

func test_asesinar_guards() -> void:
	var e: Play = ase_scenario()
	var id: String = asesinar_id(e)
	var state: Dictionary = e.get_authority_snapshot()
	for payload: Dictionary in [
		{"instance_id": id, "aplicar": true, "origen": {}, "market_id": null},
		{"instance_id": id, "aplicar": true, "origen": {"tipo": "carta", "id": id}, "market_id": null},
		{"instance_id": id, "aplicar": false, "origen": {}, "market_id": state.zones.mercado.cards[0]},
		{"instance_id": id, "aplicar": true, "origen": steel(state), "market_id": "ausente"}]:
		reject(e, "p1", "jugar_asesinar", payload)
	reject(e, "p2", "jugar_asesinar", {"instance_id": id, "aplicar": true, "origen": steel(state), "market_id": null})
	send(e, "p1", "jugar_asesinar", {"instance_id": id, "aplicar": false, "origen": {}, "market_id": null})
	reject(e, "p1", "activar_asesinar", {"instance_id": id, "origen": steel(e.get_authority_snapshot()), "ally_id": soldier(e)})
	for metal: String in ["acero", "hierro"]:
		e = ase_scenario()
		id = asesinar_id(e)
		send(e, "p1", "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": id}})
		state = e.get_authority_snapshot()
		check(state.players[0].burned.get(metal) == 1 and state.players[0].turn_resources.ataque == 5, "Asesinar metal sin primaria ni combate")
		reject(e, "p1", "activar_asesinar", {"instance_id": id, "origen": steel(state), "ally_id": soldier(e)})
	for use: bool in [true, false]:
		e = ase_scenario(2, 2)
		play_ase(e)
		var source: Dictionary = second_source(e)
		var ally: String = soldier(e)
		send(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": ally})
		state = e.get_authority_snapshot()
		check(e.get_view("p2").resolution.options.size() == 3, "Dos Esconderse del mismo titular")
		var option: String = hide_in_hand(e, "p2")[1] if use else "pasar"
		reject(e, "p2", "responder", {"resolution_id": "resolution_ausente", "step_id": "react", "options": [option]})
		reject(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": ["ajena"]})
		send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [option]})
		check((ally in e.get_authority_snapshot().zones.p2_juego.cards) == use, "Uso/omisión de reacción directa")
	e = ase_scenario(3, 2, true)
	play_ase(e)
	var source: Dictionary = second_source(e)
	reject(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": soldier(e)})
	var bad: Dictionary = F.manifest()
	bad.market_cards[bad.market_cards.find(Play.ASE_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), bad).is_supported(), "Cantidad cerrada")
	var cat: Dictionary = F.catalog()
	for card: Dictionary in cat.cartas:
		if card.id == Play.ASE_CARD:
			card.coste_compra = 2
	check(not Play.new(cat, F.manifest()).is_supported(), "Descriptor fijado")

func test_asesinar_sources() -> void:
	for kind: String in ["atium", "fulgurar", "cupo"]:
		var e: Play = ase_scenario()
		var source: Dictionary = second_source(e) if kind == "fulgurar" else steel(e.get_authority_snapshot())
		send(e, "p1", "jugar_asesinar", {"instance_id": asesinar_id(e), "aplicar": true, "origen": source, "market_id": null})
		var state: Dictionary = e.get_authority_snapshot()
		if kind == "fulgurar":
			source = steel(state)
			source.tipo = "fulgurar"
		else:
			state.players[0].metals.append({"token_id": "atium_ase", "metal": "atium", "used_this_turn": false, "exhausted": false})
			state.players[0].persistent.atium += 1
			source = {"tipo": "ficha", "id": "atium_ase"}
			if kind == "cupo":
				state.players[0].training = 0
				state.players[0].burn_limit = 1
		check(e._state.try_load(state).ok, "Fuente secundaria " + kind)
		if kind == "cupo":
			reject(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": soldier(e)})
			source.tipo = "fulgurar"
			reject(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": soldier(e)})
		else:
			send(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": soldier(e)})
			state = e.get_authority_snapshot()
			check(state.players[0].burned.acero == 2 and state.players[0].turn_resources.ataque == 8, "Dos aceros asignados, sin combate adicional " + kind)
			check(state.players[0].burned.get("atium", 0) == (1 if kind == "atium" else 0), "Atium registra ambos metales")
			if kind == "fulgurar":
				for token: Dictionary in state.players[0].metals:
					if token.token_id == source.id:
						check(token.exhausted and token.used_this_turn, "Fulguración agota ficha")

func test_direct_without_reactor() -> void:
	var e: Play = ase_scenario(2, 0)
	var state: Dictionary = e.get_authority_snapshot()
	var brazo: String = ""
	for id: String in state.instances:
		if state.instances[id].definition_id == "mercado_02_f04_derecha":
			brazo = id
	move(state, brazo, "p2", "juego")
	check(e._state.try_load(state).ok, "Dos Defensores reales")
	play_ase(e)
	var source: Dictionary = second_source(e)
	reject(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": asesinar_id(e)})
	send(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": brazo})
	state = e.get_authority_snapshot()
	check(state.resolution == null and brazo in state.zones.p2_descarte.cards and not soldier(e).is_empty() and state.players[0].turn_resources.ataque == 8, "Elegir Brazo entre dos Defensores, derrota directa sin reactor ni gasto")

func test_review_edges() -> void:
	for metal: String in ["acero", "hierro"]:
		var e: Play = ase_scenario()
		var state: Dictionary = e.get_authority_snapshot()
		var token_id: String = ""
		for token: Dictionary in state.players[0].metals:
			if token.metal == metal:
				token.exhausted = true
				token_id = token.token_id
		check(e._state.try_load(state).ok, "Ficha agotada para refresco")
		send(e, "p1", "refrescar_metal", {"instance_id": asesinar_id(e), "token_id": token_id})
		state = e.get_authority_snapshot()
		check(asesinar_id(e) in state.zones.p1_descarte.cards and state.players[0].burned.is_empty() and state.players[0].turn_resources.ataque == 5, "Refresco sin primaria, quema ni combate")
		reject(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": steel(state), "ally_id": soldier(e)})
	var e: Play = ase_scenario()
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = asesinar_id(e)
	for z: Dictionary in state.zones.values(): z.cards.erase(id)
	var removed: String = state.zones.mercado.cards.pop_front()
	state.zones.mazo_mercado.cards.append(removed)
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.players[0].turn_resources.recursos = 20
	check(e._state.try_load(state).ok, "Nivel II para omitir Empujar")
	var eliminated_before: Array = state.zones.eliminadas.cards.duplicate()
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true, "market_id": null})
	state = e.get_authority_snapshot()
	eliminated_before.append(id)
	check(state.zones.eliminadas.cards == eliminated_before and state.players[0].turn_resources.ataque == 8 and state.players[0].burned.is_empty(), "Nivel II permite omitir Empujar")
	var other: String = state.zones.mercado.cards[0]
	reject(e, "p1", "comprar_carta", {"instance_id": other, "nivel_ii": true})
	var cat: Dictionary = F.catalog()
	for source: Dictionary in cat.fuentes:
		if source.id == "src_005_mercado_2_local": source.sha256 = "a".repeat(64)
	check(not Play.new(cat, F.manifest()).is_supported(), "Fuente alterada rechazada")
	var old_script = preload("res://scripts/game/integrated_hide_play.gd")
	var old_fixture = preload("res://tests/integrated_hide_fixtures.gd")
	var old = old_script.new(old_fixture.catalog(), old_fixture.manifest())
	check(old.prepare_match("old_profile", old_fixture.seats(2), "p1", 21290).ok, "Perfil anterior preparado")
	var empty: Play = Play.new(F.catalog(), F.manifest())
	check(not empty.restore_match("old_profile", Source.new(old.export_authority_entry())).ok and empty.get_authority_snapshot().is_empty(), "Carga cruzada rechazada")
	# Un tercero salva Brazo mientras Soldado permanece en juego.
	e = ase_scenario(4)
	state = e.get_authority_snapshot()
	var hide: String = hide_in_hand(e, "p2")[0]
	move(state, hide, "p3", "mano")
	var brazo: String = ""
	for card: String in state.instances:
		if state.instances[card].definition_id == "mercado_02_f04_derecha": brazo = card
	move(state, brazo, "p2", "juego")
	check(e._state.try_load(state).ok, "Tercero y dos Defensores")
	play_ase(e)
	var source: Dictionary = second_source(e)
	var intent: Dictionary = send(e, "p1", "activar_asesinar", {"instance_id": asesinar_id(e), "origen": source, "ally_id": brazo})
	state = e.get_authority_snapshot()
	for viewer: String in ["p1", "p2", "p4"]:
		var view: Dictionary = e.get_view(viewer)
		var visible: String = JSON.stringify(view)
		check(view.resolution == {"kind": "reaccion", "pending_recipients": []} and not visible.contains(hide) and not view.has("authority") \
			and not view.resolution.has("recipients") and not visible.contains(intent.action_id), "Vista ajena sin mano, reactor ni recibo privado " + viewer)
	check(hide in e.get_view("p3").resolution.options, "Tercero recibe solo sus opciones")
	send(e, "p3", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [hide]})
	check(brazo in e.get_authority_snapshot().zones.p2_juego.cards and not soldier(e).is_empty() and hide in e.get_authority_snapshot().zones.p3_descarte.cards, "Tercero salva Brazo entre dos Defensores")

func _run() -> void:
	for card: Dictionary in F.catalog().cartas:
		definitions[card.id] = card
	if OS.get_cmdline_user_args().has("--review-only"):
		test_review_edges()
		if failures == 0:
			print("E3_INTEGRATED_ASESINAR_OK checks=", checks)
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--direct-only"):
		test_direct_without_reactor()
		if failures == 0:
			print("E3_INTEGRATED_ASESINAR_OK checks=", checks)
		quit(0 if failures == 0 else 1)
		return
	if not OS.get_cmdline_user_args().has("--natural-only"):
		for count: int in [2, 3, 4]:
			test_asesinar(count)
		test_asesinar_push_level()
		test_asesinar_guards()
		test_level_empty_market()
		test_asesinar_sources()
		test_direct_without_reactor()
		test_review_edges()
	if not OS.get_cmdline_user_args().has("--edges"):
		for count: int in [2, 3, 4]:
			var selected: bool = true
			for arg: String in OS.get_cmdline_user_args():
				if arg.begins_with("--players="):
					selected = arg == "--players=" + str(count)
			if selected:
				test_asesinar_natural(count)
	if failures == 0:
		print("E3_INTEGRATED_ASESINAR_OK checks=", checks)
	quit(0 if failures == 0 else 1)
