extends SceneTree
## Trifulca integrada: REG-012–026/069/070; ensayo cerrado 2–4.
const Play = preload("res://scripts/game/integrated_trifulca_play.gd")
const F = preload("res://tests/integrated_trifulca_fixtures.gd")
const Funding = preload("res://scripts/game/funding_play.gd")
const Previous = preload("res://scripts/game/integrated_infiltrarse_play.gd")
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

# Semillas con la copia visible al preparar y M5/M6/M7; sin mover cartas durante la partida.
const NATURAL_SEEDS: Dictionary = {2: 948, 3: 850, 4: 330}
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
	if state.instances[selected].definition_id == Play.TRI_CARD:
		var acquired: Dictionary = e.get_authority_snapshot()
		check(selected in acquired.zones[owner + "_descarte"].cards and Funding._funding_player(acquired, owner).turn_resources.recursos == coins - 4 and acquired.zones.mercado.cards.size() == 6, "Compra normal paga cuatro, descarta y repone")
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

func setup_tri(count: int = 2) -> Play:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.is_supported() and e.prepare_match("tri_%d_%d" % [count, serial], F.seats(count), "p1", SEEDS[count]).ok, "Perfil preparado")
	send(e, "p1", Play.START_TURN_ACTION, {"turn_number": 1})
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].training = 9
	state.players[0].burn_limit = 3
	state.players[0].turn_resources = {"recursos": 0, "ataque": 0, "mision": 0}
	move(state, card_id(e, Play.TRI_CARD), "p1", "mano")
	load_technical(e, state)
	return e

func fuel(e: Play, metal: String = "peltre", definition_id: String = "") -> Dictionary:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.instances:
		var definition: Dictionary = definitions[state.instances[id].definition_id]
		if (definition_id.is_empty() and definition.tipo == "entrenamiento" and metal in definition.metales) or definition.id == definition_id:
			move(state, id, "p1", "mano")
			load_technical(e, state)
			return {"tipo": "carta", "id": id}
	return {}


func primary(e: Play, origin: Dictionary, apply: bool = true) -> Dictionary:
	return send(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": apply, "origen": origin})

func test_sources(count: int, kind: String) -> void:
	var e: Play = setup_tri(count)
	var origin: Dictionary = token(e, "peltre")
	if kind == "carta": origin = fuel(e)
	elif kind == "fulgurar": origin.tipo = "fulgurar"
	elif kind == "atium":
		var state: Dictionary = e.get_authority_snapshot()
		state.players[0].metals.append({"token_id": "atium_tri", "metal": "atium", "used_this_turn": false, "exhausted": false})
		state.players[0].persistent.atium += 1
		load_technical(e, state)
		origin = {"tipo": "ficha", "id": "atium_tri"}
	var intent: Dictionary = primary(e, origin)
	var state: Dictionary = e.get_authority_snapshot()
	check(state.players[0].turn_resources == {"recursos": 2, "ataque": 3, "mision": 0}, "REG-069 primaria +3/+2 " + kind)
	check(state.players[0].burned.peltre == 1 and state.players[0].burned.get("acero", 0) == 0 and state.players[0].burned.get("laton", 0) == 0, "Metal asignado sin falsas observaciones")
	if kind == "atium": check(state.players[0].burned.atium == 1, "Atium conserva identidad dual")
	check(e.submit("p1", intent).ok and e.get_authority_snapshot() == state, "Reenvio primaria idempotente")
	reject(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": true, "origen": origin})
	var view: String = JSON.stringify(e.get_view("p2"))
	for hidden: String in state.zones.p1_mano.cards:
		check(not view.contains(JSON.stringify(hidden)), "Mano ajena privada")
	check(not view.contains("aplicar_savant") and not e.get_view("p2").has("authority"), "Elecciones y recibos privados")

func test_savant() -> void:
	for metal: String in ["peltre", "estano"]:
		for apply: bool in [true, false]:
			var e: Play = setup_tri()
			var id: String = card_id(e, Play.TRI_CARD)
			var origin: Dictionary = {"tipo": "carta", "id": id, "aplicar_savant": apply}
			var state: Dictionary = e.get_authority_snapshot()
			state.players[0].burn_limit = 1
			state.players[0].training = 2
			load_technical(e, state)
			send(e, "p1", "quemar_metal", {"metal": "cobre", "origen": token(e, "cobre")})
			send(e, "p1", "quemar_metal", {"metal": metal, "origen": origin})
			state = e.get_authority_snapshot()
			check(state.players[0].turn_resources == {"recursos": 0, "ataque": 2 if apply else 0, "mision": 0}, "Savant entero y omision sin primaria " + metal)
			check(state.players[0].burned[metal] == 1 and id in state.zones.p1_juego.cards, "Carta fuente no consume cupo y observa metal")
			reject(e, "p1", "quemar_metal", {"metal": metal, "origen": origin})
			reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": token(e, "peltre")})
			check(not JSON.stringify(e.get_view("p2")).contains("aplicar_savant"), "Omision Savant no se filtra")
	var e: Play = setup_tri()
	var survive: Dictionary = fuel(e, "peltre", Play.CARD)
	send(e, "p1", "jugar_sobrevivir", {"instance_id": survive.id, "aplicar": true, "origen": {"tipo": "carta", "id": card_id(e, Play.TRI_CARD)}})
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 2, "Savant por defecto alimenta primaria Sobrevivir")
	e = setup_tri()
	var training: Dictionary = fuel(e, "estano", "kelsier_estano")
	send(e, "p1", Play.PLAY, {"instance_id": training.id, "aplicar": true, "metal": "estano", "origen": {"tipo": "carta", "id": card_id(e, Play.TRI_CARD), "aplicar_savant": false}})
	check(e.get_authority_snapshot().players[0].burned.estano == 1 and e.get_authority_snapshot().players[0].turn_resources == {"recursos": 0, "ataque": 0, "mision": 2}, "Savant omitido no suprime primaria receptora ni observacion")
	e = setup_tri()
	primary(e, {}, false)
	check(e.get_authority_snapshot().players[0].burned.is_empty() and e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Omitir primaria no gasta ni gana")
	e = setup_tri()
	var flare: Dictionary = token(e, "peltre")
	flare.tipo = "fulgurar"
	send(e, "p1", "quemar_metal", {"metal": "peltre", "origen": flare})
	send(e, "p1", "refrescar_metal", {"instance_id": card_id(e, Play.TRI_CARD), "token_id": flare.id})
	flare.tipo = "ficha"
	reject(e, "p1", "quemar_metal", {"metal": "peltre", "origen": flare})
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Refresco no activa Savant")

func test_guards() -> void:
	var e: Play = setup_tri()
	var id: String = card_id(e, Play.TRI_CARD)
	for invalid: Variant in [null, 3, [], {}, "inexistente"]:
		reject(e, "p1", "jugar_trifulca", {"instance_id": invalid, "aplicar": true, "origen": token(e, "peltre")})
	reject(e, "p2", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": token(e, "peltre")})
	reject(e, "p1", "jugar_accion", {"instance_id": id, "aplicar": true, "metal": "peltre", "origen": token(e, "peltre")})
	reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": {"tipo": "carta", "id": id}})
	reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": token(e, "estano")})
	reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": false, "origen": token(e, "peltre")})
	for origin: Dictionary in [{"tipo": "ficha", "id": token(e, "peltre").id, "aplicar_savant": true}, {"tipo": "carta", "id": fuel(e).id, "aplicar_savant": false}, {"tipo": "carta", "id": id, "aplicar_savant": 1}, {"tipo": "carta", "id": id, "aplicar_savant": true, "cantidad": 99}]:
		reject(e, "p1", "quemar_metal", {"metal": "peltre", "origen": origin})
	reject(e, "p1", "quemar_metal", {"metal": "acero", "origen": {"tipo": "carta", "id": id, "aplicar_savant": true}})
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].burn_limit = 1
	state.players[0].training = 2
	load_technical(e, state)
	send(e, "p1", "quemar_metal", {"metal": "cobre", "origen": token(e, "cobre")})
	reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": token(e, "peltre")})
	var flare: Dictionary = token(e, "peltre")
	flare.tipo = "fulgurar"
	primary(e, flare)
	send(e, "p1", "entrar_combate")
	reject(e, "p1", "jugar_trifulca", {"instance_id": id, "aplicar": true, "origen": token(e, "peltre")})
	for field: String in ["recursos", "ataque"]:
		e = setup_tri()
		state = e.get_authority_snapshot()
		state.players[0].turn_resources[field] = Play.Registry.MAX_INT
		load_technical(e, state)
		reject(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": true, "origen": token(e, "peltre")})
	e = setup_tri()
	state = e.get_authority_snapshot()
	state.players[0].turn_resources.ataque = Play.Registry.MAX_INT
	load_technical(e, state)
	reject(e, "p1", "quemar_metal", {"metal": "peltre", "origen": {"tipo": "carta", "id": card_id(e, Play.TRI_CARD)}})
	e = setup_tri()
	state = e.get_authority_snapshot()
	state.players[0].turn_resources = {"recursos": Play.Registry.MAX_INT - 2, "ataque": Play.Registry.MAX_INT - 3, "mision": 0}
	load_technical(e, state)
	primary(e, token(e, "peltre"))
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == Play.Registry.MAX_INT and e.get_authority_snapshot().players[0].turn_resources.recursos == Play.Registry.MAX_INT, "Topes exactos")

func test_private_rejections() -> void:
	var e: Play = setup_tri()
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = card_id(e, Play.TRI_CARD)
	move(state, id, "p2", "mano")
	var other: String = state.zones.p2_mano.cards[0]
	load_technical(e, state)
	var before: Dictionary = e.export_authority_entry()
	var codes: Array[String] = []
	for source_id: String in [id, other, "inexistente"]:
		var result: Dictionary = e.submit("p1", action(e, "quemar_metal", {"metal": "peltre", "origen": {"tipo": "carta", "id": source_id, "aplicar_savant": false}}))
		check(not result.ok and e.export_authority_entry() == before, "Rechazo privado atomico")
		codes.append(result.codigo)
	check(codes[0] == codes[1] and codes[1] == codes[2], "Rechazo no revela definicion privada de fuente")

func test_burn_capacity() -> void:
	for counter: String in ["atium", "peltre"]:
		var e: Play = setup_tri()
		var state: Dictionary = e.get_authority_snapshot()
		state.players[0].metals.append({"token_id": "atium_cap", "metal": "atium", "used_this_turn": false, "exhausted": false})
		state.players[0].persistent.atium += 1
		state.players[0].burned[counter] = Play.Registry.MAX_INT
		load_technical(e, state)
		reject(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": true, "origen": {"tipo": "ficha", "id": "atium_cap"}})

func place_market(e: Play) -> String:
	var id: String = card_id(e, Play.TRI_CARD)
	var state: Dictionary = e.get_authority_snapshot()
	for z: Dictionary in state.zones.values(): z.cards.erase(id)
	state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_back())
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.players[0].turn_resources.recursos = 5
	load_technical(e, state)
	return id

func test_purchase(recycle: bool) -> void:
	var e: Play = setup_tri()
	var id: String = place_market(e)
	var state: Dictionary = e.get_authority_snapshot()
	if recycle:
		state.zones.eliminadas.cards.append_array(state.zones.mazo_mercado.cards)
		state.zones.mazo_mercado.cards.clear()
		load_technical(e, state)
	var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state = e.get_authority_snapshot()
	check(state.players[0].turn_resources == {"recursos": 3, "ataque": 3, "mision": 0} and state.players[0].burned.is_empty(), "Nivel II paga cuatro y aplica solo primaria gratis")
	check(state.zones.mercado.cards.size() == 6 and id not in state.zones.p1_juego.cards and id not in state.zones.p1_descarte.cards, "Compra II elimina y repone")
	check((id in state.zones.eliminadas.cards and state.instances[id].owner_id == "p1") if not recycle else (state.zones.eliminadas.cards.is_empty() and state.instances[id].owner_id == null), "Reciclado conserva identidad")
	reject(e, "p1", "comprar_carta", {"instance_id": state.zones.mercado.cards[0], "nivel_ii": true})
	check(e.submit("p1", intent).ok and e.get_authority_snapshot() == state, "Compra reenviada no duplica")
	e = setup_tri()
	id = place_market(e)
	state = e.get_authority_snapshot()
	state.players[0].turn_resources.recursos = 3
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": false})
	state.players[0].turn_resources.recursos = 5
	state.players[0].turn_resources.ataque = Play.Registry.MAX_INT
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	state.players[0].turn_resources.ataque = 0
	state.players[0].training = 2
	state.players[0].burn_limit = 1
	load_technical(e, state)
	reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})

func test_identity() -> void:
	var manifest: Dictionary = F.manifest()
	check(manifest.market_cards.size() == 82 and manifest.market_cards.count("e2_mision") == 13 and manifest.market_cards.count(Play.TRI_CARD) == 1, "Manifiesto 71 + 11")
	manifest.market_cards[manifest.market_cards.find(Play.TRI_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), manifest).is_supported(), "Rechaza manifiesto adulterado")
	var catalog: Dictionary = F.catalog()
	for definition: Dictionary in catalog.cartas:
		if definition.id == Play.TRI_CARD: definition.habilidades[0].efectos[0].cantidad = 99
	check(not Play.new(catalog, F.manifest()).is_supported(), "Rechaza efecto adulterado")
	catalog = F.catalog()
	for source: Dictionary in catalog.fuentes:
		if source.id == "src_005_mercado_5": source.sha256 = "a".repeat(64)
	check(not Play.new(catalog, F.manifest()).is_supported(), "Rechaza fuente adulterada")
	check(JSON.parse_string(FileAccess.get_file_as_string("res://data/trifulca.json")).cartas[0].revision.estado == "borrador", "Disco sigue borrador")
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("tri_cross", F.seats(2), "p1", SEEDS[2]).ok, "Prepara identidad")
	var previous: Previous = Previous.new(F.Base.catalog(), F.Base.manifest())
	check(not previous.restore_match("tri_cross", Source.new(e.export_authority_entry())).ok, "Perfil anterior rechaza snapshot nuevo")
	check(previous.prepare_match("inf_cross", F.seats(2), "p1", SEEDS[2]).ok, "Prepara perfil anterior")
	var fresh: Play = Play.new(F.catalog(), F.manifest())
	check(not fresh.restore_match("inf_cross", Source.new(previous.export_authority_entry())).ok and fresh.get_authority_snapshot().is_empty(), "Perfil nuevo rechaza snapshot anterior")

func replay_check(e: Play, intent: Dictionary) -> Play:
	var copy: Play = restored(e)
	var entry: Dictionary = copy.export_authority_entry()
	check(copy.submit("p1", intent).ok and copy.export_authority_entry() == entry, "Restauracion/reenvio no duplica efecto")
	var corrupt: Dictionary = entry.duplicate(true)
	corrupt.snapshot.players[0].turn_resources.ataque += 1
	var rejected: Play = Play.new(F.catalog(), F.manifest())
	check(not rejected.restore_match(entry.snapshot.match_id, Source.new(corrupt)).ok and rejected.get_authority_snapshot().is_empty(), "Replay rechaza reservas adulteradas")
	return copy

func test_natural(count: int, purchase_ii: bool = false, as_metal: String = "") -> void:
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("tri_natural_%d_%s_%s" % [count, str(purchase_ii), as_metal], F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparacion natural")
	check(card_id(e, Play.TRI_CARD) in e.get_authority_snapshot().zones.mercado.cards, "Semilla expone la copia sin alterar preparacion")
	var bought: bool = false
	var uses: int = 0
	for turn: int in 420:
		if turn % 10 == 0: print("TRI_PROGRESS turn=", turn, " bought=", bought, " uses=", uses)
		if failures > 0 or e.get_authority_snapshot().lifecycle == "finalizada": break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		if owner == "p1":
			state = e.get_authority_snapshot()
			var id: String = card_id(e, Play.TRI_CARD)
			if id in state.zones.p1_mano.cards:
				var source: Dictionary = natural_source(state, owner, "peltre", id)
				var used_metal: String = as_metal
				if count == 2 and not purchase_ii and as_metal.is_empty() and uses in [2, 3]: used_metal = "peltre" if uses == 2 else "estano"
				if not used_metal.is_empty() or not source.is_empty():
					var intent: Dictionary
					if used_metal.is_empty(): intent = primary(e, source)
					else: intent = send(e, owner, "quemar_metal", {"metal": used_metal, "origen": {"tipo": "carta", "id": id}})
					uses += 1
					if count == 2 and uses in [1, 3, 4]: e = replay_check(e, intent)
			natural_hand(e)
			state = e.get_authority_snapshot()
			if not bought and purchase_ii:
				if id in state.zones.mercado.cards and state.players[0].turn_resources.recursos >= 4 and Play.Training.unlocked_level(state.players[0].training) >= 2:
					var before: Dictionary = state.players[0].turn_resources.duplicate()
					var burned: Dictionary = state.players[0].burned.duplicate()
					var intent: Dictionary = send(e, owner, "comprar_carta", {"instance_id": id, "nivel_ii": true})
					state = e.get_authority_snapshot()
					check(state.players[0].turn_resources == {"recursos": before.recursos - 2, "ataque": before.ataque + 3, "mision": before.mision} and state.players[0].burned == burned, "Compra II natural primaria sin Savant ni quema")
					if count == 2: e = replay_check(e, intent)
					bought = true
				elif id not in state.zones.mercado.cards: natural_buy(e, "e2_monedas", true)
			elif not bought:
				bought = natural_buy(e, Play.TRI_CARD)
				if not bought: natural_buy(e, "e2_monedas", true)
			elif uses >= (4 if count == 2 else 2) or purchase_ii: natural_buy(e, "e2_combate", true)
		state = e.get_authority_snapshot()
		finish_turn(e, state.players[0].turn_resources.ataque if owner == "p1" and (uses >= (4 if count == 2 else 2) or purchase_ii and bought) else 0)
	print("TRI_ROUTE bought=", bought, " uses=", uses, " turn=", e.get_authority_snapshot().turn.number)
	check(bought and (purchase_ii or uses >= (4 if count == 2 else 2)), "Compra/ciclo y uso natural 2-4")
	var state: Dictionary = e.get_authority_snapshot()
	check(state.lifecycle == "finalizada" and state.outcome.winner_id == "p1", "Victoria natural verificable")
	if count == 2 and failures == 0: restored(e)
	print("TRI_NATURAL count=", count, " ii=", purchase_ii, " metal=", as_metal, " checks=", checks, " failures=", failures)


func test_reactions() -> void:
	for use: bool in [true, false]:
		var e: Play = setup_tri(3)
		var state: Dictionary = e.get_authority_snapshot()
		var defender: String = card_id(e, "mercado_05_f01_derecha")
		var ally: String = card_id(e, Play.INFO_CARD)
		move(state, defender, "p2", "juego")
		move(state, ally, "p2", "juego")
		var hide: String = card_id(e, Play.HIDE_CARD)
		move(state, hide, "p2", "mano")
		load_technical(e, state)
		primary(e, token(e, "peltre"))
		send(e, "p1", "entrar_combate")
		reject(e, "p1", "atacar_aliado", {"instance_id": ally})
		send(e, "p1", "atacar_aliado", {"instance_id": defender})
		state = e.get_authority_snapshot()
		check(state.players[0].turn_resources.ataque == 1 and state.resolution != null, "Combate Trifulca paga Defensor antes de reacción")
		reject(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": true, "origen": token(e, "peltre")})
		check(not JSON.stringify(e.get_view("p1").resolution).contains(hide), "Ventana ajena no filtra fuente")
		send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [hide if use else "pasar"]})
		state = e.get_authority_snapshot()
		check(state.players[0].turn_resources.ataque == 1 and (defender in state.zones.p2_juego.cards) == use, "Rescate u omisión conserva combate gastado")

func test_observers() -> void:
	for apply: bool in [true, false]:
		var e: Play = setup_tri()
		var state: Dictionary = e.get_authority_snapshot()
		var soldier: String = card_id(e, "mercado_05_f01_derecha")
		move(state, soldier, "p1", "juego")
		load_technical(e, state)
		send(e, "p1", "quemar_metal", {"metal": "peltre", "origen": {"tipo": "carta", "id": card_id(e, Play.TRI_CARD), "aplicar_savant": apply}})
		send(e, "p1", "activar_aliado", {"instance_id": soldier})
		check(e.get_authority_snapshot().players[0].turn_resources.ataque == (3 if apply else 1), "Savant omitido conserva observador Soldado")
	var e: Play = setup_tri()
	var state: Dictionary = e.get_authority_snapshot()
	var soldier: String = card_id(e, "mercado_05_f01_derecha")
	move(state, soldier, "p1", "juego")
	load_technical(e, state)
	var id: String = place_market(e)
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	reject(e, "p1", "activar_aliado", {"instance_id": soldier})
	check(e.get_authority_snapshot().players[0].burned.is_empty(), "Nivel II sin observadores de quema")
	e = setup_tri()
	state = e.get_authority_snapshot()
	soldier = card_id(e, "mercado_05_f01_derecha")
	move(state, soldier, "p1", "juego")
	for t: Dictionary in state.players[0].metals:
		if t.metal == "peltre": t.exhausted = true
	load_technical(e, state)
	send(e, "p1", "refrescar_metal", {"instance_id": card_id(e, Play.TRI_CARD), "token_id": token(e, "peltre").id})
	reject(e, "p1", "activar_aliado", {"instance_id": soldier})
	check(e.get_authority_snapshot().players[0].burned.is_empty() and e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "Refresco sin Savant ni observadores")
	# Una decision privada heredada bloquea intenciones nuevas.
	e = setup_tri()
	state = e.get_authority_snapshot()
	var info: String = card_id(e, Play.INFO_CARD)
	move(state, info, "p1", "juego")
	load_technical(e, state)
	send(e, "p1", "quemar_metal", {"metal": "laton", "origen": token(e, "laton")})
	send(e, "p1", "activar_informador", {"instance_id": info})
	reject(e, "p1", "jugar_trifulca", {"instance_id": card_id(e, Play.TRI_CARD), "aplicar": true, "origen": token(e, "peltre")})

func _run() -> void:
	for definition: Dictionary in F.catalog().cartas: definitions[definition.id] = definition
	test_identity()
	print("TRI_IDENTITY checks=", checks, " failures=", failures)
	for count: int in [2, 3, 4]:
		for kind: String in ["ficha", "carta", "atium", "fulgurar"]: test_sources(count, kind)
	print("TRI_SOURCES checks=", checks, " failures=", failures)
	test_savant()
	test_observers()
	test_reactions()
	test_guards()
	test_burn_capacity()
	test_private_rejections()
	test_purchase(false)
	test_purchase(true)
	print("TRI_TECHNICAL checks=", checks, " failures=", failures)
	if "--technical" in OS.get_cmdline_user_args():
		quit(0 if failures == 0 else 1)
		return
	for count: int in [2, 3, 4]:
		test_natural(count)
	test_natural(2, true)
	if failures == 0: print("E3_INTEGRATED_TRIFULCA_OK checks=", checks)
	quit(0 if failures == 0 else 1)
