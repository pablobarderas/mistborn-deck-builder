extends SceneTree
## Ensayo dirigido provisional del perfil Esconderse integrado.
const Play = preload("res://scripts/game/integrated_hide_play.gd")
const F = preload("res://tests/integrated_hide_fixtures.gd")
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
		if state.instances[id].definition_id == F.CARD and found < copies:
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
		if state.instances[id].definition_id == F.CARD:
			result.append(id)
	return result

func soldier(e: Play) -> String:
	var state: Dictionary = e.get_authority_snapshot()
	for id: String in state.zones.p2_juego.cards:
		if state.instances[id].definition_id == "mercado_05_f01_derecha":
			return id
	return ""

func test_reaction(count: int) -> void:
	var e: Play = scenario(count)
	var ally: String = soldier(e)
	var card: String = hide_in_hand(e, "p2")[0]
	var before: Dictionary = e.get_authority_snapshot()
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	var paused: Dictionary = e.get_authority_snapshot()
	check(paused.resolution != null and paused.players[0].turn_resources.ataque == 3 and ally in paused.zones.p2_juego.cards, "Ataque pagado y derrota pendiente")
	var own_view: Dictionary = e.get_view("p2")
	var other_view: Dictionary = e.get_view("p1")
	check(card in own_view.resolution.options and not other_view.resolution.has("options") and not other_view.resolution.has("recipients"), "Ventana privada")
	reject(e, "p1", "responder", {"resolution_id": paused.resolution.resolution_id, "step_id": "react", "options": [card]})
	var intent: Dictionary = send(e, "p2", "responder", {"resolution_id": paused.resolution.resolution_id, "step_id": "react", "options": [card]})
	var after: Dictionary = e.get_authority_snapshot()
	check(after.resolution == null and ally in after.zones.p2_juego.cards and card in after.zones.p2_descarte.cards \
		and after.players[0].turn_resources.ataque == 3, "Esconderse salva Defensor con combate gastado")
	check(e.submit("p2", intent).ok and e.get_authority_snapshot() == after, "Reenvío idempotente")
	check(before.revision + 2 == after.revision, "Ventana y respuesta tienen revisiones propias")
	send(e, "p1", "resolver_combate", {"damage": 0, "target_order": [], "pass_target_id": null})
	send(e, "p1", "entrar_limpieza")
	send(e, "p1", Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})

func test_pass() -> void:
	var e: Play = scenario(2)
	var ally: String = soldier(e)
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	var paused: Dictionary = e.get_authority_snapshot()
	send(e, "p2", "responder", {"resolution_id": paused.resolution.resolution_id, "step_id": "react", "options": ["pasar"]})
	var state: Dictionary = e.get_authority_snapshot()
	check(ally in state.zones.p2_descarte.cards and not hide_in_hand(e, "p2").is_empty() and state.players[0].turn_resources.ataque == 3, "Pasar derrota al aliado sin consumir Esconderse")

func test_two_copies() -> void:
	var e: Play = scenario(2, 2)
	var ally: String = soldier(e)
	var cards: Array[String] = hide_in_hand(e, "p2")
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	check(e.get_view("p2").resolution.options.size() == 3, "Dos copias del mismo titular elegibles")
	var paused: Dictionary = e.get_authority_snapshot()
	send(e, "p2", "responder", {"resolution_id": paused.resolution.resolution_id, "step_id": "react", "options": [cards[1]]})
	check(cards[0] in hide_in_hand(e, "p2") and cards[1] in e.get_authority_snapshot().zones.p2_descarte.cards, "Se consume solo instancia elegida")
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	paused = e.get_authority_snapshot()
	send(e, "p2", "responder", {"resolution_id": paused.resolution.resolution_id, "step_id": "react", "options": [cards[0]]})
	check(hide_in_hand(e, "p2").is_empty() and ally in e.get_authority_snapshot().zones.p2_juego.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == 1, "Dos reacciones del mismo titular sin límite inventado")
	var different: Play = scenario(3, 2, true)
	reject(different, "p1", "atacar_aliado", {"instance_id": soldier(different)})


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

func free_scenario(health: int = 30) -> Play:
	var e: Play = scenario(2)
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = hide_in_hand(e, "p2")[0]
	move(state, id, "p1", "mano")
	state.turn.phase = "libre"
	state.players[0].health = health
	check(e._state.try_load(state).ok, "Escenario técnico de primaria")
	return e

func own_hide(e: Play) -> String:
	return hide_in_hand(e, "p1")[0]

func copper_source(state: Dictionary, kind: String = "ficha") -> Dictionary:
	for token: Dictionary in state.players[0].metals:
		if token.metal == "cobre" and not token.used_this_turn and not token.exhausted:
			return {"tipo": kind, "id": token.token_id}
	return {}

func test_primary_and_savant() -> void:
	for health: int in [30, 38, 40]:
		for kind: String in ["ficha", "fulgurar", "carta", "atium"]:
			var e: Play = free_scenario(health)
			var state: Dictionary = e.get_authority_snapshot()
			var id: String = own_hide(e)
			var source: Dictionary = copper_source(state, kind)
			if kind == "atium":
				state.players[0].metals.append({"token_id": "atium_hide", "metal": "atium", "used_this_turn": false, "exhausted": false})
				state.players[0].persistent.atium += 1
				source = {"tipo": "ficha", "id": "atium_hide"}
			elif kind == "carta":
				for fuel: String in state.instances:
					var card: Dictionary = e._content[state.instances[fuel].definition_id]
					if state.instances[fuel].owner_id == "p1" and card.tipo == "entrenamiento" and "cobre" in card.metales:
						move(state, fuel, "p1", "mano")
						source = {"tipo": "carta", "id": fuel}
						break
			check(not source.is_empty() and e._state.try_load(state).ok, "Fuente primaria " + kind)
			reject(e, "p2", "jugar_esconderse", {"instance_id": id, "aplicar": true, "origen": source})
			send(e, "p1", "jugar_esconderse", {"instance_id": id, "aplicar": true, "origen": source})
			var after: Dictionary = e.get_authority_snapshot()
			check(after.players[0].health == mini(40, health + 3) and id in after.zones.p1_juego.cards and after.players[0].burned.get("cobre", 0) == 1, "Primaria paga y cura con tope40 " + kind)
			reject(e, "p1", "jugar_esconderse", {"instance_id": id, "aplicar": true, "origen": source})
	var omitted: Play = free_scenario()
	var id: String = own_hide(omitted)
	reject(omitted, "p1", "jugar_esconderse", {"instance_id": id, "aplicar": true, "origen": {"tipo": "carta", "id": id}})
	send(omitted, "p1", "jugar_esconderse", {"instance_id": id, "aplicar": false, "origen": {}})
	check(omitted.get_authority_snapshot().players[0].health == 30 and omitted.get_authority_snapshot().players[0].burned.is_empty(), "Omisión sin pago ni curación")
	for metal: String in ["cobre", "bronce"]:
		var e: Play = free_scenario()
		id = own_hide(e)
		var before: Dictionary = e.get_authority_snapshot()
		send(e, "p1", "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": id}})
		var after: Dictionary = e.get_authority_snapshot()
		check(after.players[0].health == 30 and after.players[0].turn_resources.ataque == before.players[0].turn_resources.ataque + 2 and after.players[0].burned.get(metal, 0) == 1, "Savant +2 sin curar " + metal)
		reject(e, "p1", "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": id}})
	var refresh: Play = free_scenario()
	var state: Dictionary = refresh.get_authority_snapshot()
	id = own_hide(refresh)
	for token: Dictionary in state.players[0].metals:
		if token.metal == "cobre":
			token.exhausted = true
			check(refresh._state.try_load(state).ok, "Refresco técnico")
			send(refresh, "p1", "refrescar_metal", {"instance_id": id, "token_id": token.token_id})
			var after: Dictionary = refresh.get_authority_snapshot()
			check(after.players[0].health == 30 and after.players[0].turn_resources.ataque == state.players[0].turn_resources.ataque and after.players[0].burned.is_empty(), "Refresco sin curación/Savant/quema")
			break

func test_level_identity_and_target() -> void:
	var e: Play = free_scenario()
	var state: Dictionary = e.get_authority_snapshot()
	var id: String = own_hide(e)
	state.zones.p1_mano.cards.erase(id)
	state.zones.mercado.cards.append(id)
	state.instances[id].owner_id = null
	state.zones.mazo_mercado.cards.append(state.zones.mercado.cards.pop_front())
	state.players[0].training = 8
	state.players[0].burn_limit = 2
	state.players[0].turn_resources.recursos = 20
	check(e._state.try_load(state).ok, "Compra nivel II técnica")
	send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
	var after: Dictionary = e.get_authority_snapshot()
	check(after.players[0].health == 33 and id in after.zones.eliminadas.cards and after.players[0].burned.is_empty() and after.players[0].turn_resources.ataque == state.players[0].turn_resources.ataque, "Nivel II cura gratis, elimina y no concede Savant")
	reject(e, "p1", "comprar_carta", {"instance_id": after.zones.mercado.cards[0], "nivel_ii": true})
	check(Play._hide_descriptor_digest() == Play.HIDE_DESCRIPTOR_HASH, "Huella fija de Esconderse")
	for field: String in ["cantidad", "efecto", "fuente"]:
		var catalog: Dictionary = F.catalog()
		for card: Dictionary in catalog.cartas:
			if card.id == F.CARD:
				if field == "cantidad": card.cantidad = 3
				elif field == "efecto": card.habilidades[0].efectos[0].cantidad = 99
				else: card.fuentes[0].localizador = "alterado"
		check(not Play.new(catalog, F.manifest()).is_supported(), "Catálogo alterado " + field)
	for replacement: String in ["e2_mision", F.CARD]:
		var manifest: Dictionary = F.manifest()
		manifest.market_cards[4 if replacement == "e2_mision" else 0] = replacement
		check(not Play.new(F.catalog(), manifest).is_supported(), "Multiconjunto alterado")
	for definition: String in ["mercado_05_f01_derecha", "mercado_02_f04_derecha"]:
		var defense: int = 2 if definition == "mercado_05_f01_derecha" else 3
		for present: bool in [true, false]:
			for amount: int in [defense - 1, defense, defense + 1]:
				e = scenario(4)
				state = e.get_authority_snapshot()
				for candidate: String in state.instances:
					if state.instances[candidate].definition_id == definition:
						move(state, candidate, "p2", "juego")
					elif state.instances[candidate].definition_id == "mercado_05_f01_derecha":
						move(state, candidate, "p2", "mano")
					elif state.instances[candidate].definition_id == F.CARD and not present:
						move(state, candidate, "p2", "descarte")
				state.target_id = "p1"
				state.players[0].turn_resources.ataque = amount
				check(e._state.try_load(state).ok, "Target propio técnico")
				if amount >= defense:
					reject(e, "p1", "resolver_combate", {"damage": amount, "target_order": [], "pass_target_id": null})
				else:
					send(e, "p1", "resolver_combate", {"damage": amount, "target_order": [], "pass_target_id": null})
					check(e.get_authority_snapshot().players[1].health == state.players[1].health, "Daño insuficiente absorbido sin reacción")
		# El portador anterior absorbe dos: remanente1 < Defensa permite relevo.
		e = scenario(4)
		state = e.get_authority_snapshot()
		for candidate: String in state.instances:
			if state.instances[candidate].definition_id == definition:
				move(state, candidate, "p2", "juego")
			elif state.instances[candidate].definition_id == "mercado_05_f01_derecha":
				move(state, candidate, "p2", "mano")
		state.target_id = "p3"
		state.players[2].health = 2
		state.players[0].turn_resources.ataque = 3
		check(e._state.try_load(state).ok, "Target adquirido con remanente técnico")
		send(e, "p1", "resolver_combate", {"damage": 3, "target_order": ["p1"], "pass_target_id": null})
		check(e.get_authority_snapshot().target_id == "p1" and e.get_authority_snapshot().players[1].health == state.players[1].health, "Solo remanente alcanza las ramas")

func test_source_and_profile_guards() -> void:
	var catalog: Dictionary = F.catalog()
	var source_id: String = ""
	for card: Dictionary in catalog.cartas:
		if card.id == F.CARD:
			source_id = card.fuentes[0].id
	for source: Dictionary in catalog.fuentes:
		if source.id == source_id:
			source.descripcion = "fuente discordante"
	check(not Play.new(catalog, F.manifest()).is_supported(), "Fuente declarada discordante rechazada")
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("perfil_hide", F.seats(2), "p1", SEEDS[2]).ok, "Preparación para rechazo de identidad")
	var entry: Dictionary = e.export_authority_entry()
	entry.profile_id = "perfil_ajeno"
	var other: Play = Play.new(F.catalog(), F.manifest())
	check(not other.restore_match("perfil_hide", Source.new(entry)).ok and other.get_authority_snapshot().is_empty(), "Restauración rechaza identidad ajena sin cargar estado")

func test_acquired_target_grid() -> void:
	for definition: String in ["mercado_05_f01_derecha", "mercado_02_f04_derecha"]:
		var defense: int = 2 if definition == "mercado_05_f01_derecha" else 3
		for present: bool in [true, false]:
			for remainder: int in [defense - 1, defense, defense + 1]:
				var e: Play = scenario(4)
				var state: Dictionary = e.get_authority_snapshot()
				for id: String in state.instances:
					if state.instances[id].definition_id == definition:
						move(state, id, "p2", "juego")
					elif state.instances[id].definition_id == "mercado_05_f01_derecha":
						move(state, id, "p2", "mano")
					elif state.instances[id].definition_id == F.CARD and not present:
						move(state, id, "p2", "descarte")
				state.target_id = "p3"
				state.players[2].health = 2
				state.players[0].turn_resources.ataque = remainder + 2
				check(e._state.try_load(state).ok, "Matriz de Target adquirido")
				var payload: Dictionary = {"damage": remainder + 2, "target_order": ["p1"], "pass_target_id": null}
				if remainder >= defense:
					reject(e, "p1", "resolver_combate", payload)
				else:
					send(e, "p1", "resolver_combate", payload)
					check(e.get_authority_snapshot().players[1].health == state.players[1].health, "Remanente insuficiente no derrota Defensor")

func test_more_reaction_guards() -> void:
	var both: Play = scenario(3)
	var both_state: Dictionary = both.get_authority_snapshot()
	var brazo: String = ""
	for id: String in both_state.instances:
		if both_state.instances[id].definition_id == "mercado_02_f04_derecha":
			brazo = id
			move(both_state, id, "p2", "juego")
	check(not brazo.is_empty() and both._state.try_load(both_state).ok, "Dos Defensores con reacción técnica")
	send(both, "p1", "atacar_aliado", {"instance_id": brazo})
	both_state = both.get_authority_snapshot()
	send(both, "p2", "responder", {"resolution_id": both_state.resolution.resolution_id, "step_id": "react", "options": [hide_in_hand(both, "p2")[0]]})
	check(brazo in both.get_authority_snapshot().zones.p2_juego.cards and not soldier(both).is_empty() and both.get_authority_snapshot().players[0].turn_resources.ataque == 2, "Salvar Brazo conserva ambos Defensores y paga Defensa3")
	var third: Play = scenario(3)
	var third_state: Dictionary = third.get_authority_snapshot()
	var third_card: String = hide_in_hand(third, "p2")[0]
	move(third_state, third_card, "p3", "mano")
	check(third._state.try_load(third_state).ok, "Reactor tercero técnico")
	send(third, "p1", "atacar_aliado", {"instance_id": soldier(third)})
	third_state = third.get_authority_snapshot()
	send(third, "p3", "responder", {"resolution_id": third_state.resolution.resolution_id, "step_id": "react", "options": [third_card]})
	check(not soldier(third).is_empty() and third_card in third.get_authority_snapshot().zones.p3_descarte.cards, "Tercero salva aliado ajeno")
	var e: Play = scenario(3)
	var ally: String = soldier(e)
	var state: Dictionary = e.get_authority_snapshot()
	state.players[0].turn_resources.ataque = 1
	check(e._state.try_load(state).ok, "Ataque insuficiente técnico")
	reject(e, "p1", "atacar_aliado", {"instance_id": ally})
	check(e.get_authority_snapshot().resolution == null, "Insuficiencia no abre ventana")
	e = scenario(3)
	ally = soldier(e)
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	state = e.get_authority_snapshot()
	var card: String = hide_in_hand(e, "p2")[0]
	var stale: Dictionary = action(e, "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [card]})
	stale.expected_revision -= 1
	var unchanged: Dictionary = e.export_authority_entry()
	check(not e.submit("p2", stale).ok and e.export_authority_entry() == unchanged, "Revisión obsoleta no consume ventana")
	for payload: Dictionary in [{"resolution_id": "obsoleta", "step_id": "react", "options": [card]}, {"resolution_id": state.resolution.resolution_id, "step_id": "otra", "options": [card]}, {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [ally]}, {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [card, "pasar"]}]:
		reject(e, "p2", "responder", payload)
	send(e, "p2", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [card]})
	send(e, "p1", "atacar_aliado", {"instance_id": ally})
	check(ally in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == 1, "Reataque nuevo derrota y vuelve a pagar")

const NATURAL_SEEDS: Dictionary = {2: 600, 3: 12733, 4: 6059}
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
		if id != excluded and definition.id not in [F.CARD, Play.CARD] and definition.tipo in ["accion", "entrenamiento"] and metal in definition.metales:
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
		elif definition.tipo in ["accion", "entrenamiento"] and definition.id not in [F.CARD, Play.CARD]:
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
			if definitions[state.instances[id].definition_id].coste_compra <= coins and state.instances[id].definition_id not in [F.CARD, Play.CARD]:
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

func test_natural(count: int) -> void:
	print("HIDE_STAGE natural ", count)
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.is_supported() and e.prepare_match("hide_natural_%d" % count, F.seats(count), "p1", NATURAL_SEEDS[count]).ok, "Preparación natural Esconderse")
	if e.get_authority_snapshot().is_empty():
		return
	var bought_hide: bool = false
	var bought_soldier: bool = false
	var rescued: bool = false
	for turn: int in 180:
		if failures > 0 or rescued:
			break
		var state: Dictionary = e.get_authority_snapshot()
		var owner: String = state.turn.active_id
		send(e, owner, Play.START_TURN_ACTION, {"turn_number": state.turn.number})
		natural_hand(e)
		if owner == "p1":
			if not bought_soldier:
				bought_soldier = natural_buy(e, "mercado_05_f01_derecha")
			elif not bought_hide:
				bought_hide = natural_buy(e, F.CARD)
		else:
			natural_buy(e, "e2_combate")
		state = e.get_authority_snapshot()
		var ally: String = ""
		for id: String in state.zones.p1_juego.cards:
			if state.instances[id].definition_id == "mercado_05_f01_derecha":
				ally = id
		if owner != "p1" and not ally.is_empty() and not hide_in_hand(e, "p1").is_empty() and Funding._funding_player(state, owner).turn_resources.ataque >= 2:
			send(e, owner, "entrar_combate")
			send(e, owner, "atacar_aliado", {"instance_id": ally})
			check(e.get_authority_snapshot().resolution != null, "Mano robada en limpieza propia puede reaccionar fuera de turno")
			e = restored(e)
			state = e.get_authority_snapshot()
			var card: String = hide_in_hand(e, "p1")[0]
			var view: Dictionary = e.get_view(owner)
			check(not view.resolution.has("options") and not JSON.stringify(view.resolution).contains(card), "Atacante no ve carta/opciones privadas")
			var intent: Dictionary = send(e, "p1", "responder", {"resolution_id": state.resolution.resolution_id, "step_id": "react", "options": [card]})
			check(ally in e.get_authority_snapshot().zones.p1_juego.cards and card in e.get_authority_snapshot().zones.p1_descarte.cards, "Reacción natural salva Defensor y descarta Esconderse")
			e = restored(e)
			var before: Dictionary = e.export_authority_entry()
			check(e.submit("p1", intent).ok and e.export_authority_entry() == before, "Reenvío tras restaurar no duplica gasto ni descarte")
			rescued = true
		finish_turn(e)
	check(bought_hide and bought_soldier and rescued, "Compra/ciclo/reacción natural %dp" % count)
	if not rescued:
		return
	e = restored(e)
	var mission_after_reaction: bool = false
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
			if not mission_after_reaction and Funding._funding_player(state, owner).turn_resources.mision > 0:
				var mission_id: String = state.missions.keys()[0]
				send(e, owner, "avanzar_mision", {"mission_id": mission_id})
				mission_after_reaction = true
		state = e.get_authority_snapshot()
		finish_turn(e, Funding._funding_player(state, owner).turn_resources.ataque if owner == "p1" else 0)
	check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "Misma autoridad llega a victoria %dp" % count)
	check(mission_after_reaction, "Servicio de misión acepta secuencia de reacción ya cerrada")
	if e.get_authority_snapshot().lifecycle == "finalizada":
		e = restored(e)
		reject(e, "p1", "entrar_combate")
func _run() -> void:
	for card: Dictionary in F.catalog().cartas:
		definitions[card.id] = card
	if not OS.get_cmdline_user_args().has("--edges"):
		for count: int in [2, 3, 4]:
			test_natural(count)
	for count: int in [2, 3, 4]:
		test_reaction(count)
	test_pass()
	test_two_copies()
	test_primary_and_savant()
	test_level_identity_and_target()
	test_acquired_target_grid()
	test_source_and_profile_guards()
	test_more_reaction_guards()
	if failures == 0:
		print("E3_INTEGRATED_HIDE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
