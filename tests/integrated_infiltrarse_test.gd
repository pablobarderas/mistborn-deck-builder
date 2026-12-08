extends SceneTree
## Infiltrarse integrado: REG-012–026/069/070; ensayo cerrado 2–4.
const Play = preload("res://scripts/game/integrated_infiltrarse_play.gd")
const F = preload("res://tests/integrated_infiltrarse_fixtures.gd")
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

const NATURAL_SEEDS: Dictionary = {2: 1243, 3: 233, 4: 877}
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
		if id != excluded and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD, Play.INF_CARD] and definition.tipo in ["accion", "entrenamiento"] and metal in definition.metales:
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
		elif definition.tipo in ["accion", "entrenamiento"] and definition.id not in [Play.HIDE_CARD, Play.CARD, Play.ASE_CARD, Play.INF_CARD]:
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
	if state.instances[selected].definition_id in [Play.INFO_CARD, Play.INF_CARD]:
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

func load_technical(e: Play, state: Dictionary) -> void:
	check(e._state.try_load(state).ok, "Precondición técnica válida")

func setup_inf(count: int = 2) -> Play:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.is_supported() and e.prepare_match("inf_%d_%d" % [count, serial], F.seats(count), "p1", SEEDS[count]).ok, "Perfil preparado")
	send(e, "p1", Play.START_TURN_ACTION, {"turn_number": 1})
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	state.players[0].turn_resources = {"recursos": 0, "ataque": 0, "mision": 0}
	move(state, card_id(e, Play.INF_CARD), "p1", "mano")
	load_technical(e, state)
	return e

func fuel(e: Play, metal: String = "bronce", definition_id: String = "") -> Dictionary:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.instances:
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if (definition_id.is_empty() and definition.tipo == "entrenamiento" and metal in definition.metales) or definition.id == definition_id:
			move(state, id, "p1", "mano")
			load_technical(e, state)
			return {"tipo": "carta", "id": id}
	return {}

func primary(e: Play, origin: Dictionary, apply: bool = true) -> Dictionary:
	return send(e, "p1", "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "aplicar": apply, "origen": origin})

func additional(e: Play, origin: Dictionary) -> Dictionary:
	return send(e, "p1", "activar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "origen": origin})

func test_sources(count: int, kind: String) -> void:
	var e: Play = setup_inf(count)
	var id: String = card_id(e, Play.INF_CARD)
	var source: Dictionary = token(e, "bronce")
	var second: Dictionary = fuel(e)
	if kind == "carta":
		var swapped: Dictionary = source
		source = second
		second = swapped
	elif kind == "savant": source = fuel(e, "bronce", Play.HIDE_CARD)
	elif kind == "atium":
		var state: Dictionary = e.get_authority_snapshot()
		state.players[0].metals.append({"token_id": "atium_inf", "metal": "atium", "used_this_turn": false, "exhausted": false})
		state.players[0].persistent.atium += 1
		load_technical(e, state)
		source = {"tipo": "ficha", "id": "atium_inf"}
	elif kind == "fulgurar": source.tipo = "fulgurar"
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": second})
	var before: Dictionary = e.get_authority_snapshot()
	var intent: Dictionary = primary(e, source)
	var state: Dictionary = e.get_authority_snapshot()
	check(state.players[0].turn_resources == {"recursos": 2, "ataque": 4 if kind == "savant" else 2, "mision": 0}, "REG-069 primaria/Savant " + kind)
	check(state.players[0].burned.get("acero", 0) == 0 and state.players[0].burned.get("laton", 0) == 0, "Sin observaciones de acero/latón espurias")
	if kind == "atium": check(state.players[0].burned.atium == 1 and state.players[0].burned.bronce == 1, "Atium cuenta como ambos metales")
	check(state.zones.p1_juego.cards.has(id), "Carta en juego")
	check(e.submit("p1", intent).ok and e.get_authority_snapshot() == state, "Reenvío primaria idempotente")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": source})
	reject(e, "p2", "activar_infiltrarse", {"instance_id": id, "origen": second})
	# Otra acción intermedia no altera la habilitación de esta instancia.
	send(e, "p1", "quemar_metal", {"metal": "cobre", "origen": token(e, "cobre")})
	intent = additional(e, second)
	state = e.get_authority_snapshot()
	check(state.players[0].turn_resources == {"recursos": 2, "ataque": 5 if kind == "savant" else 3, "mision": 2}, "Dos pagos distintos y misión en reserva")
	check(state.missions == before.missions, "No avanza misión automáticamente")
	check(e.submit("p1", intent).ok and e.get_authority_snapshot() == state, "Reenvío adicional idempotente")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": token(e, "bronce")})
	var other_view: String = JSON.stringify(e.get_view("p2"))
	for hidden: String in state.zones.p1_mano.cards:
		check(not other_view.contains(JSON.stringify(hidden)), "Mano ajena privada")
	check(not e.get_view("p2").has("authority"), "Recibos no se proyectan")

func test_omission_and_metal() -> void:
	var e: Play = setup_inf()
	var id: String = card_id(e, Play.INF_CARD)
	primary(e, {}, false)
	check(e.get_authority_snapshot().players[0].burned.is_empty(), "REG-070 omitir no quema")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": token(e, "bronce")})
	for metal: String in ["cobre", "bronce"]:
		e = setup_inf()
		id = card_id(e, Play.INF_CARD)
		send(e, "p1", "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": id}})
		check(e.get_authority_snapshot().players[0].turn_resources == {"recursos": 0, "ataque": 0, "mision": 0}, "Metal sin Acción ni Savant propio")
		reject(e, "p1", "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": id}})
		reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": token(e, "bronce")})
	e = setup_inf()
	var hide: Dictionary = fuel(e, "cobre", Play.HIDE_CARD)
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].health = 30
	load_technical(e, state)
	send(e, "p1", "jugar_esconderse", {"instance_id": hide.id, "aplicar": true, "origen": {"tipo": "carta", "id": card_id(e, Play.INF_CARD)}})
	check(e.get_authority_snapshot().players[0].health == 33 and e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Infiltrarse cobre alimenta Esconderse sin Savant propio")
	e = setup_inf()
	var origin: Dictionary = token(e, "bronce")
	origin.tipo = "fulgurar"
	send(e, "p1", "quemar_metal", {"metal": "bronce", "origen": origin})
	send(e, "p1", "refrescar_metal", {"instance_id": card_id(e, Play.INF_CARD), "token_id": origin.id})
	origin.tipo = "ficha"
	reject(e, "p1", "quemar_metal", {"metal": "bronce", "origen": origin})
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Refresco no ejecuta Acción")

func test_guards() -> void:
	for field: String in ["recursos", "ataque", "mision"]:
		var e: Play = setup_inf()
		if field == "mision": primary(e, token(e, "bronce"))
		var second: Dictionary = fuel(e)
		var state: Dictionary = e.get_authority_snapshot()
		state.players[0].turn_resources[field] = Play.Registry.MAX_INT
		load_technical(e, state)
		reject(e, "p1", "activar_infiltrarse" if field == "mision" else "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "origen": second} if field == "mision" else {"instance_id": card_id(e, Play.INF_CARD), "aplicar": true, "origen": token(e, "bronce")})
	var e: Play = setup_inf()
	var id: String = card_id(e, Play.INF_CARD)
	for invalid: Variant in [null, 3, [], {}, "inexistente"]:
		reject(e, "p1", "jugar_infiltrarse", {"instance_id": invalid, "aplicar": true, "origen": token(e, "bronce")})
	reject(e, "p1", "jugar_accion", {"instance_id": id, "aplicar": true, "metal": "bronce", "origen": token(e, "bronce")})
	reject(e, "p1", "jugar_infiltrarse", {"instance_id": id, "aplicar": true, "origen": {"tipo": "carta", "id": id}})
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].burn_limit = 1
	state.players[0].training = 2
	load_technical(e, state)
	send(e, "p1", "quemar_metal", {"metal": "cobre", "origen": token(e, "cobre")})
	reject(e, "p1", "jugar_infiltrarse", {"instance_id": id, "aplicar": true, "origen": token(e, "bronce")})
	# Fulgurar no consume el cupo ordinario ya agotado.
	var flare: Dictionary = token(e, "bronce")
	flare.tipo = "fulgurar"
	primary(e, flare)
	var second: Dictionary = fuel(e)
	additional(e, second)
	send(e, "p1", "entrar_combate")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": token(e, "bronce")})
	e = setup_inf()
	state = e.get_authority_snapshot()
	state.players[0].metals.append({"token_id": "atium_guard", "metal": "atium", "used_this_turn": false, "exhausted": false})
	state.players[0].persistent.atium += 1
	load_technical(e, state)
	reject(e, "p1", "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "aplicar": true, "origen": {"tipo": "fulgurar", "id": "atium_guard"}})
	state = e.get_authority_snapshot()
	for t: Dictionary in state.players[0].metals:
		if t.metal == "bronce": t.exhausted = true
	load_technical(e, state)
	reject(e, "p1", "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "aplicar": true, "origen": token(e, "bronce")})

func place_market(e: Play) -> String:
	var id: String = card_id(e, Play.INF_CARD)
	var state: Dictionary = e.get_authority_snapshot()
	for zone: Dictionary in state.zones.values(): zone.cards.erase(id)
	state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_back())
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.players[0].turn_resources.recursos = 5
	load_technical(e, state)
	return id

func test_purchase(recycle: bool) -> void:
	var e: Play = setup_inf()
	var id: String = place_market(e)
	var state: Dictionary = e.get_authority_snapshot()
	if recycle:
		state.zones.eliminadas.cards.append_array(state.zones.mazo_mercado.cards)
		state.zones.mazo_mercado.cards.clear()
		load_technical(e, state)
	var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state = e.get_authority_snapshot()
	check(state.players[0].turn_resources == {"recursos": 4, "ataque": 2, "mision": 0} and state.players[0].burned.is_empty(), "Nivel II gratis solo primaria tras pagar tres")
	check(state.zones.mercado.cards.size() == 6 and id not in state.zones.p1_juego.cards and id not in state.zones.p1_descarte.cards, "Compra II elimina y repone")
	check((id in state.zones.eliminadas.cards and state.instances[id].owner_id == "p1") if not recycle else (state.zones.eliminadas.cards.is_empty() and state.instances[id].owner_id == null), "Reciclado conserva identidad única")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": id, "origen": token(e, "bronce")})
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": true})
	check(e.submit("p1", intent).ok and e.get_authority_snapshot() == state, "Compra reenviada no duplica")

func test_identity() -> void:
	var manifest: Dictionary = F.manifest()
	check(manifest.market_cards.size() == 82 and manifest.market_cards.count("e2_mision") == 14 and manifest.market_cards.count(Play.INF_CARD) == 1, "Manifiesto 72 + 10")
	manifest.market_cards[manifest.market_cards.find(Play.INF_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), manifest).is_supported(), "Rechaza manifiesto adulterado")
	var catalog: Dictionary = F.catalog()
	for card: Dictionary in catalog.cartas:
		if card.id == Play.INF_CARD: card.habilidades[0].efectos[0].cantidad = 3
	check(not Play.new(catalog, F.manifest()).is_supported(), "Rechaza descriptor adulterado")
	check(JSON.parse_string(FileAccess.get_file_as_string("res://data/infiltrarse.json")).cartas[0].revision.estado == "borrador", "Borrador persistente intacto")
	var e: Play = setup_inf()
	var entry: Dictionary = e.export_authority_entry()
	var old: RefCounted = preload("res://scripts/game/integrated_informador_play.gd").new(F.Base.catalog(), F.Base.manifest())
	check(not old.restore_match(entry.snapshot.match_id, Source.new(entry)).ok, "Carga cruzada incompatible")

func test_reactions() -> void:
	for use: bool in [true, false]:
		var e: Play = setup_inf(3)
		var state: Dictionary = e.get_authority_snapshot()
		var defender: String = card_id(e, "mercado_05_f01_derecha")
		var ally: String = card_id(e, Play.INFO_CARD)
		move(state, defender, "p2", "juego")
		move(state, ally, "p2", "juego")
		var hide: String = card_id(e, Play.HIDE_CARD)
		move(state, hide, "p2", "mano")
		load_technical(e, state)
		primary(e, token(e, "bronce"))
		var origin: Dictionary = fuel(e)
		additional(e, origin)
		send(e, "p1", "entrar_combate")
		reject(e, "p1", "atacar_aliado", {"instance_id": ally})
		send(e, "p1", "atacar_aliado", {"instance_id": defender})
		state = e.get_authority_snapshot()
		check(state.players[0].turn_resources.ataque == 1 and state.resolution != null, "Combate Infiltrarse paga Defensor antes de reacción")
		reject(e, "p1", "activar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "origen": token(e, "bronce")})
		check(not JSON.stringify(e.get_view("p1").resolution).contains(hide), "Ventana ajena no filtra fuente")
		send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [hide if use else "pasar"]})
		state = e.get_authority_snapshot()
		check(state.players[0].turn_resources.ataque == 1 and (defender in state.zones.p2_juego.cards) == use, "Rescate u omisión conserva combate gastado")
	var e: Play = setup_inf()
	var state: Dictionary = e.get_authority_snapshot()
	var info: String = card_id(e, Play.INFO_CARD)
	move(state, info, "p1", "juego")
	load_technical(e, state)
	send(e, "p1", "quemar_metal", {"metal": "laton", "origen": token(e, "laton")})
	send(e, "p1", "activar_informador", {"instance_id": info})
	reject(e, "p1", "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "aplicar": true, "origen": token(e, "bronce")})

func test_observers_and_capacity() -> void:
	for counter: String in ["atium", "bronce"]:
		var e: Play = setup_inf()
		var state: Dictionary = e.get_authority_snapshot()
		state.players[0].metals.append({"token_id": "atium_cap", "metal": "atium", "used_this_turn": false, "exhausted": false})
		state.players[0].persistent.atium += 1
		state.players[0].burned[counter] = Play.Registry.MAX_INT
		load_technical(e, state)
		reject(e, "p1", "jugar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "aplicar": true, "origen": {"tipo": "ficha", "id": "atium_cap"}})
	var e: Play = setup_inf()
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].training = 14
	var previous_character: String = state.players[0].character_id
	for player: Dictionary in state.players:
		if player.character_id == "marsh": player.character_id = previous_character
	state.players[0].character_id = "marsh"
	state.players[0].metals.append({"token_id": "atium_observed", "metal": "atium", "used_this_turn": false, "exhausted": false})
	state.players[0].persistent.atium += 1
	move(state, card_id(e, Play.INFO_CARD), "p1", "juego")
	move(state, card_id(e, Play.LAN_CARD), "p1", "juego")
	load_technical(e, state)
	primary(e, {"tipo": "ficha", "id": "atium_observed"})
	send(e, "p1", Play.CHARACTER, {"nivel": 3, "aplicar": true})
	check(e.get_authority_snapshot().players[0].turn_resources == {"recursos": 2, "ataque": 5, "mision": 3}, "Atium sustituto habilita nivel III")
	send(e, "p1", Play.CHARACTER, {"nivel": 1, "aplicar": true})
	check(e.get_authority_snapshot().players[0].turn_resources.mision == 4, "Bronce sustituido también habilita Marsh nivel I")
	reject(e, "p1", "activar_informador", {"instance_id": card_id(e, Play.INFO_CARD)})
	reject(e, "p1", "activar_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD)})
	# El bronce consumido como Esconderse no permanece elegible como reacción.
	e = setup_inf()
	var hiding: Dictionary = fuel(e, "bronce", Play.HIDE_CARD)
	primary(e, hiding)
	check(hiding.id in e.get_authority_snapshot().zones.p1_juego.cards and not hiding.id in e.get_authority_snapshot().zones.p1_mano.cards, "Savant consume la fuente para todo otro uso")

func replay_check(e: Play, intent: Dictionary) -> Play:
	var copy: Play = restored(e)
	var entry: Dictionary = copy.export_authority_entry()
	check(copy.submit("p1", intent).ok and copy.export_authority_entry() == entry, "Restauración/reenvío no duplica efecto")
	var corrupt: Dictionary = entry.duplicate(true)
	corrupt.snapshot.players[0].turn_resources.ataque += 1
	var rejected: Play = Play.new(F.catalog(), F.manifest())
	check(not rejected.restore_match(entry.snapshot.match_id, Source.new(corrupt)).ok and rejected.get_authority_snapshot().is_empty(), "Replay rechaza reservas adulteradas")
	return copy

func test_exact_capacity_and_purchase_guards() -> void:
	var e: Play = setup_inf()
	var origin: Dictionary = fuel(e)
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].turn_resources = {"ataque": Play.Registry.MAX_INT - 3, "recursos": Play.Registry.MAX_INT - 2, "mision": Play.Registry.MAX_INT - 2}
	load_technical(e, state)
	primary(e, token(e, "bronce"))
	additional(e, origin)
	check(e.get_authority_snapshot().players[0].turn_resources == {"ataque": Play.Registry.MAX_INT, "recursos": Play.Registry.MAX_INT, "mision": Play.Registry.MAX_INT}, "Tres reservas alcanzan el tope exacto")
	e = setup_inf()
	var id: String = place_market(e)
	state = e.get_authority_snapshot()
	state.players[0].training = 2
	state.players[0].burn_limit = 1
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state.players[0].turn_resources.recursos = 2
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": false})
	state.players[0].turn_resources.recursos = 5
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	state.players[0].turn_resources.ataque = Play.Registry.MAX_INT
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	e = setup_inf()
	var flare: Dictionary = token(e, "bronce")
	flare.tipo = "fulgurar"
	primary(e, flare)
	send(e, "p1", "refrescar_metal", {"instance_id": fuel(e).id, "token_id": flare.id})
	flare.tipo = "ficha"
	reject(e, "p1", "activar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "origen": flare})

func test_mission_final() -> void:
	var e: Play = setup_inf()
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].turn_resources.mision = 100
	load_technical(e, state)
	var mission_ids: Array = state.missions.keys()
	for index: int in mission_ids.size():
		for position: int in (11 if index == 2 else 12):
			send(e, "p1", "avanzar_mision", {"mission_id": mission_ids[index]})
	state = e.get_authority_snapshot()
	state.players[0].turn_resources.mision = 0
	load_technical(e, state)
	primary(e, token(e, "bronce"))
	additional(e, fuel(e))
	check(e.get_authority_snapshot().lifecycle == "en_curso", "Misión adicional solo entra en reserva")
	send(e, "p1", "avanzar_mision", {"mission_id": mission_ids[2]})
	state = e.get_authority_snapshot()
	check(state.lifecycle == "finalizada" and state.outcome.reason == "tres_misiones" and state.players[0].turn_resources.mision == 1, "Tercera misión cierra con reserva restante")
	reject(e, "p1", "entrar_combate")
	reject(e, "p1", "activar_infiltrarse", {"instance_id": card_id(e, Play.INF_CARD), "origen": token(e, "bronce")})

func test_natural(count: int, purchase_ii: bool = false) -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("inf_natural_%d_%s" % [count, str(purchase_ii)], F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparación natural")
	var bought: bool = false
	var primary_count: int = 0
	var additional_count: int = 0
	var state: Dictionary = e.get_authority_snapshot()
	for turn: int in 420:
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada": break
		state = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			state = e.get_authority_snapshot()
			var id: String = card_id(e, Play.INF_CARD)
			if id in state.zones.p1_mano.cards:
				var first: Dictionary = natural_source(state, owner, "bronce", id)
				if not first.is_empty():
					var before: Dictionary = state.players[0].turn_resources.duplicate()
					var intent: Dictionary = primary(e, first)
					check(e.get_authority_snapshot().players[0].turn_resources.recursos == before.recursos + 2, "Primaria natural concede dos monedas")
					primary_count += 1
					if primary_count == 1 and count == 2: e = replay_check(e, intent)
					var second: Dictionary = natural_source(e.get_authority_snapshot(), owner, "bronce", id)
					if not second.is_empty():
						intent = additional(e, second)
						additional_count += 1
						if additional_count == 1 and count == 2: e = replay_check(e, intent)
			natural_hand(e)
			state = e.get_authority_snapshot()
			if not bought and purchase_ii:
				if id in state.zones.mercado.cards and state.players[0].turn_resources.recursos >= 3 and Play.Training.unlocked_level(state.players[0].training) >= 2:
					var before: Dictionary = state.players[0].turn_resources.duplicate()
					var burned: Dictionary = state.players[0].burned.duplicate()
					var intent: Dictionary = send(e, owner, "comprar_carta", {"instance_id": id, "nivel_ii": true})
					state = e.get_authority_snapshot()
					check(state.players[0].turn_resources == {"recursos": before.recursos - 1, "ataque": before.ataque + 2, "mision": before.mision} and state.players[0].burned == burned, "Compra II natural solo primaria sin quema")
					if count == 2: e = replay_check(e, intent)
					bought = true
				elif id not in state.zones.mercado.cards: natural_buy(e, "e2_monedas", true)
			elif not bought:
				bought = natural_buy(e, Play.INF_CARD)
				if not bought: natural_buy(e, "e2_monedas", true)
			elif primary_count >= 2 or purchase_ii: natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" and (additional_count >= 2 or purchase_ii and bought) else 0)
	check(bought and (purchase_ii or primary_count >= 2 and additional_count >= 2), "Compra/ciclo y dos escalones naturales 2–4")
	state = e.get_authority_snapshot()
	check(state.lifecycle == "finalizada" and state.outcome.winner_id == "p1" and state.outcome.reason == "ultimo_superviviente", "Victoria natural verificable")
	if state.lifecycle == "finalizada":
		if count == 2: e = restored(e)
		print("INF_NATURAL_OK players=", count, " purchase_ii=", purchase_ii, " turns=", state.turn.number)

func _run() -> void:
	for card: Dictionary in F.catalog().cartas: definitions[card.id] = card
	if OS.get_cmdline_user_args().has("natural"):
		test_natural(2)
		quit(0 if failures == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("technical"):
		test_guards()
		test_reactions()
		test_observers_and_capacity()
		test_mission_final()
		test_exact_capacity_and_purchase_guards()
		print("INF_TECHNICAL checks=", checks, " failures=", failures)
		quit(0 if failures == 0 else 1)
		return
	test_identity()
	for count: int in [2, 3, 4]:
		for kind: String in ["ficha", "carta", "atium", "fulgurar", "savant"]: test_sources(count, kind)
	test_omission_and_metal()
	test_guards()
	for recycle: bool in [false, true]: test_purchase(recycle)
	test_reactions()
	test_observers_and_capacity()
	test_mission_final()
	test_exact_capacity_and_purchase_guards()
	for count: int in [2, 3, 4]: test_natural(count)
	test_natural(2, true)
	if failures == 0: print("E3_INTEGRATED_INFILTRARSE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
