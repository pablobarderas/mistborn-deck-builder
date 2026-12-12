extends RefCounted
## REG-025/026/031/037–041/051/054/071. Escenarios técnicos, no recorridos naturales.
const Play = preload("res://scripts/game/integrated_mataneblinos_play.gd")
const F = preload("res://tests/integrated_mataneblinos_fixtures.gd")
const Previous = preload("res://scripts/game/integrated_rebelde_play.gd")
const OldF = preload("res://tests/integrated_rebelde_fixtures.gd")
const SEEDS: Dictionary = {2: 21290, 3: 2175, 4: 7543}
const SOLDIER: String = "mercado_05_f01_derecha"
const ARM: String = "mercado_02_f04_derecha"
var checks: int = 0
var failures: int = 0
var serial: int = 0

class TechnicalPlay extends Play:
	var flags: int = 0
	func _init(catalog: Dictionary, manifest: Dictionary) -> void:
		flags = str(catalog.id_catalogo).trim_prefix("mat_technical_").to_int()
		super(catalog, manifest)

	func _expected_identity() -> String:
		return MAT_PROFILE + "_technical_" + Funding._canonical_content([super._expected_identity(), flags]).sha256_text()

	static func relocate(s: Dictionary, id: String, owner: Variant, destination: String) -> void:
		for z: Dictionary in s.zones.values(): z.cards.erase(id)
		s.zones[(str(owner) + "_" if owner != null else "") + destination].cards.append(id)
		s.instances[id].owner_id = owner

	func prepare_match(match_id: String, seats: Array, first_player_id: String, seed: int) -> Dictionary:
		var result: Dictionary = super.prepare_match(match_id, seats, first_player_id, seed)
		if not result.ok: return result
		var s: Dictionary = get_authority_snapshot()
		s.turn.phase = "libre"
		s.players[0].training = 9
		s.players[0].burn_limit = 3
		s.players[0].turn_resources = {"recursos": 12, "ataque": 16, "mision": 0}
		s.target_id = "p3" if seats.size() >= 3 else null
		var copies: int = 0
		var hides: int = 0
		var steel_ready: bool = false
		for id: String in s.instances:
			var definition: String = s.instances[id].definition_id
			if definition == MAT_CARD:
				var owner: String = "p3" if (flags & 2) != 0 and copies == 1 else "p2"
				relocate(s, id, "p1" if (flags & 8) != 0 else owner, "mano" if (flags & 8) != 0 else "juego")
				s.instances[id].state.ability_uses["mat_fixture_a" if copies == 0 else "mat_fixture_b"] = 1
				s.instances[id].state.flags["mat_fixture_a" if copies == 0 else "mat_fixture_b"] = true
				copies += 1
			elif definition == REB_CARD: relocate(s, id, "p2", "juego")
			elif definition in [LAN_CARD, ASE_CARD]: relocate(s, id, "p1", "mano")
			elif definition == HIDE_CARD:
				var react: bool = (flags & 16) != 0 and hides == 0 or (flags & 64) != 0
				var reactor: String = "p3" if (flags & 64) != 0 and hides == 1 else "p2"
				relocate(s, id, reactor if react else null, "mano" if react else "eliminadas")
				hides += 1
			elif definition in ["mercado_05_f01_derecha", "mercado_02_f04_derecha"]:
				relocate(s, id, "p2", "juego" if (flags & 1) != 0 else "descarte")
			elif not steel_ready and _content[definition].tipo == "entrenamiento" and "acero" in _content[definition].metales:
				relocate(s, id, "p1", "mano")
				steel_ready = true
		while s.zones.mercado.cards.size() < 6: s.zones.mercado.cards.append(s.zones.mazo_mercado.cards.pop_back())
		if (flags & 4) != 0:
			# Reservar los dos huecos antes de colocar la primera copia.
			for slot: int in 2:
				s.zones.mazo_mercado.cards.append(s.zones.mercado.cards.pop_back())
			for id: String in s.instances:
				if s.instances[id].definition_id == MAT_CARD:
					relocate(s, id, null, "mercado")
		if (flags & 32) != 0:
			s.zones.eliminadas.cards.append_array(s.zones.mazo_mercado.cards)
			s.zones.mazo_mercado.cards.clear()
		result = _state.try_load(s)
		if result.ok: _checkpoint = s.duplicate(true)
		return result

class Source extends Play.SnapshotSource:
	var entry: Dictionary
	func _init(value: Dictionary) -> void: entry = value.duplicate(true)
	func latest(_match_id: String, _profile_id: String) -> Dictionary: return entry.duplicate(true)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("Mataneblinos técnica: " + label)

func action(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	serial += 1
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "expected_revision": s.revision, "action_id": ("inicio_" if kind == Play.START_TURN_ACTION else ("limpieza_" if kind == Play.CLEANUP_ACTION else "mat_tecnica_")) + str(serial), "tipo": kind, "payload": payload}

func send(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var intent: Dictionary = action(e, kind, payload)
	var result: Dictionary = e.start_turn(actor, intent) if kind == Play.START_TURN_ACTION else (e.finish_cleanup(actor, intent) if kind == Play.CLEANUP_ACTION else e.submit(actor, intent))
	check(result.ok, "acción " + kind + " " + str(result))
	return intent

func reject(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var before: Dictionary = e.export_authority_entry()
	var result: Dictionary = e.submit(actor, action(e, kind, payload))
	check(not result.ok and e.export_authority_entry() == before, "rechazo atómico " + kind)
	return result

func load_state(e: Play, state: Dictionary) -> void:
	var result: Dictionary = e._state.try_load(state)
	check(result.ok, "precondición dirigida válida" + (": " + str(result) if not result.ok else ""))

func setup(count: int = 2, flags: int = 0) -> TechnicalPlay:
	var catalog: Dictionary = F.catalog()
	catalog.id_catalogo = "mat_technical_" + str(flags)
	var e: TechnicalPlay = TechnicalPlay.new(catalog, F.manifest())
	serial += 1
	var prepared: Dictionary = e.prepare_match("mat_technical_" + str(serial), F.seats(count), "p1", SEEDS[count])
	check(e.is_supported() and prepared.ok, "preparación reproducible" + (": " + str(prepared) if not prepared.ok else ""))
	return e

func ids(e: Play, definition: String = Play.MAT_CARD) -> Array[String]:
	var result: Array[String] = []
	for id: String in e.get_authority_snapshot().instances:
		if e.get_authority_snapshot().instances[id].definition_id == definition: result.append(id)
	return result

func one(e: Play, definition: String) -> String:
	return ids(e, definition)[0]

func token(e: Play, metal: String = "acero") -> Dictionary:
	for item: Dictionary in e.get_authority_snapshot().players[0].metals:
		if item.metal == metal: return {"tipo": "ficha", "id": item.token_id}
	return {}

func steel_card(e: Play) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	for id: String in s.zones.p1_mano.cards:
		var d: Dictionary = e._content[s.instances[id].definition_id]
		if d.tipo == "entrenamiento" and "acero" in d.metales: return {"tipo": "carta", "id": id}
	return {}

func restored(e: TechnicalPlay, tamper: bool = false) -> TechnicalPlay:
	var copy: TechnicalPlay = TechnicalPlay.new(e._catalog, F.manifest())
	var entry: Dictionary = e.export_authority_entry()
	if tamper:
		var corrupt: Dictionary = entry.duplicate(true)
		var twins: Array[String] = ids(e)
		corrupt.snapshot.resolution.context.ally_id = twins[1]
		if corrupt.snapshot.resolution.source_id == twins[0]: corrupt.snapshot.resolution.source_id = twins[1]
		check(not copy.restore_match(entry.snapshot.match_id, Source.new(corrupt)).ok and copy.get_authority_snapshot().is_empty(), "replay rechaza ventana redirigida a copia hermana")
	var result: Dictionary = copy.restore_match(entry.snapshot.match_id, Source.new(entry))
	check(result.ok, "restauración por replay" + (": " + str(result) if not result.ok else ""))
	check(copy.export_authority_entry() == entry, "restauración exacta de IDs, reservas, recibos y RNG")
	return copy if result.ok else e

func combat(e: Play, damage: int) -> void:
	send(e, "p1", "resolver_combate", {"damage": damage, "target_order": [], "pass_target_id": null})

func test_selection(count: int) -> void:
	var e: Play = setup(count, 1)
	var twins: Array[String] = ids(e)
	check(twins.size() == 2 and twins[0] != twins[1], "dos instancias distintas de la misma definición")
	send(e, "p1", "entrar_combate")
	var baseline: Dictionary = e.get_authority_snapshot()
	var candidates: Array[String] = [one(e, SOLDIER), one(e, ARM), twins[0], twins[1]]
	for selected: String in candidates:
		var s: Dictionary = baseline.duplicate(true)
		var cost: int = 2 if selected == candidates[0] else 3
		s.players[0].turn_resources.ataque = cost - 1
		load_state(e, s)
		reject(e, "p1", "atacar_aliado", {"instance_id": selected})
		s.players[0].turn_resources.ataque = cost
		load_state(e, s)
		send(e, "p1", "atacar_aliado", {"instance_id": selected})
		var after: Dictionary = e.get_authority_snapshot()
		check(after.players[0].turn_resources.ataque == 0 and selected in after.zones.p2_descarte.cards and after.target_id == baseline.target_id, "elección explícita y pago exacto entre cuatro Defensores")
		for sibling: String in candidates:
			if sibling != selected: check(sibling in after.zones.p2_juego.cards and after.instances[sibling] == baseline.instances[sibling], "solo se derrota instancia seleccionada")
	for reverse: bool in [false, true]:
		var s: Dictionary = baseline.duplicate(true)
		s.players[0].turn_resources.ataque = 6
		load_state(e, s)
		var order: Array[String] = twins.duplicate()
		if reverse:
			order.reverse()
		for index: int in 2:
			send(e, "p1", "atacar_aliado", {"instance_id": order[index]})
			check(e.get_authority_snapshot().players[0].turn_resources.ataque == 6 - 3 * (index + 1), "dos ataques separados; ambos órdenes; sin agrupación")
	# Retirar todos salvo B: la defensa residual sigue protegiendo.
	load_state(e, baseline)
	for protector: String in [candidates[0], candidates[1], twins[0], twins[1]]:
		reject(e, "p1", "atacar_aliado", {"instance_id": one(e, Play.REB_CARD)})
		var protected_state: Dictionary = e.get_authority_snapshot()
		protected_state.target_id = "p2" if count >= 3 else null
		load_state(e, protected_state)
		reject(e, "p1", "resolver_combate", {"damage": 1, "target_order": [], "pass_target_id": null})
		send(e, "p1", "atacar_aliado", {"instance_id": protector})
		check(e.get_authority_snapshot().target_id == protected_state.target_id, "derrota de Defensor no pasa Target")
	send(e, "p1", "atacar_aliado", {"instance_id": one(e, Play.REB_CARD)})
	var before_damage: Dictionary = e.get_authority_snapshot()
	combat(e, 1)
	check(e.get_authority_snapshot().players[1].health == before_damage.players[1].health - 1, "último Defensor deja accesibles aliado ordinario y titular")
	# Target propio con varios protectores conserva el rechazo técnico previo.
	if count >= 3:
		var s: Dictionary = baseline.duplicate(true)
		s.target_id = "p1"
		load_state(e, s)
		reject(e, "p1", "resolver_combate", {"damage": 16, "target_order": [], "pass_target_id": null})
	load_state(e, baseline)
	var self_target: Dictionary = baseline.duplicate(true)
	TechnicalPlay.relocate(self_target, twins[0], "p1", "juego")
	load_state(e, self_target)
	reject(e, "p1", "atacar_aliado", {"instance_id": twins[0]})

func test_split_owners(count: int) -> void:
	var e: Play = setup(count, 2)
	var twins: Array[String] = ids(e)
	send(e, "p1", "entrar_combate")
	var baseline: Dictionary = e.get_authority_snapshot()
	reject(e, "p1", "atacar_aliado", {"instance_id": one(e, Play.REB_CARD)})
	send(e, "p1", "atacar_aliado", {"instance_id": twins[1]})
	check(twins[1] in e.get_authority_snapshot().zones.p3_descarte.cards and twins[0] in e.get_authority_snapshot().zones.p2_juego.cards, "Defensor ajeno no bloquea selección ni mueve otra copia")
	for destination: String in ["mano", "mazo", "descarte", "eliminadas", "mercado"]:
		var s: Dictionary = baseline.duplicate(true)
		if destination == "mercado": s.zones.mazo_mercado.cards.append(s.zones.mercado.cards.pop_back())
		TechnicalPlay.relocate(s, twins[0], null if destination in ["eliminadas", "mercado"] else "p2", destination)
		load_state(e, s)
		send(e, "p1", "atacar_aliado", {"instance_id": one(e, Play.REB_CARD)})
		check(twins[1] in e.get_authority_snapshot().zones.p3_juego.cards, "sin protección fuera de juego ni desde otra plaza: " + destination)

func prime(e: Play, kind: String, target: String) -> Dictionary:
	if kind == "ordinary":
		send(e, "p1", "entrar_combate")
		return {"kind": "atacar_aliado", "payload": {"instance_id": target}}
	if kind == "asesinar":
		send(e, "p1", "jugar_asesinar", {"instance_id": one(e, Play.ASE_CARD), "aplicar": true, "origen": token(e), "market_id": null})
		return {"kind": "activar_asesinar", "payload": {"instance_id": one(e, Play.ASE_CARD), "ally_id": target, "origen": steel_card(e)}}
	send(e, "p1", "jugar_aliado", {"instance_id": one(e, Play.LAN_CARD)})
	send(e, "p1", "quemar_metal", {"metal": "acero", "origen": token(e)})
	send(e, "p1", "quemar_metal", {"metal": "acero", "origen": steel_card(e)})
	send(e, "p1", "activar_lanzamonedas", {"instance_id": one(e, Play.LAN_CARD)})
	return {"kind": "adicional_lanzamonedas", "payload": {"instance_id": one(e, Play.LAN_CARD), "ally_id": target}}

func test_reaction(kind: String, choice: String) -> void:
	var e: TechnicalPlay = setup(2, 0 if choice == "none" else 16)
	var twins: Array[String] = ids(e)
	var route: Dictionary = prime(e, kind, twins[0])
	var before: Dictionary = e.get_authority_snapshot()
	if kind != "ordinary":
		var nondefender: Dictionary = route.payload.duplicate(true)
		nondefender.ally_id = one(e, Play.REB_CARD)
		reject(e, "p1", route.kind, nondefender)
	var intent: Dictionary = send(e, "p1", route.kind, route.payload)
	var reserved: Dictionary = e.get_authority_snapshot()
	check(reserved.players[0].turn_resources.ataque == before.players[0].turn_resources.ataque - (3 if kind == "ordinary" else 0), "solo ataque ordinario paga Defensa tres: " + kind)
	check(reserved.instances[twins[1]] == before.instances[twins[1]] and twins[1] in reserved.zones.p2_juego.cards, "copia hermana intacta al reservar")
	if choice != "none":
		check(reserved.resolution != null and twins[0] in reserved.zones.p2_juego.cards, "reacción anterior a derrota")
		e = restored(e, true)
		var pending: Dictionary = e.export_authority_entry()
		check(e.submit("p1", intent).ok and e.export_authority_entry() == pending, "reenvío pendiente conserva pago/uso único")
		var r: Dictionary = e.get_authority_snapshot().resolution
		var hide: String = ""
		for id: String in reserved.zones.p2_mano.cards:
			if reserved.instances[id].definition_id == Play.HIDE_CARD: hide = id
		var redirected: Dictionary = route.payload.duplicate(true)
		redirected["instance_id" if kind == "ordinary" else "ally_id"] = twins[1]
		reject(e, "p1", route.kind, redirected)
		reject(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [hide], "ally_id": twins[1]})
		reject(e, "p1", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [hide]})
		reject(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [twins[1]]})
		check(not JSON.stringify(e.get_view("p1")).contains(JSON.stringify(hide)), "opción privada de Esconderse")
		var answer: Dictionary = send(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [hide if choice == "use" else "pasar"]})
		check((hide in e.get_authority_snapshot().zones.p2_descarte.cards) == (choice == "use"), "solo salvar descarta Esconderse")
		e = restored(e)
		var closed: Dictionary = e.export_authority_entry()
		check(e.submit("p2", answer).ok and e.submit("p1", intent).ok and e.export_authority_entry() == closed, "reenvío tras restaurar no duplica pago, uso o traslado")
		check(not e.restore_match(closed.snapshot.match_id, Source.new(closed)).ok and e.export_authority_entry() == closed, "autoridad ocupada rechaza restaurar sin mutación")
	var s: Dictionary = e.get_authority_snapshot()
	check(s.resolution == null and (twins[0] in s.zones.p2_juego.cards) == (choice == "use") and (twins[0] in s.zones.p2_descarte.cards) == (choice != "use"), "resultado aplicado solo a copia seleccionada: " + kind)
	check(s.instances[twins[0]].state == before.instances[twins[0]].state and s.instances[twins[1]] == before.instances[twins[1]] and twins[1] in s.zones.p2_juego.cards, "marcas y copia hermana conservadas")
	check(s.players[0].turn_resources.ataque == reserved.players[0].turn_resources.ataque and s.players[0].burned == reserved.players[0].burned and s.target_id == before.target_id, "pagos, quemas y Target no se devuelven")
	if choice == "use":
		if kind == "ordinary":
			send(e, "p1", route.kind, route.payload)
			check(twins[0] in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == before.players[0].turn_resources.ataque - 6, "reatacar copia salvada paga de nuevo")
		else:
			reject(e, "p1", route.kind, route.payload)
			var sibling: Dictionary = route.payload.duplicate(true)
			sibling.ally_id = twins[1]
			reject(e, "p1", route.kind, sibling)

func test_purchase(recycle: bool) -> void:
	var e: TechnicalPlay = setup(2, 4 | (32 if recycle else 0))
	var twins: Array[String] = ids(e)
	var baseline: Dictionary = e.get_authority_snapshot()
	check(twins[0] in baseline.zones.mercado.cards and twins[1] in baseline.zones.mercado.cards, "ambas copias visibles simultáneamente")
	for id: String in twins:
		reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})
		var before: Dictionary = e.get_authority_snapshot()
		var pool: Array = before.zones.mazo_mercado.cards.duplicate()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = before.authority.rng_seed
		rng.state = before.authority.rng_state
		if pool.is_empty():
			pool = before.zones.eliminadas.cards.duplicate()
			Play.Cycle.new({}, "")._shuffle(pool, rng)
		var expected: String = pool.pop_back()
		var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": false})
		var s: Dictionary = e.get_authority_snapshot()
		check(id in s.zones.p1_descarte.cards and s.instances[id].owner_id == "p1" and id not in s.zones.p1_juego.cards, "compra normal adquiere exactamente copia elegida en descarte")
		check(s.players[0].turn_resources.recursos == before.players[0].turn_resources.recursos - 4 and s.players[0].turn_resources.ataque == before.players[0].turn_resources.ataque and s.players[0].burned.is_empty() and not s.players[0].ability_uses.has("e2_nivel_2") and s.resolution == null, "compra paga cuatro sin primaria, marca II, protección o reacción")
		check(s.zones.mercado.cards.size() == 6 and s.zones.mercado.cards.back() == expected and s.zones.mazo_mercado.cards == pool and s.authority.rng_state == rng.state, "reposición conserva orden y RNG")
		check(e.submit("p1", intent).ok and e.get_authority_snapshot() == s, "reenvío de compra no duplica copia")
	e = restored(e)
	# Los límites siguientes reutilizan el snapshot inicial; no se restauran después.
	for guard: String in ["saldo", "fase", "zona"]:
		var s: Dictionary = baseline.duplicate(true)
		if guard == "saldo": s.players[0].turn_resources.recursos = 3
		elif guard == "fase": s.turn.phase = "combate"
		else: TechnicalPlay.relocate(s, twins[0], "p1", "mano")
		load_state(e, s)
		reject(e, "p1", "comprar_carta", {"instance_id": twins[0], "nivel_ii": false})
	load_state(e, baseline)
	for invalid: Dictionary in [{"instance_id": twins[0]}, {"instance_id": twins[0], "nivel_ii": null}, {"instance_id": twins[0], "nivel_ii": 1}, {"instance_id": twins[0], "nivel_ii": false, "cantidad": 2}, {"instance_id": Play.MAT_CARD, "nivel_ii": false}]: reject(e, "p1", "comprar_carta", invalid)
	reject(e, "p2", "comprar_carta", {"instance_id": twins[0], "nivel_ii": false})

func finish_turn(e: Play) -> void:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	send(e, owner, "entrar_combate")
	send(e, owner, "resolver_combate", {"damage": 0, "target_order": [], "pass_target_id": null})
	if e.get_view(owner).combat.awaiting_target: send(e, owner, "pasar_target", {"target_id": null})
	send(e, owner, "entrar_limpieza")
	send(e, owner, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})

func test_entry_and_guards() -> void:
	var e: TechnicalPlay = setup(2, 8)
	var twins: Array[String] = ids(e)
	var baseline: Dictionary = e.get_authority_snapshot()
	for id: String in twins:
		reject(e, "p1", "quemar_metal", {"metal": "peltre", "origen": {"tipo": "carta", "id": id}})
		reject(e, "p1", "refrescar_metal", {"instance_id": id, "token_id": token(e, "peltre").id})
		reject(e, "p2", "jugar_aliado", {"instance_id": id})
		send(e, "p1", "jugar_aliado", {"instance_id": id})
		reject(e, "p1", "activar_aliado", {"instance_id": id})
	var entered: Dictionary = e.get_authority_snapshot()
	check(entered.players[0].turn_resources == baseline.players[0].turn_resources and entered.players[0].burned.is_empty(), "protección comienza sin metal, activación ni pago")
	for i: int in twins.size():
		var id: String = twins[i]
		var expected: Dictionary = baseline.instances[id].state.duplicate(true)
		expected.ability_uses[Play.MARK] = baseline.revision + i + 1
		check(id in entered.zones.p1_juego.cards and entered.instances[id].state == expected,
				"entrada conserva ID y añade solo la revisión de juego de cada copia")
	finish_turn(e)
	var s: Dictionary = e.get_authority_snapshot()
	send(e, "p2", Play.START_TURN_ACTION, {"turn_number": s.turn.number})
	send(e, "p2", "entrar_combate")
	for id: String in twins: check(id in e.get_authority_snapshot().zones.p1_juego.cards, "protección persiste al cambiar de turno")
	reject(e, "p2", "resolver_combate", {"damage": 0, "target_order": ["p1"], "pass_target_id": null})
	# Las comprobaciones de rechazo siguientes no generan evidencia de replay.
	load_state(e, baseline)
	for invalid: Variant in [null, 3, [], {}, "inexistente"]: reject(e, "p1", "jugar_aliado", {"instance_id": invalid})
	var stale: Dictionary = action(e, "jugar_aliado", {"instance_id": twins[0]})
	stale.expected_revision -= 1
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit("p1", stale).ok and e.export_authority_entry() == before, "revisión obsoleta atómica")
	s = baseline.duplicate(true)
	TechnicalPlay.relocate(s, twins[0], "p2", "mano")
	load_state(e, s)
	for injected: bool in [false, true]:
		var codes: Array[String] = []
		for hidden: String in [twins[0], s.zones.p2_mano.cards[0], "inexistente"]:
			var payload: Dictionary = {"instance_id": hidden}
			if injected: payload["cantidad"] = 2
			codes.append(reject(e, "p1", "jugar_aliado", payload).codigo)
		check(codes[0] == codes[1] and codes[1] == codes[2], "mano ajena e inexistente indistinguibles")
	var view: String = JSON.stringify(e.get_view("p1"))
	for hidden: String in s.zones.p2_mano.cards: check(not view.contains(JSON.stringify(hidden)), "mano y opciones ajenas privadas")

func test_multiple_reactors() -> void:
	var e: Play = setup(3, 64)
	var route: Dictionary = prime(e, "ordinary", ids(e)[0])
	reject(e, "p1", route.kind, route.payload)

func test_identity() -> void:
	var manifest: Dictionary = F.manifest()
	check(manifest.market_cards.size() == 82 and manifest.market_cards.count("e2_mision") == 10 and manifest.market_cards.count(Play.MAT_CARD) == 2, "manifiesto 68 ficticias y 14 cotejadas")
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/mataneblinos.json"))
	check(document.cartas[0].revision.estado == "borrador", "borrador en disco intacto")
	var source_count: int = 0
	for source: Dictionary in F.catalog().fuentes:
		if source.id == document.fuentes[0].id:
			source_count += 1
			check(source == document.fuentes[0], "fuente de hoja ocho compartida íntegra")
	check(source_count == 1, "fuente no duplicada")
	for altered: String in ["defensa", "cantidad", "revision", "id", "fuente", "adicional", "faltante"]:
		var catalog: Dictionary = F.catalog()
		for card: Dictionary in catalog.cartas:
			if card.id != Play.MAT_CARD: continue
			if altered == "defensa": card.rasgos.escudos = 2
			elif altered == "cantidad": card.cantidad = 1
			elif altered == "revision": card.revision.estado = "borrador"
			elif altered == "id": card.id = "mataneblinos_adulterado"
			elif altered == "faltante": catalog.cartas.erase(card)
		if altered == "fuente":
			for source: Dictionary in catalog.fuentes:
				if source.id == document.fuentes[0].id: source.sha256 = "a".repeat(64)
		elif altered == "adicional": catalog.cartas.append(document.cartas[0].duplicate(true))
		check(not Play.new(catalog, F.manifest()).is_supported(), "cierre de catálogo: " + altered)
	manifest.market_cards[manifest.market_cards.find(Play.MAT_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), manifest).is_supported(), "número de copias cerrado")
	check(not Previous.new(F.catalog(), F.manifest()).is_supported() and not Play.new(OldF.catalog(), OldF.manifest()).is_supported(), "perfiles previos y nuevo cierran sus manifiestos")
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("mat_identity", F.seats(2), "p1", SEEDS[2]).ok, "preparación ordinaria de identidad")
	var old: Previous = Previous.new(OldF.catalog(), OldF.manifest())
	check(not old.restore_match("mat_identity", Source.new(e.export_authority_entry())).ok and old.get_authority_snapshot().is_empty(), "perfil previo rechaza estado nuevo")
	check(old.prepare_match("old_mat_identity", F.seats(2), "p1", SEEDS[2]).ok, "perfil previo conservado")
	var fresh: Play = Play.new(F.catalog(), F.manifest())
	check(not fresh.restore_match("old_mat_identity", Source.new(old.export_authority_entry())).ok and fresh.get_authority_snapshot().is_empty(), "nuevo perfil rechaza estado anterior")
	var twins: Array[String] = ids(e)
	var bad: Dictionary = e.get_authority_snapshot()
	var before: Dictionary = e.export_authority_entry()
	for zone: Dictionary in bad.zones.values():
		if twins[0] in zone.cards:
			zone.cards.append(twins[0])
			break
	check(not e._state.try_load(bad).ok and e.export_authority_entry() == before, "rechaza ID de instancia duplicado sin mutación")
	bad = e.get_authority_snapshot()
	bad.instances[twins[1]].instance_id = twins[0]
	check(not e._state.try_load(bad).ok and e.export_authority_entry() == before, "identidad interna no puede duplicar copia hermana")

func run() -> void:
	for count: int in [2, 3, 4]: test_selection(count)
	for count: int in [3, 4]: test_split_owners(count)
	test_entry_and_guards()
	for recycle: bool in [false, true]: test_purchase(recycle)
	for kind: String in ["ordinary", "asesinar", "lanzamonedas"]:
		for choice: String in ["none", "pass", "use"]: test_reaction(kind, choice)
	test_multiple_reactors()
	test_identity()
