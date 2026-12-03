extends SceneTree
## Ensayo integrado Lanzamonedas: umbrales, objetivos, ventanas y victoria.
const Play = preload("res://scripts/game/integrated_lanzamonedas_play.gd")
const F = preload("res://tests/integrated_lanzamonedas_fixtures.gd")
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


func card_id(e: Play, definition: String) -> String:
	for id: String in e.get_authority_snapshot().instances:
		if e.get_authority_snapshot().instances[id].definition_id == definition:
			return id
	return ""

func setup_lan(count: int = 2, copies: int = 1, second_owner: bool = false) -> Play:
	var e: Play = scenario(count, copies, second_owner)
	var state: Dictionary = e.get_authority_snapshot()
	state.turn.phase = "libre"
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	move(state, card_id(e, Play.LAN_CARD), "p1", "mano")
	move(state, card_id(e, Play.ASE_CARD), "p1", "mano")
	check(e._state.try_load(state).ok, "Escenario integrado v?lido")
	return e

func token(e: Play, metal: String = "acero") -> Dictionary:
	for item: Dictionary in e.get_authority_snapshot().players[0].metals:
		if item.metal == metal:
			return {"tipo": "ficha", "id": item.token_id}
	return {}

func steel_card(e: Play) -> Dictionary:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.instances:
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if definition.tipo == "entrenamiento" and "acero" in definition.metales:
			move(state, id, "p1", "mano")
			check(e._state.try_load(state).ok, "Acero de carta disponible")
			return {"tipo": "carta", "id": id}
	return {}

func burn(e: Play, origin: Dictionary) -> void:
	send(e, "p1", "quemar_metal", {"metal": "acero", "origen": origin})

func enter_lan(e: Play) -> void:
	send(e, "p1", "jugar_aliado", {"instance_id": card_id(e, Play.LAN_CARD)})

func primary(e: Play) -> void:
	send(e, "p1", "activar_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD)})

func react(e: Play, option: String) -> void:
	var state: Dictionary = e.get_authority_snapshot()
	var actor: String = state.resolution.pending.recipients[0]
	send(e, actor, "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [option]})

func test_thresholds(count: int) -> void:
	var e: Play = setup_lan(count)
	var id: String = card_id(e, Play.LAN_CARD)
	var target: String = soldier(e)
	reject(e, "p1", "activar_lanzamonedas", {"instance_id": id})
	enter_lan(e)
	reject(e, "p1", "activar_lanzamonedas", {"instance_id": id})
	burn(e, token(e))
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": target})
	primary(e)
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 7, "Primaria observa acero y gana dos")
	reject(e, "p1", "activar_lanzamonedas", {"instance_id": id})
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": target})
	burn(e, steel_card(e))
	var before: Dictionary = e.get_authority_snapshot()
	var intent: Dictionary = send(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": target})
	var state: Dictionary = e.get_authority_snapshot()
	check(state.resolution != null and state.players[0].turn_resources.ataque == 7 and state.players[0].burned == before.players[0].burned, "Secundaria no paga combate ni acero")
	check(state.target_id == before.target_id and state.outcome == before.outcome and state.players[1].health == before.players[1].health, "Derrota directa conserva Target, salud y final")
	var hide: String = hide_in_hand(e, "p2")[0]
	for viewer: String in state.player_order:
		if viewer != "p2":
			var view: Dictionary = e.get_view(viewer)
			check(view.resolution == {"kind": "reaccion", "pending_recipients": []} and not JSON.stringify(view).contains(hide) and not JSON.stringify(view).contains(intent.action_id), "Privacidad de ventana " + viewer)
	reject(e, "p1", "activar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "origen": {}, "ally_id": target})
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": target})
	react(e, hide)
	check(target in e.get_authority_snapshot().zones.p2_juego.cards, "Esconderse salva Defensor")
	var entry: Dictionary = e.export_authority_entry()
	check(e.submit("p1", intent).ok and e.export_authority_entry() == entry, "Reenv?o no repite derrota")
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": target})

func test_sources() -> void:
	for kind: String in ["ficha", "carta", "atium", "fulgurar"]:
		var e: Play = setup_lan()
		var origin: Dictionary = token(e)
		var hand_lan: String = card_id(e, Play.LAN_CARD)
		reject(e, "p1", "quemar_metal", {"metal": "acero", "origen": {"tipo": "carta", "id": hand_lan}})
		var refresh_state: Dictionary = e.get_authority_snapshot()
		var refresh_id: String = ""
		for item: Dictionary in refresh_state.players[0].metals:
			if item.metal == "acero":
				item.exhausted = true
				refresh_id = item.token_id
		check(e._state.try_load(refresh_state).ok, "Ficha agotada para rechazo de Aliado")
		reject(e, "p1", "refrescar_metal", {"instance_id": hand_lan, "token_id": refresh_id})
		for item: Dictionary in refresh_state.players[0].metals:
			if item.token_id == refresh_id: item.exhausted = false
		check(e._state.try_load(refresh_state).ok, "Restituir escenario de fuente")
		if kind == "carta":
			origin = steel_card(e)
		elif kind == "fulgurar":
			origin.tipo = "fulgurar"
		elif kind == "atium":
			var state: Dictionary = e.get_authority_snapshot()
			state.players[0].metals.append({"token_id": "atium_lan", "metal": "atium", "used_this_turn": false, "exhausted": false})
			state.players[0].persistent.atium += 1
			check(e._state.try_load(state).ok, "Atium t?cnico v?lido")
			origin = {"tipo": "ficha", "id": "atium_lan"}
		burn(e, origin)
		enter_lan(e)
		primary(e)
		var state: Dictionary = e.get_authority_snapshot()
		check(state.players[0].burned.acero == 1 and state.players[0].turn_resources.ataque == 7, "Acero previo a entrar: " + kind)
		check(state.players[0].burned.get("atium", 0) == (1 if kind == "atium" else 0), "Atium observa ambos tipos")
		reject(e, "p1", "adicional_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": soldier(e)})
		if kind == "fulgurar":
			var fuel: Dictionary = steel_card(e)
			send(e, "p1", "refrescar_metal", {"instance_id": fuel.id, "token_id": origin.id})
			check(e.get_authority_snapshot().players[0].burned.acero == 1, "Refresco no suma observaci?n")
			origin.tipo = "ficha"
			reject(e, "p1", "quemar_metal", {"metal": "acero", "origen": origin})
		# Aliado nunca es combustible ni refresco.
		var id: String = card_id(e, Play.LAN_CARD)
		reject(e, "p1", "quemar_metal", {"metal": "acero", "origen": {"tipo": "carta", "id": id}})
		reject(e, "p1", "refrescar_metal", {"instance_id": id, "token_id": token(e).id})

func test_asesinar_and_targets() -> void:
	for use: bool in [true, false]:
		var e: Play = setup_lan()
		enter_lan(e)
		send(e, "p1", "jugar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "aplicar": true, "origen": token(e), "market_id": null})
		primary(e)
		send(e, "p1", "activar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "origen": steel_card(e), "ally_id": soldier(e)})
		reject(e, "p1", "adicional_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": soldier(e)})
		react(e, hide_in_hand(e, "p2")[0] if use else "pasar")
		var state: Dictionary = e.get_authority_snapshot()
		var brazo: String = card_id(e, "mercado_02_f04_derecha")
		move(state, brazo, "p2", "juego")
		check(e._state.try_load(state).ok, "Segundo Defensor para Lanzamonedas")
		var before: int = state.players[0].turn_resources.ataque
		send(e, "p1", "adicional_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": brazo})
		if e.get_authority_snapshot().resolution != null:
			react(e, "pasar")
		check(brazo in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == before, "Dos aceros de Asesinar observados y derrota separada")
	# Lanzamonedas como objetivo, protegido y no protegido.
	for route: String in ["ordinario", "asesinar"]:
		for use: bool in [true, false]:
			var e: Play = setup_lan()
			var state: Dictionary = e.get_authority_snapshot()
			var lan: String = card_id(e, Play.LAN_CARD)
			move(state, lan, "p2", "juego")
			check(e._state.try_load(state).ok, "Lanzamonedas rival en juego")
			if route == "ordinario":
				send(e, "p1", "entrar_combate")
				reject(e, "p1", "atacar_aliado", {"instance_id": lan})
			else:
				send(e, "p1", "jugar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "aplicar": true, "origen": token(e), "market_id": null})
				var fuel: Dictionary = steel_card(e)
				reject(e, "p1", "activar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "origen": fuel, "ally_id": lan})
			state = e.get_authority_snapshot()
			move(state, soldier(e), "p2", "descarte")
			check(e._state.try_load(state).ok, "Sin protecci?n Defensor")
			var before: int = state.players[0].turn_resources.ataque
			if route == "ordinario":
				send(e, "p1", "atacar_aliado", {"instance_id": lan})
			else:
				send(e, "p1", "activar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "origen": steel_card(e), "ally_id": lan})
			check(e.get_authority_snapshot().players[0].turn_resources.ataque == before - (3 if route == "ordinario" else 0), "Defensa 3 o derrota sin gasto")
			react(e, hide_in_hand(e, "p2")[0] if use else "pasar")
			check((lan in e.get_authority_snapshot().zones.p2_juego.cards) == use, "Salvar/omitir Lanzamonedas " + route)

func test_guards_level() -> void:
	var e: Play = setup_lan(3, 2, true)
	enter_lan(e)
	burn(e, token(e))
	burn(e, steel_card(e))
	primary(e)
	var id: String = card_id(e, Play.LAN_CARD)
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": soldier(e)})
	for payload: Dictionary in [{}, {"instance_id": 4}, {"instance_id": id, "extra": 1}]:
		reject(e, "p1", "activar_lanzamonedas", payload)
	for payload: Dictionary in [{}, {"instance_id": id, "ally_id": 4}, {"instance_id": id, "ally_id": id}, {"instance_id": id, "ally_id": "ausente"}]:
		reject(e, "p1", "adicional_lanzamonedas", payload)
	var bad: Dictionary = F.manifest()
	bad.market_cards[bad.market_cards.find(Play.LAN_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), bad).is_supported(), "Cantidad cerrada")
	var cat: Dictionary = F.catalog()
	for card: Dictionary in cat.cartas:
		if card.id == Play.LAN_CARD: card.coste_compra = 4
	check(not Play.new(cat, F.manifest()).is_supported(), "Descriptor fijado")
	cat = F.catalog()
	for source: Dictionary in cat.fuentes:
		if source.id == "src_005_mercado_1": source.sha256 = "a".repeat(64)
	check(not Play.new(cat, F.manifest()).is_supported(), "Fuente fijada")
	var old_script = preload("res://scripts/game/integrated_asesinar_play.gd")
	var old_fixture = preload("res://tests/integrated_asesinar_fixtures.gd")
	var old = old_script.new(old_fixture.catalog(), old_fixture.manifest())
	check(old.prepare_match("old_lan", old_fixture.seats(2), "p1", 21290).ok, "Perfil anterior preparado para rechazo cruzado")
	var empty: Play = Play.new(F.catalog(), F.manifest())
	check(not empty.restore_match("old_lan", Source.new(old.export_authority_entry())).ok and empty.get_authority_snapshot().is_empty(), "Carga cruzada rechazada")
	e = setup_lan()
	var state: Dictionary = e.get_authority_snapshot()
	id = card_id(e, Play.LAN_CARD)
	for z: Dictionary in state.zones.values(): z.cards.erase(id)
	state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_front())
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.players[0].turn_resources.recursos = 5
	check(e._state.try_load(state).ok, "Compra nivel II t?cnica")
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state = e.get_authority_snapshot()
	check(id in state.zones.eliminadas.cards and state.players[0].turn_resources.ataque == 7 and state.players[0].burned.is_empty(), "Nivel II primaria gratis y elimina")
	reject(e, "p1", "activar_lanzamonedas", {"instance_id": id})
	reject(e, "p1", "adicional_lanzamonedas", {"instance_id": id, "ally_id": soldier(e)})
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": true})

func test_direct_and_combat_cost() -> void:
	for count: int in [2, 3, 4]:
		var e: Play = setup_lan(count, 0)
		var state: Dictionary = e.get_authority_snapshot()
		var brazo: String = card_id(e, "mercado_02_f04_derecha")
		move(state, brazo, "p2", "juego")
		if count >= 3: state.target_id = "p3"
		check(e._state.try_load(state).ok, "Dos Defensores y Target ajeno")
		enter_lan(e)
		burn(e, token(e))
		burn(e, steel_card(e))
		reject(e, "p1", "adicional_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": brazo})
		primary(e)
		send(e, "p1", "adicional_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": brazo})
		state = e.get_authority_snapshot()
		check(state.resolution == null and brazo in state.zones.p2_descarte.cards and not soldier(e).is_empty() and state.players[0].turn_resources.ataque == 7, "Derrota directa sin reactor elige entre dos Defensores")
		check(state.target_id == ("p3" if count >= 3 else null), "Target no limita derrota directa")
		# En esta misma autoridad, ataque ordinario a Lanzamonedas sin reacci?n.
		e = setup_lan(count, 0)
		state = e.get_authority_snapshot()
		var id: String = card_id(e, Play.LAN_CARD)
		move(state, id, "p2", "juego")
		move(state, soldier(e), "p2", "descarte")
		state.players[0].turn_resources.ataque = 2
		check(e._state.try_load(state).ok, "Ataque insuficiente a Lanzamonedas")
		send(e, "p1", "entrar_combate")
		reject(e, "p1", "atacar_aliado", {"instance_id": id})
		state = e.get_authority_snapshot()
		state.players[0].turn_resources.ataque = 3
		check(e._state.try_load(state).ok, "Defensa exacta")
		send(e, "p1", "atacar_aliado", {"instance_id": id})
		check(id in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Ataque ordinario paga exactamente tres")

const LAN_SEEDS: Dictionary = {2: 2317146, 3: 3843001, 4: 631731}

func test_natural(count: int) -> void:
	print("LAN_NATURAL ", count)
	var e: Play = Play.new(F.catalog(), F.manifest())
	var prepared: Dictionary = e.prepare_match("lan_natural_%d" % count, F.seats(count), "p1", LAN_SEEDS[count])
	check(prepared.ok, "Preparaci?n natural Lanzamonedas " + str(prepared))
	var bought: bool = false
	var bought_ally: bool = false
	var bought_hide: bool = false
	var reacted: bool = false
	var persisted: bool = false
	var activated: int = 0
	for turn: int in 180:
		if failures > 0 or reacted:
			break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		state = e.get_authority_snapshot()
		var id: String = card_id(e, Play.LAN_CARD)
		if owner == "p1":
			if id in state.zones.p1_juego.cards:
				persisted = true
			elif id in state.zones.p1_mano.cards:
				enter_lan(e)
			state = e.get_authority_snapshot()
			if id in state.zones.p1_juego.cards:
				var source: Dictionary = natural_source(state, owner, "acero", id)
				if not source.is_empty():
					burn(e, source)
					primary(e)
					activated += 1
					source = natural_source(e.get_authority_snapshot(), owner, "acero", id)
					if not source.is_empty() and not soldier(e).is_empty() and not hide_in_hand(e, "p2").is_empty():
						burn(e, source)
						var intent: Dictionary = send(e, owner, "adicional_lanzamonedas", {"instance_id": id, "ally_id": soldier(e)})
						e = restored(e)
						var reserved: Dictionary = e.export_authority_entry()
						check(e.submit(owner, intent).ok and e.export_authority_entry() == reserved, "Reenv?o en ventana restaurada sin duplicaci?n")
						react(e, hide_in_hand(e, "p2")[0])
						e = restored(e)
						reacted = true
		natural_hand(e)
		if owner == "p1" and not bought:
			bought = natural_buy(e, Play.LAN_CARD)
			if not bought: natural_buy(e, "e2_monedas", true)
		elif owner == "p2":
			if not bought_ally:
				bought_ally = natural_buy(e, "mercado_05_f01_derecha")
			elif not bought_hide:
				bought_hide = natural_buy(e, Play.HIDE_CARD)
			if not bought_hide: natural_buy(e, "e2_monedas", true)
		finish_turn(e)
	check(bought and bought_ally and bought_hide and reacted, "Compra/ciclo/umbrales/reacci?n naturales %dp" % count)
	if not reacted:
		return
	for turn: int in 240:
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada":
			break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			var id: String = card_id(e, Play.LAN_CARD)
			state = e.get_authority_snapshot()
			persisted = persisted or id in state.zones.p1_juego.cards
			var source: Dictionary = natural_source(state, owner, "acero", id)
			if id in state.zones.p1_juego.cards and not source.is_empty():
				burn(e, source)
				primary(e)
				activated += 1
			natural_hand(e)
			natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		if owner == "p1" and not soldier(e).is_empty() and state.players[0].turn_resources.ataque >= 2:
			send(e, owner, "entrar_combate")
			send(e, owner, "atacar_aliado", {"instance_id": soldier(e)})
			if e.get_authority_snapshot().resolution != null:
				react(e, "pasar")
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" else 0)
	check(persisted and activated >= 2, "Aliado permanece y primaria se renueva en otro turno")
	check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.winner_id == "p1" and e.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "Victoria natural Lanzamonedas %dp" % count)
	if e.get_authority_snapshot().lifecycle == "finalizada":
		e = restored(e)

func _run() -> void:
	for card: Dictionary in F.catalog().cartas:
		definitions[card.id] = card
	if not OS.get_cmdline_user_args().has("--natural-only"):
		for count: int in [2, 3, 4]:
			test_thresholds(count)
		test_sources()
		test_asesinar_and_targets()
		test_guards_level()
		test_direct_and_combat_cost()
	if not OS.get_cmdline_user_args().has("--edges"):
		for count: int in [2, 3, 4]:
			var selected: bool = true
			for arg: String in OS.get_cmdline_user_args():
				if arg.begins_with("--players="): selected = arg == "--players=" + str(count)
			if selected: test_natural(count)
	if failures == 0:
		print("E3_INTEGRATED_LANZAMONEDAS_OK checks=", checks)
	quit(0 if failures == 0 else 1)
