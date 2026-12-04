extends SceneTree
## Ensayo integrado Informador: misión, cima privada, compra II y combate.
const Play = preload("res://scripts/game/integrated_informador_play.gd")
const F = preload("res://tests/integrated_informador_fixtures.gd")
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

const NATURAL_SEEDS: Dictionary = {2: 345, 3: 1043, 4: 141}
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
			if definitions[state.instances[id].definition_id].coste_compra <= coins and state.instances[id].definition_id in Play.MARKET:
				selected = id
				break
	if selected.is_empty():
		return false
	send(e, owner, "comprar_carta", {"instance_id": selected, "nivel_ii": false})
	if state.instances[selected].definition_id == Play.INFO_CARD:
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

func token(e: Play, metal: String = "acero") -> Dictionary:
	for item: Dictionary in e.get_authority_snapshot().players[0].metals:
		if item.metal == metal:
			return {"tipo": "ficha", "id": item.token_id}
	return {}


func setup_info(count: int = 2, copies: int = 0, second_owner: bool = false) -> Play:
	var e: Play = scenario(count, copies, second_owner)
	var state: Dictionary = e.get_authority_snapshot()
	state.turn.phase = "libre"
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	move(state, card_id(e, Play.INFO_CARD), "p1", "mano")
	move(state, card_id(e, Play.ASE_CARD), "p1", "mano")
	move(state, card_id(e, Play.LAN_CARD), "p1", "mano")
	check(e._state.try_load(state).ok, "Escenario Informador válido")
	return e

func enter_info(e: Play) -> String:
	var id: String = card_id(e, Play.INFO_CARD)
	send(e, "p1", "jugar_aliado", {"instance_id": id})
	return id

func activate(e: Play) -> Dictionary:
	return send(e, "p1", "activar_informador", {"instance_id": card_id(e, Play.INFO_CARD)})

func reply(e: Play, choice: String) -> Dictionary:
	var r: Dictionary = e.get_authority_snapshot().resolution
	return send(e, r.pending.recipients[0], "responder", {"resolution_id": r.resolution_id, "step_id": r.steps[r.cursor], "options": [choice]})

func burn_metal(e: Play, origin: Dictionary, metal: String = "laton") -> void:
	send(e, "p1", "quemar_metal", {"metal": metal, "origen": origin})

func place_market(e: Play) -> String:
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = card_id(e, Play.INFO_CARD)
	for z: Dictionary in state.zones.values(): z.cards.erase(id)
	while state.zones.mercado.cards.size() >= 6:
		state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_front())
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.players[0].turn_resources.recursos = 5
	check(e._state.try_load(state).ok, "Informador visible para compra")
	return id

func test_activation(count: int, choice: String) -> void:
	var e: Play = setup_info(count)
	var id: String = card_id(e, Play.INFO_CARD)
	reject(e, "p1", "activar_informador", {"instance_id": id})
	enter_info(e)
	reject(e, "p1", "activar_informador", {"instance_id": id})
	reject(e, "p2", "activar_informador", {"instance_id": id})
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	burn_metal(e, token(e, "laton"))
	var before: Dictionary = e.get_authority_snapshot()
	check(before.players[0].turn_resources.mision == 0 and before.resolution == null, "Omisión no gana misión ni consulta")
	var top: String = before.zones.p1_mazo.cards.back()
	var intent: Dictionary = activate(e)
	var state: Dictionary = e.get_authority_snapshot()
	check(state.players[0].turn_resources.mision == 1 and state.missions == before.missions, "Misión aplicada antes de oferta sin avanzar")
	check(state.authority.rng_state == before.authority.rng_state and state.players[0].burned == before.players[0].burned, "Consulta no consume RNG ni metal")
	check(e.get_view("p1").resolution.observed_card.instance_id == top and e.get_view("p1").resolution.options == ["conservar", "eliminar"], "Titular ve cima y tokens")
	for viewer: String in state.player_order:
		if viewer != "p1":
			check(e.get_view(viewer).resolution == {"kind": "eleccion", "pending_recipients": []} and not JSON.stringify(e.get_view(viewer)).contains(top), "Cima privada para " + viewer)
	var reserved: Dictionary = e.export_authority_entry()
	check(e.submit("p1", intent).ok and e.export_authority_entry() == reserved, "Reenvío de apertura no duplica misión")
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": false})
	reject(e, "p1", "activar_informador", {"instance_id": id})
	var response: Dictionary = {"resolution_id": state.resolution.resolution_id, "step_id": "confirm", "options": [choice]}
	reject(e, "p2", "responder", response)
	response.options = [top]
	reject(e, "p1", "responder", response)
	response.options = ["conservar", "eliminar"]
	reject(e, "p1", "responder", response)
	var changed: Dictionary = state.duplicate(true)
	changed.zones.p1_mazo.cards.reverse()
	check(not e._state.validate_candidate(changed).ok, "Orden o cima adulterados rechazan snapshot")
	changed = state.duplicate(true)
	changed.resolution.pending.options.reverse()
	check(not e._state.validate_candidate(changed).ok, "Oferta adulterada rechazada")
	changed = state.duplicate(true)
	changed.instances[id].owner_id = "p2"
	check(not e._state.validate_candidate(changed).ok, "Titular adulterado rechazado")
	var answer: Dictionary = reply(e, choice)
	state = e.get_authority_snapshot()
	check(state.resolution == null and state.players[0].turn_resources.mision == 1 and state.authority.rng_state == before.authority.rng_state, "Cierre aplica una vez sin RNG")
	check((top in state.zones.eliminadas.cards) == (choice == "eliminar") and (top in state.zones.p1_mazo.cards) == (choice == "conservar"), "Decisión mueve sólo la instancia elegida")
	check(state.instances[top].owner_id == "p1" and not e.get_view("p1").has("observed_card"), "Propiedad conservada; cima vuelve a ocultarse")
	if choice == "eliminar": check(e.get_view("p2").zones.eliminadas.cards.any(func(c: Dictionary) -> bool: return c.instance_id == top), "Eliminada pasa a pública")
	else: check(not JSON.stringify(e.get_view("p1")).contains(top), "Conservar oculta otra vez")
	reserved = e.export_authority_entry()
	check(e.submit("p1", answer).ok and e.export_authority_entry() == reserved, "Reenvío de respuesta no duplica eliminación")
	reject(e, "p1", "responder", response)
	reject(e, "p1", "activar_informador", {"instance_id": id})

func test_sources() -> void:
	for kind: String in ["ficha", "carta", "atium", "atium_otro", "fulgurar"]:
		var e: Play = setup_info()
		var id: String = card_id(e, Play.INFO_CARD)
		var origin: Dictionary = token(e, "laton")
		reject(e, "p1", "quemar_metal", {"metal": "laton", "origen": {"tipo": "carta", "id": id}})
		var state: Dictionary = e.get_authority_snapshot()
		if kind == "carta":
			for candidate: String in state.instances:
				var definition: Dictionary = definitions[state.instances[candidate].definition_id]
				if definition.tipo == "entrenamiento" and "laton" in definition.metales:
					move(state, candidate, "p1", "mano")
					origin = {"tipo": "carta", "id": candidate}
					break
		elif kind.begins_with("atium"):
			state.players[0].metals.append({"token_id": "atium_info", "metal": "atium", "used_this_turn": false, "exhausted": false})
			state.players[0].persistent.atium += 1
			origin = {"tipo": "ficha", "id": "atium_info"}
		elif kind == "fulgurar": origin.tipo = "fulgurar"
		check(e._state.try_load(state).ok, "Fuente de latón válida " + kind)
		burn_metal(e, origin, "acero" if kind == "atium_otro" else "laton")
		enter_info(e)
		if kind == "atium_otro":
			reject(e, "p1", "activar_informador", {"instance_id": id})
			continue
		activate(e)
		reply(e, "conservar")
		check(e.get_authority_snapshot().players[0].burned.laton == 1, "Observa latón anterior a entrar: " + kind)
		if kind == "fulgurar":
			state = e.get_authority_snapshot()
			var fuel: String = ""
			for candidate: String in state.instances:
				if definitions[state.instances[candidate].definition_id].tipo == "entrenamiento" and "laton" in definitions[state.instances[candidate].definition_id].metales:
					fuel = candidate
					move(state, fuel, "p1", "mano")
					break
			check(e._state.try_load(state).ok, "Combustible para refresco")
			reject(e, "p1", "refrescar_metal", {"instance_id": id, "token_id": origin.id})
			send(e, "p1", "refrescar_metal", {"instance_id": fuel, "token_id": origin.id})
			check(e.get_authority_snapshot().players[0].burned.laton == 1, "Refresco no suma quema")
			origin.tipo = "ficha"
			reject(e, "p1", "quemar_metal", {"metal": "laton", "origen": origin})

func test_empty_and_overflow() -> void:
	for purchase: bool in [false, true]:
		var e: Play = setup_info()
		var id: String = place_market(e) if purchase else enter_info(e)
		if not purchase: burn_metal(e, token(e, "laton"))
		var state: Dictionary = e.get_authority_snapshot()
		state.zones.p1_descarte.cards.append_array(state.zones.p1_mazo.cards)
		state.zones.p1_mazo.cards.clear()
		check(e._state.try_load(state).ok, "Mazo vacío con descarte no vacío")
		var before: Dictionary = e.get_authority_snapshot()
		if purchase: send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
		else: activate(e)
		state = e.get_authority_snapshot()
		check(state.resolution == null and state.players[0].turn_resources.mision == before.players[0].turn_resources.mision + 1, "Vacío gana misión sin ventana")
		check(state.zones.p1_mazo.cards.is_empty() and state.zones.p1_descarte == before.zones.p1_descarte and state.authority.rng_state == before.authority.rng_state, "Consultar no recicla descarte ni consume RNG")
		if purchase: check(id in state.zones.eliminadas.cards and state.zones.mercado.cards.size() == 6, "Vacío nivel II elimina y repone")
		state.players[0].turn_resources.mision = Play.Registry.MAX_INT
		# Otra instancia con efecto de misión no se ejecuta tras desbordamiento.
		if not purchase:
			state.instances[id].state.ability_uses.clear()
			check(e._state.try_load(state).ok, "Saldo máximo válido")
			reject(e, "p1", "activar_informador", {"instance_id": id})
		else:
			e = setup_info()
			id = place_market(e)
			state = e.get_authority_snapshot()
			state.players[0].turn_resources.mision = Play.Registry.MAX_INT
			check(e._state.try_load(state).ok, "Saldo máximo para compra")
			reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	var e: Play = setup_info()
	enter_info(e)
	burn_metal(e, token(e, "laton"))
	var state: Dictionary = e.get_authority_snapshot()
	state.authority.next_id = Play.Registry.MAX_INT
	check(e._state.try_load(state).ok, "Contador máximo antes de apertura")
	reject(e, "p1", "activar_informador", {"instance_id": card_id(e, Play.INFO_CARD)})

func test_mission_capacity_boundary() -> void:
	var e: Play = setup_info()
	enter_info(e)
	burn_metal(e, token(e, "laton"))
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].turn_resources.mision = Play.Registry.MAX_INT - 1
	check(e._state.try_load(state).ok, "Reserva justo antes del maximo")
	activate(e)
	reply(e, "conservar")
	check(e.get_authority_snapshot().players[0].turn_resources.mision == Play.Registry.MAX_INT, "Una mision hasta el maximo sigue siendo legal")

func test_buy_guards() -> void:
	var e: Play = setup_info()
	var id: String = place_market(e)
	for payload: Dictionary in [{"instance_id": id}, {"instance_id": id, "nivel_ii": null}, {"instance_id": id, "nivel_ii": 1}, {"instance_id": id, "nivel_ii": true, "origen": {}}, {"instance_id": "missing", "nivel_ii": true}]:
		reject(e, "p1", "comprar_carta", payload)
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].training = 7
	state.players[0].burn_limit = 2
	check(e._state.try_load(state).ok, "Nivel II bloqueado")
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	state.players[0].turn_resources.recursos = 2
	check(e._state.try_load(state).ok, "Compra sin saldo")
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state.players[0].turn_resources.recursos = 5
	state.turn.phase = "combate"
	check(e._state.try_load(state).ok, "Compra fuera de fase")
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})

func test_purchase(choice: String, recycle: bool) -> void:
	var e: Play = setup_info()
	var id: String = place_market(e)
	var state: Dictionary = e.get_authority_snapshot()
	if recycle:
		state.zones.eliminadas.cards.append_array(state.zones.mazo_mercado.cards)
		state.zones.mazo_mercado.cards.clear()
		check(e._state.try_load(state).ok, "Mercado agotado para reposición final")
	var top: String = state.zones.p1_mazo.cards.back()
	var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state = e.get_authority_snapshot()
	check(state.players[0].turn_resources.recursos == 2 and state.players[0].turn_resources.mision == 1 and state.players[0].burned.is_empty(), "Nivel II paga compra, primaria gratis")
	check(state.resolution.program_id == Play.INFO_BUY and id in state.zones.p1_descarte.cards and state.zones.mercado.cards.size() == 5 and id not in state.zones.eliminadas.cards, "Adquirida hasta terminar primaria; no repone antes")
	check(e.get_view("p1").resolution.observed_card.instance_id == top, "Compra ve cima propia")
	var reserved: Dictionary = e.export_authority_entry()
	check(e.submit("p1", intent).ok and e.export_authority_entry() == reserved, "Compra reenviada no duplica pago")
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": false})
	reply(e, choice)
	state = e.get_authority_snapshot()
	check(state.resolution == null and state.zones.mercado.cards.size() == 6 and id not in state.zones.p1_juego.cards and id not in state.zones.p1_descarte.cards, "Completa primaria, elimina comprada y repone")
	check(state.players[0].turn_resources.mision == 1 and state.players[0].turn_resources.recursos == 2, "Sin misión ni pago duplicados")
	if recycle:
		check(state.zones.eliminadas.cards.is_empty() and state.instances[id].owner_id == null and state.instances[id].state == {"ability_uses": {}, "flags": {}}, "Reciclado incluye comprada y reinicia propiedad")
		if choice == "eliminar": check(state.instances[top].owner_id == null and (top in state.zones.mazo_mercado.cards or top in state.zones.mercado.cards), "Cima eliminada entra en reciclado final")
	else:
		check(id in state.zones.eliminadas.cards and state.instances[id].owner_id == "p1", "Comprada eliminada conserva titular sin reacción")
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": true})

func test_recycled_unpriced_card() -> void:
	var e: Play = setup_info()
	var id: String = place_market(e)
	var state: Dictionary = e.get_authority_snapshot()
	var top: String = state.zones.p1_mazo.cards.back()
	check(definitions[state.instances[top].definition_id].coste_compra == null, "Cima personal sin precio de compra")
	state.zones.eliminadas.cards.append_array(state.zones.mazo_mercado.cards)
	state.zones.mazo_mercado.cards.clear()
	check(e._state.try_load(state).ok, "Mazo de Mercado vacio")
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	reply(e, "eliminar")
	state = e.get_authority_snapshot()
	check(state.instances[top].owner_id == null and top not in state.zones.eliminadas.cards, "Cima personal participa en el reciclado final")
	if top not in state.zones.mercado.cards:
		state.zones.mazo_mercado.cards.erase(top)
		state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_back())
		state.zones.mercado.cards.append(top)
		check(e._state.try_load(state).ok, "Carta personal reciclada visible")
	reject(e, "p1", "comprar_carta", {"instance_id": top, "nivel_ii": false})

func test_privacy_and_guards() -> void:
	var a: Play = setup_info()
	var id: String = enter_info(a)
	burn_metal(a, token(a, "laton"))
	var state: Dictionary = a.get_authority_snapshot()
	var b: Play = Play.new(F.catalog(), F.manifest())
	check(b._state.try_load(state).ok, "Estado equivalente")
	var other: Dictionary = state.duplicate(true)
	var deck: Array = other.zones.p1_mazo.cards
	var swap: String = deck[0]
	deck[0] = deck.back()
	deck[deck.size() - 1] = swap
	check(b._state.try_load(other).ok, "Cima distinta; mismo público")
	check(a.get_view("p2") == b.get_view("p2") and a.get_view("p1") == b.get_view("p1"), "Mazo oculto antes de abrir")
	var intent: Dictionary = action(a, "activar_informador", {"instance_id": id})
	var result_a: Dictionary = a.submit("p1", intent)
	var result_b: Dictionary = b.submit("p1", intent)
	check(result_a.ok and result_b.ok and result_a == result_b, "Recibos no dependen de cima privada")
	check(a.get_view("p2") == b.get_view("p2") and a.get_view("p1") != b.get_view("p1"), "Sólo vista del titular cambia en ventana")
	var bad: Dictionary = action(a, "responder", {"resolution_id": a.get_authority_snapshot().resolution.resolution_id, "step_id": "confirm", "options": ["secreto"]})
	check(a.submit("p2", bad) == b.submit("p2", bad), "Errores no filtran cima")
	var catalog: Dictionary = F.catalog()
	for c: Dictionary in catalog.cartas:
		if c.id == Play.INFO_CARD: c.rasgos.escudos = 3
	check(not Play.new(catalog, F.manifest()).is_supported(), "Descriptor alterado rechazado")
	catalog = F.catalog()
	for source: Dictionary in catalog.fuentes:
		if source.id == "src_005_mercado_6_local": source.sha256 = "a".repeat(64)
	check(not Play.new(catalog, F.manifest()).is_supported(), "Fuente alterada rechazada")
	var manifest: Dictionary = F.manifest()
	manifest.market_cards[manifest.market_cards.find(Play.INFO_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), manifest).is_supported(), "Cantidad cerrada rechazada")
	var old: RefCounted = preload("res://scripts/game/integrated_lanzamonedas_play.gd").new(preload("res://tests/integrated_lanzamonedas_fixtures.gd").catalog(), preload("res://tests/integrated_lanzamonedas_fixtures.gd").manifest())
	check(old.prepare_match("old_info", F.seats(2), "p1", SEEDS[2]).ok, "Perfil anterior válido")
	var empty: Play = Play.new(F.catalog(), F.manifest())
	check(not empty.restore_match("old_info", Source.new(old.export_authority_entry())).ok and empty.get_authority_snapshot().is_empty(), "Carga cruzada rechazada")

func test_combat() -> void:
	for kind: String in ["ordinary", "asesinar", "lanzamonedas"]:
		for copies: int in [0, 1]:
			for use: bool in ([false, true] if copies == 1 else [false]):
				_test_combat_path(kind, copies, use)
	var multiple: Play = setup_info(3, 2, true)
	var state: Dictionary = multiple.get_authority_snapshot()
	var id: String = card_id(multiple, Play.INFO_CARD)
	move(state, id, "p2", "juego")
	move(state, soldier(multiple), "p2", "descarte")
	check(multiple._state.try_load(state).ok, "Varios reactores")
	send(multiple, "p1", "entrar_combate")
	reject(multiple, "p1", "atacar_aliado", {"instance_id": id})

func _test_combat_path(kind: String, copies: int, use: bool) -> void:
	var e: Play = setup_info(3, copies)
	var id: String = card_id(e, Play.INFO_CARD)
	var state: Dictionary = e.get_authority_snapshot()
	move(state, id, "p2", "juego")
	move(state, card_id(e, "mercado_02_f04_derecha"), "p2", "juego")
	state.target_id = "p3"
	check(e._state.try_load(state).ok, "Informador protegido por dos Defensores y Target distinto")
	var attack_kind: String = "atacar_aliado"
	var payload: Dictionary = {"instance_id": id}
	if kind == "ordinary": send(e, "p1", "entrar_combate")
	elif kind == "asesinar":
		var asesinar: String = card_id(e, Play.ASE_CARD)
		send(e, "p1", "jugar_asesinar", {"instance_id": asesinar, "aplicar": true, "origen": token(e), "market_id": null})
		attack_kind = "activar_asesinar"
		payload = {"instance_id": asesinar, "origen": {}, "ally_id": id}
		state = e.get_authority_snapshot()
		for candidate: String in state.instances:
			if definitions[state.instances[candidate].definition_id].tipo == "entrenamiento" and "acero" in definitions[state.instances[candidate].definition_id].metales:
				move(state, candidate, "p1", "mano")
				payload.origen = {"tipo": "carta", "id": candidate}
				break
		check(e._state.try_load(state).ok, "Segundo acero Asesinar")
	else:
		send(e, "p1", "jugar_aliado", {"instance_id": card_id(e, Play.LAN_CARD)})
		burn_metal(e, token(e), "acero")
		state = e.get_authority_snapshot()
		for candidate: String in state.instances:
			if definitions[state.instances[candidate].definition_id].tipo == "entrenamiento" and "acero" in definitions[state.instances[candidate].definition_id].metales:
				move(state, candidate, "p1", "mano")
				check(e._state.try_load(state).ok, "Segundo acero Lanzamonedas")
				burn_metal(e, {"tipo": "carta", "id": candidate}, "acero")
				break
		send(e, "p1", "activar_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD)})
		attack_kind = "adicional_lanzamonedas"
		payload = {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": id}
	reject(e, "p1", attack_kind, payload)
	state = e.get_authority_snapshot()
	move(state, soldier(e), "p2", "descarte")
	check(e._state.try_load(state).ok, "Un Defensor restante")
	reject(e, "p1", attack_kind, payload)
	state = e.get_authority_snapshot()
	move(state, card_id(e, "mercado_02_f04_derecha"), "p2", "descarte")
	if kind == "ordinary": state.players[0].turn_resources.ataque = 1
	check(e._state.try_load(state).ok, "Sin Defensores")
	if kind == "ordinary":
		reject(e, "p1", attack_kind, payload)
		state.players[0].turn_resources.ataque = 2
		check(e._state.try_load(state).ok, "Defensa exacta dos")
	var attack: int = e.get_authority_snapshot().players[0].turn_resources.ataque
	send(e, "p1", attack_kind, payload)
	state = e.get_authority_snapshot()
	check((state.resolution != null) == (copies == 1) and state.players[0].turn_resources.ataque == attack - (2 if kind == "ordinary" else 0), "Reacción reserva coste correcto " + kind)
	reject(e, "p1", "activar_informador", {"instance_id": id})
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": true})
	if copies == 1:
		var r: Dictionary = state.resolution
		var option: String = hide_in_hand(e, "p2")[0] if use else "pasar"
		send(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [option]})
	state = e.get_authority_snapshot()
	check((id in state.zones.p2_juego.cards) == use and (id in state.zones.p2_descarte.cards) != use, "Esconderse usado/omitido " + kind)
	check(state.players[0].turn_resources.ataque == attack - (2 if kind == "ordinary" else 0) and state.target_id == "p3", "Pago conservado y Target independiente " + kind)

func test_natural(count: int) -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("info_natural_%d" % count, F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparación natural %dp" % count)
	var bought: bool = false
	var activated: int = 0
	var persisted: bool = false
	for turn: int in 260:
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada": break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		state = e.get_authority_snapshot()
		if owner == "p1":
			var id: String = card_id(e, Play.INFO_CARD)
			persisted = persisted or id in state.zones.p1_juego.cards
			if id in state.zones.p1_mano.cards: enter_info(e)
			if id in e.get_authority_snapshot().zones.p1_juego.cards:
				burn_metal(e, token(e, "laton"))
				var intent: Dictionary = activate(e)
				if activated == 0 and count == 2:
					e = restored(e)
					var reserved: Dictionary = e.export_authority_entry()
					check(e.submit("p1", intent).ok and e.export_authority_entry() == reserved, "Restauración/reenvío en ventana natural")
				if e.get_authority_snapshot().resolution != null: reply(e, "eliminar" if activated == 0 else "conservar")
				activated += 1
				if activated == 1 and count == 2: e = restored(e)
			natural_hand(e)
			if not bought: bought = natural_buy(e, Play.INFO_CARD)
			if not bought: natural_buy(e, "e2_monedas", true)
			elif activated >= 2: natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" and activated >= 2 else 0)
	check(bought and persisted and activated >= 2, "Compra/ciclo/permanencia y uso renovado natural %dp" % count)
	check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.winner_id == "p1" and e.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "Victoria natural %dp" % count)
	if e.get_authority_snapshot().lifecycle == "finalizada":
		if count == 2: e = restored(e)
		print("INFO_NATURAL_OK players=", count, " turns=", e.get_authority_snapshot().turn.number, " winner=", e.get_authority_snapshot().outcome.winner_id)

class FailingPeek extends Play:
	func _sequence_registration() -> Dictionary:
		var registration: Dictionary = super._sequence_registration()
		registration.operations.info_peek.execute = _fail_peek
		return registration
	static func _fail_peek(_state: Dictionary, _context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, _selected: Array) -> bool:
		return false

func test_failure_boundaries() -> void:
	for purchase: bool in [false, true]:
		var source: Play = setup_info()
		var id: String = place_market(source) if purchase else enter_info(source)
		if not purchase: burn_metal(source, token(source, "laton"))
		var state: Dictionary = source.get_authority_snapshot()
		state.zones.p1_descarte.cards.append_array(state.zones.p1_mazo.cards)
		state.zones.p1_mazo.cards.clear()
		var failing: Play = FailingPeek.new(F.catalog(), F.manifest())
		check(failing._profile_intact() and failing._state.try_load(state).ok, "Autoridad técnica con fallo de confirmación")
		reject(failing, "p1", "comprar_carta" if purchase else "activar_informador", {"instance_id": id, "nivel_ii": true} if purchase else {"instance_id": id})
		check(failing.get_authority_snapshot().players[0].turn_resources.mision == state.players[0].turn_resources.mision, "Fallo tras misión revierte apertura, compra, reserva y marca")
	var source: Play = setup_info()
	enter_info(source)
	burn_metal(source, token(source, "laton"))
	var failing: Play = FailingPeek.new(F.catalog(), F.manifest())
	check(failing._state.try_load(source.get_authority_snapshot()).ok, "Fallo durante respuesta")
	activate(failing)
	var r: Dictionary = failing.get_authority_snapshot().resolution
	reject(failing, "p1", "responder", {"resolution_id": r.resolution_id, "step_id": "confirm", "options": ["eliminar"]})
	check(failing.get_authority_snapshot().resolution == r and failing.get_authority_snapshot().players[0].turn_resources.mision == 1, "Fallo al responder conserva ventana confirmada y misión")

func test_duplicate_definition() -> void:
	var e: Play = setup_info()
	enter_info(e)
	burn_metal(e, token(e, "laton"))
	var state: Dictionary = e.get_authority_snapshot()
	var copies: Array[String] = []
	for id: String in state.instances:
		if state.instances[id].definition_id == "financiacion" and copies.size() < 2:
			move(state, id, "p1", "mazo")
			copies.append(id)
	check(e._state.try_load(state).ok and copies.size() == 2, "Dos instancias de una misma definición en el mazo")
	activate(e)
	check(e.get_view("p1").resolution.observed_card.instance_id == copies[1], "La vista identifica la instancia de cima exacta")
	reply(e, "eliminar")
	state = e.get_authority_snapshot()
	check(copies[1] in state.zones.eliminadas.cards and copies[0] == state.zones.p1_mazo.cards.back(), "Elimina sólo copia superior sin confundir definición")

func test_natural_purchase(count: int) -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("info_buy_natural_%d" % count, F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparación natural compra II")
	var purchased: bool = false
	for turn: int in 220:
		if purchased or failures > 0: break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			natural_hand(e)
			state = e.get_authority_snapshot()
			var id: String = card_id(e, Play.INFO_CARD)
			var player: Dictionary = state.players[0]
			if id in state.zones.mercado.cards:
				if Play.Training.unlocked_level(player.training) >= 2 and player.turn_resources.recursos >= 3 and not state.zones.p1_mazo.cards.is_empty():
					var intent: Dictionary = send(e, owner, "comprar_carta", {"instance_id": id, "nivel_ii": true})
					if count == 2:
						e = restored(e)
						var pending: Dictionary = e.export_authority_entry()
						check(e.submit(owner, intent).ok and e.export_authority_entry() == pending, "Restauracion y reenvio de compra pendiente exactos")
					var answer: Dictionary = reply(e, "eliminar")
					if count == 2:
						e = restored(e)
						var closed: Dictionary = e.export_authority_entry()
						check(e.submit(owner, answer).ok and e.export_authority_entry() == closed, "Restauracion y reenvio de compra cerrada exactos")
						var corrupt: Dictionary = closed.duplicate(true)
						corrupt.snapshot.zones.mercado.cards.reverse()
						var empty: Play = Play.new(F.catalog(), F.manifest())
						check(not empty.restore_match(closed.snapshot.match_id, Source.new(corrupt)).ok and empty.get_authority_snapshot().is_empty(), "Restauracion rechaza reposicion alterada")
					purchased = true
			else: natural_buy(e, "e2_monedas", true)
		finish_turn(e)
	check(purchased, "Compra II reanudable alcanzada sin editar estado %dp" % count)
	if purchased: print("INFO_PURCHASE_NATURAL_OK players=", count, " turns=", e.get_authority_snapshot().turn.number)

class SyntheticEmptyMarketPlay extends Play:
	# Precondicion tecnica reproducible, no recorrido natural ni nueva regla.
	# La identidad propia impide mezclar su checkpoint con el perfil ordinario.
	func _expected_identity() -> String:
		return "synthetic_empty_market_" + super._expected_identity().sha256_text()

	func prepare_match(match_id: String, seats: Array, first_player_id: String, seed: int) -> Dictionary:
		var prepared: Dictionary = super.prepare_match(match_id, seats, first_player_id, seed)
		if not prepared.ok:
			return prepared
		var state: Dictionary = get_authority_snapshot()
		state.turn.phase = "libre"
		state.players[0].training = 9
		state.players[0].burn_limit = 3
		state.players[0].turn_resources.recursos = 5
		state.zones.eliminadas.cards.append_array(state.zones.mazo_mercado.cards)
		state.zones.mazo_mercado.cards.clear()
		var loaded: Dictionary = _state.try_load(state)
		if loaded.ok:
			_checkpoint = state.duplicate(true)
		return loaded

func restored_synthetic(e: SyntheticEmptyMarketPlay) -> SyntheticEmptyMarketPlay:
	var copy: SyntheticEmptyMarketPlay = SyntheticEmptyMarketPlay.new(F.catalog(), F.manifest())
	check(copy.restore_match(e.get_authority_snapshot().match_id, Source.new(e.export_authority_entry())).ok, "Restauracion sintetica desde preparacion reproducible")
	check(copy.export_authority_entry() == e.export_authority_entry(), "Checkpoint, comandos y estado sinteticos exactos")
	return copy

func test_exhausted_market_restore() -> void:
	var e: SyntheticEmptyMarketPlay = SyntheticEmptyMarketPlay.new(F.catalog(), F.manifest())
	check(e.prepare_match("info_synthetic_empty_market", F.seats(2), "p1", NATURAL_SEEDS[2]).ok, "Preparacion sintetica con Mercado agotado")
	var id: String = card_id(e, Play.INFO_CARD)
	var before: Dictionary = e.get_authority_snapshot()
	var top: String = before.zones.p1_mazo.cards.back()
	check(before.zones.mazo_mercado.cards.is_empty() and id in before.zones.mercado.cards and before.instances.size() == 102, "Precondicion agotada conserva las 82 instancias de Mercado y 20 iniciales")
	var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	var paused: Dictionary = e.get_authority_snapshot()
	check(paused.resolution.program_id == Play.INFO_BUY and paused.zones.mercado.cards.size() == 5 and id in paused.zones.p1_descarte.cards, "Compra pendiente sin reposicion prematura")
	check(paused.players[0].turn_resources.recursos == 2 and paused.players[0].turn_resources.mision == 1 and paused.authority.rng_state == before.authority.rng_state, "Pago y mision confirmados sin RNG de consulta")
	e = restored_synthetic(e)
	var reserved: Dictionary = e.export_authority_entry()
	check(e.submit("p1", intent).ok and e.export_authority_entry() == reserved, "Reenvio de compra agotada en ventana no duplica pago o mision")
	var expected_pool: Array = paused.zones.eliminadas.cards.duplicate()
	expected_pool.append(top)
	expected_pool.append(id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = paused.authority.rng_seed
	rng.state = paused.authority.rng_state
	Play.Cycle.new({}, "")._shuffle(expected_pool, rng)
	var expected_visible: String = expected_pool.pop_back()
	var answer: Dictionary = reply(e, "eliminar")
	var closed: Dictionary = e.get_authority_snapshot()
	check(closed.resolution == null and closed.zones.mercado.cards.size() == 6 and closed.zones.eliminadas.cards.is_empty(), "Primaria completa, comprada eliminada y reposicion reciclada")
	check(closed.zones.mazo_mercado.cards == expected_pool and closed.zones.mercado.cards.back() == expected_visible and closed.authority.rng_state == rng.state, "Orden y RNG de reposicion incluyen cima y comprada")
	check(closed.instances.size() == before.instances.size() and closed.instances[id].owner_id == null and closed.instances[top].owner_id == null, "Frontera reciclada conserva cantidad y reinicia propiedad")
	check(id not in closed.zones.p1_juego.cards and id not in closed.zones.p1_descarte.cards and top not in closed.zones.p1_mazo.cards, "No conserva Aliado comprado ni cima eliminada en zonas personales")
	e = restored_synthetic(e)
	var final_entry: Dictionary = e.export_authority_entry()
	check(e.submit("p1", answer).ok and e.export_authority_entry() == final_entry, "Reenvio de cierre reciclado no duplica eliminacion, reposicion ni RNG")
	check(e.submit("p1", intent).ok and e.export_authority_entry() == final_entry, "Reenvio tardio de compra tampoco la ejecuta de nuevo")
	var ordinary: Play = Play.new(F.catalog(), F.manifest())
	check(not ordinary.restore_match(closed.match_id, Source.new(final_entry)).ok and ordinary.get_authority_snapshot().is_empty(), "Checkpoint sintetico no entra al perfil ordinario")
	print("INFO_EXHAUSTED_RESTORE_OK")

func _run() -> void:
	for card: Dictionary in F.catalog().cartas: definitions[card.id] = card
	if OS.get_cmdline_user_args().has("--exhausted-only"):
		test_exhausted_market_restore()
		if failures == 0: print("E3_INTEGRATED_INFORMADOR_OK checks=", checks)
		quit(0 if failures == 0 else 1)
		return
	if not OS.get_cmdline_user_args().has("--natural-only"):
		for count: int in [2,3,4]:
			for choice: String in ["conservar", "eliminar"]: test_activation(count, choice)
		test_exhausted_market_restore()
		test_failure_boundaries()
		test_duplicate_definition()
		test_sources()
		test_empty_and_overflow()
		test_mission_capacity_boundary()
		test_buy_guards()
		for choice: String in ["conservar", "eliminar"]:
			for recycle: bool in [false, true]: test_purchase(choice, recycle)
		test_recycled_unpriced_card()
		test_privacy_and_guards()
		test_combat()
	if not OS.get_cmdline_user_args().has("--edges"):
		for count: int in [2,3,4]:
			var selected: bool = true
			for arg: String in OS.get_cmdline_user_args():
				if arg.begins_with("--players="): selected = arg == "--players=" + str(count)
			if selected:
				test_natural(count)
				test_natural_purchase(count)
	if failures == 0: print("E3_INTEGRATED_INFORMADOR_OK checks=", checks)
	quit(0 if failures == 0 else 1)
