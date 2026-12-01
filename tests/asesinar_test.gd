extends SceneTree
const Play = preload("res://scripts/game/asesinar_play.gd")
const Rules = preload("res://scripts/game/asesinar_rules.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
var checks: int = 0
var failures: int = 0
class Source extends Play.SnapshotSource:
	var entry: Dictionary
	func _init(value: Dictionary) -> void:
		entry = value.duplicate(true)
	func latest(_match_id: String, _profile_id: String) -> Dictionary:
		return entry.duplicate(true)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func make(count: int = 3, owner: String = "p2", scenario: String = "defensores", location: String = "mano") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "ASE-01 descriptor fijado")
	check(e.prepare_match("ase_test", count, owner, null if count == 2 else "p2", scenario, location).ok, "ASE-02 fixture cerrado")
	return e

func intent(e: Play, kind: String, payload: Dictionary) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary, actor: String = "p1") -> Dictionary:
	return e.submit(actor, intent(e, kind, payload))

func primary(e: Play, market: Variant = null) -> Dictionary:
	return act(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": market})

func secondary(e: Play, ally: String = "soldado") -> Dictionary:
	return act(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": ally})

func response(e: Play, use: bool) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"window_id": Rules.window_id(s), "ally_id": Rules.pending_ally(s), "instance_id": "esconderse", "use": use}

func reject(e: Play, input: Dictionary, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, input).ok and e.export_authority_entry() == before, "ASE-03 rechazo atómico con RNG y recibos")

func restore(e: Play) -> Play:
	var fresh: Play = Play.new()
	check(fresh.restore_match("ase_test", Source.new(e.export_authority_entry())).ok, "ASE-03 restauración reproducida")
	check(fresh.export_authority_entry() == e.export_authority_entry(), "ASE-03 snapshot y diario idénticos")
	return fresh

func test_primary() -> void:
	for count: int in [2, 3, 4]:
		for market: Variant in [null, "mercado_a", "mercado_b"]:
			var e: Play = restore(make(count))
			var rng: int = e.get_authority_snapshot().authority.rng_state
			var request: Dictionary = intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": market})
			check(e.submit("p1", request).ok, "ASE-02 primaria +3 y Empujar opcional REG-050")
			var s: Dictionary = e.get_authority_snapshot()
			check(s.players[0].turn_resources.ataque == 3 and s.players[0].burned.acero == 1 and s.players[0].metals[0].used_this_turn and not s.players[0].metals[0].exhausted, "ASE-02 paga una ficha normal")
			check(s.zones.p1_juego.cards.has("asesinar") and not s.zones.p1_mano.cards.has("asesinar"), "ASE-02 traslada la Acción")
			check(s.zones.mercado.cards.size() == 2 and s.authority.rng_state == rng, "ASE-03 Mercado conservado sin azar adicional")
			if market == null:
				check(s.zones.eliminadas.cards.is_empty() and s.zones.mazo_mercado.cards == ["mercado_repuesto"], "ASE-02 omitir conserva combate y Mercado")
			else:
				check(s.zones.eliminadas.cards == [market] and s.zones.mazo_mercado.cards.is_empty() and "mercado_repuesto" in s.zones.mercado.cards and market not in s.zones.mercado.cards, "ASE-02 elimina y repone inmediatamente")
			check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "ASE-03 reenvío idempotente primaria")
			e = restore(e)
			reject(e, intent(e, "jugar_asesinar", request.payload))

func test_secondary() -> void:
	for count: int in [2, 3, 4]:
		for ally: String in ["soldado", "defensor_ficticio"]:
			for use: bool in [true, false]:
				var e: Play = make(count)
				check(primary(e).ok, "ASE-02 primaria antes de adicional")
				reject(e, intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": "p2_aliado"}))
				var views: Dictionary = {}
				for id: String in e.get_authority_snapshot().player_order:
					views[id] = e.get_view(id)
				var request: Dictionary = intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": ally})
				check(e.submit("p1", request).ok, "DEC-053 cualquiera de dos Defensores")
				var s: Dictionary = e.get_authority_snapshot()
				check(s.players[0].turn_resources.ataque == 3 and s.players[0].burned.acero == 2 and s.players[0].metals[1].used_this_turn, "ASE-02 derrota directa no consume combate")
				check(ally in s.zones.p2_juego.cards and s.turn.counters.e_stage == 1, "DEC-054 suspende derrota")
				check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "ASE-03 reenvío durante ventana")
				for id: String in s.player_order:
					var view: Dictionary = e.get_view(id)
					check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters"), "ASE-03 sin autoridad en vistas")
					check(view.zones.p2_mano.has("cards") == (id == "p2"), "ASE-03 Esconderse privada")
					if id == "p2":
						check(view.resolution.options == ["usar", "pasar"] and view.resolution.ally_id == ally, "ASE-03 ventana solo al reactor")
					else:
						var before: Dictionary = views[id].duplicate(true)
						before.erase("revision")
						view.erase("revision")
						before.players[0].metals[1].used_this_turn = true
						before.players[0].burned.acero = 2
						# Flags de instancia solo se proyectan si el contrato de vista lo permite.
						check(view == before, "ASE-03 sin identidad del reactor ni metadatos de ventana")
				e = restore(e)
				var answer: Dictionary = intent(e, "reaccionar_esconderse", response(e, use))
				check(e.submit("p2", answer).ok, "DEC-054 usar o pasar")
				s = e.get_authority_snapshot()
				check((ally in s.zones.p2_juego.cards) == use and (ally in s.zones.p2_descarte.cards) != use, "DEC-054 salva una instancia o derrota al descarte propio")
				check(("esconderse" in s.zones.p2_descarte.cards) == use and s.turn.counters == {} and s.players[0].turn_resources.ataque == 3, "ASE-02 conserva combate y cierra reacción")
				check(Rules.Combat.protectors(s, "p2").size() == (2 if use else 1), "DEC-053 protección persiste")
				check(e.submit("p2", answer).ok and e.get_authority_snapshot() == s, "ASE-03 reenvío reacción")
				e = restore(e)
				reject(e, intent(e, "adicional_asesinar", request.payload))
	for count: int in [3, 4]:
		var e: Play = make(count, "p1")
		check(primary(e).ok and secondary(e, "p3_aliado").ok, "DEC-053 protección independiente por oponente")
		check("p3_aliado" in e.get_authority_snapshot().zones.p3_descarte.cards and Rules.Combat.protectors(e.get_authority_snapshot(), "p2").size() == 2, "ASE-02 no exige derrotar Defensores ajenos")
	for owner: String in ["p1", "p2"]:
		var e: Play = make(3, owner, "normal", "descarte")
		check(primary(e).ok and secondary(e, "soldado").ok and "soldado" in e.get_authority_snapshot().zones.p2_descarte.cards, "ASE-02 sin reactor disponible aplica derrota")

func test_invalid() -> void:
	var e: Play = make(4, "p3")
	reject(e, intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": "soldado"}))
	for market: Variant in ["inexistente", "p2_oculta", 1, true, [], {}]:
		reject(e, intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": market}))
	for token: String in ["p2_peltre_1", "p1_hierro_1", "falsa"]:
		reject(e, intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": token, "market_id": null}))
	check(primary(e, "mercado_a").ok, "ASE-03 primaria tras rechazos")
	for ally: String in ["p1_aliado", "p2_oculta", "esconderse", "asesinar", "inexistente", "p2_aliado"]:
		reject(e, intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": ally}))
	reject(e, intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "ally_id": "soldado"}))
	check(secondary(e).ok, "ASE-03 secundaria tras rechazos")
	var payload: Dictionary = response(e, true)
	for actor: String in ["p1", "p2", "p4", "desconocido"]:
		reject(e, intent(e, "reaccionar_esconderse", payload), actor)
	for field: String in ["window_id", "ally_id", "instance_id", "use"]:
		var bad: Dictionary = payload.duplicate(true)
		bad[field] = "falso"
		reject(e, intent(e, "reaccionar_esconderse", bad), "p3")
	var bad: Dictionary = payload.duplicate(true)
	bad.resultado = "salvado"
	reject(e, intent(e, "reaccionar_esconderse", bad), "p3")
	for kind: String in ["jugar_asesinar", "adicional_asesinar", "ensayo_asesinar", "refrescar_metal"]:
		reject(e, intent(e, kind, {}))
	var request: Dictionary = intent(e, "reaccionar_esconderse", payload)
	request.expected_revision = 0
	reject(e, request, "p3")
	request = intent(e, "reaccionar_esconderse", payload)
	request.match_id = "otra"
	reject(e, request, "p3")
	var forged: Dictionary = e.export_authority_entry()
	forged.snapshot.players[0].turn_resources.ataque = 4
	var fresh: Play = Play.new()
	check(not fresh.restore_match("ase_test", Source.new(forged)).ok and fresh.get_authority_snapshot().is_empty(), "ASE-03 restauración falsificada")
	check(not e.load_authority_snapshot(e.get_authority_snapshot()).ok, "ASE-03 snapshot de cliente prohibido")
	check(act(e, "reaccionar_esconderse", payload, "p3").ok, "ASE-03 reactor ajeno al aliado puede salvarlo")
	request = e.export_authority_entry().commands.back().intent.duplicate(true)
	request.payload.use = false
	reject(e, request, "p3")
	reject(e, intent(e, "reaccionar_esconderse", payload), "p3")
	for scenario: String in ["refresco_acero", "refresco_hierro"]:
		e = make(3, "p2", scenario)
		var token: String = "p1_acero_1" if scenario == "refresco_acero" else "p1_hierro_1"
		check(act(e, "refrescar_metal", {"instance_id": "asesinar", "token_id": token}).ok, "REG-017 Asesinar refresca acero o hierro")
		var s: Dictionary = e.get_authority_snapshot()
		check("asesinar" in s.zones.p1_descarte.cards and s.players[0].burned == {} and s.players[0].turn_resources.ataque == 0, "REG-017 refresco sin primaria ni quemar")
		e = restore(e)
		reject(e, intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "market_id": null}))

func test_market_recycling() -> void:
	for count: int in [2, 3, 4]:
		for scenario: String in ["mercado_agotado", "mercado_reciclado"]:
			var e: Play = restore(make(count, "p2", scenario))
			var before: Dictionary = e.get_authority_snapshot()
			var request: Dictionary = intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": "mercado_a"})
			var bad: Dictionary = request.duplicate(true)
			bad.payload.token_id = "p1_hierro_1"
			reject(e, bad)
			check(e.submit("p1", request).ok, "ASE-02 SRC-002 recicla al agotar Mercado")
			var s: Dictionary = e.get_authority_snapshot()
			check(s.zones.mercado.cards.size() == 2 and s.zones.eliminadas.cards.is_empty() and s.players[0].turn_resources.ataque == 3 and s.players[0].burned.acero == 1, "ASE-02 reposición y pago completos")
			check(s.instances.size() == before.instances.size(), "ASE-03 reciclaje conserva instancias")
			var candidates: Array = ["mercado_a"] if scenario == "mercado_agotado" else ["eliminada_a", "eliminada_b", "mercado_a"]
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = before.authority.rng_seed
			rng.state = before.authority.rng_state
			Rules.Cycle.new(Rules.Setup.definitions(), before.catalog_id)._shuffle(candidates, rng)
			check(s.zones.mercado.cards == ["mercado_b", candidates.back()] and s.zones.mazo_mercado.cards == candidates.slice(0, candidates.size() - 1) and s.authority.rng_state == rng.state, "ASE-03 RNG de autoridad reproduce barajado existente")
			check((s.authority.rng_state != before.authority.rng_state) == (scenario == "mercado_reciclado"), "ASE-03 RNG avanza solo si hay elecciones aleatorias")
			for id: String in candidates:
				check(s.instances[id].owner_id == null and s.instances[id].state == {"ability_uses": {}, "flags": {}}, "ASE-03 reciclaje limpia propietario y marcas")
			for id: String in s.player_order:
				var view: Dictionary = e.get_view(id)
				check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters") and not view.zones.mazo_mercado.has("cards"), "ASE-03 reciclaje no revela RNG ni orden del mazo")
				check(view.zones.p2_mano.has("cards") == (id == "p2") and view.resolution == null, "ASE-03 reciclaje mantiene mano y reactor privados")
			check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "ASE-03 reenvío no vuelve a barajar")
			e = restore(e)
			check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "ASE-03 restauración conserva recibo y RNG reciclados")
			check(secondary(e).ok, "ASE-02 secundaria después de reciclar")
			e = restore(e)
			check(act(e, "reaccionar_esconderse", response(e, false), "p2").ok, "ASE-03 reacción tras reciclar y restaurar")
			check(e.get_authority_snapshot().authority.rng_state == s.authority.rng_state, "ASE-03 reacción no consume RNG reciclado")
		var omitted: Play = make(count, "p2", "mercado_agotado")
		check(primary(omitted).ok and omitted.get_authority_snapshot().zones.mercado.cards == ["mercado_a", "mercado_b"], "ASE-02 omitir no recicla innecesariamente")

func test_limits() -> void:
	for params: Array in [[1, "p2", null, "normal", "mano"], [5, "p2", "p2", "normal", "mano"], [3, "p2", "p2", "multiple_reactores", "mano"], [3, "p2", "p2", "normal", "juego"]]:
		var fresh: Play = Play.new()
		check(not fresh.prepare_match("fuera", params[0], params[1], params[2], params[3], params[4]).ok and fresh.get_authority_snapshot().is_empty(), "ASE-03 fixture fuera de alcance")
	var e: Play = make()
	var request: Dictionary = intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": null})
	reject(e, request, "p2")
	for field: String in ["instance_id", "token_id"]:
		var bad: Dictionary = request.duplicate(true)
		bad.payload[field] = "falso"
		reject(e, bad)
	var s: Dictionary = e.get_authority_snapshot()
	s.players[0].turn_resources.ataque = Rules.R.MAX_INT - 2
	check(e._state.try_load(s).ok, "ASE-03 fixture interno de desbordamiento")
	reject(e, request)
	e = make()
	s = e.get_authority_snapshot()
	s.turn.phase = "combate"
	check(e._state.try_load(s).ok, "ASE-03 fixture interno de fase")
	reject(e, request)
	e = make()
	check(primary(e).ok, "ASE-03 primaria para agotamiento ID")
	s = e.get_authority_snapshot()
	s.authority.next_id = Rules.R.MAX_INT
	check(e._state.try_load(s).ok, "ASE-03 fixture interno de ID agotado")
	reject(e, intent(e, "adicional_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_2", "ally_id": "soldado"}))
	e = make(3, "p2", "refresco_acero")
	reject(e, intent(e, "jugar_asesinar", {"instance_id": "asesinar", "token_id": "p1_acero_1", "market_id": null}))
	check(primary(e).ok == false, "ASE-03 ficha agotada rechazada")
	e = make()
	reject(e, intent(e, "refrescar_metal", {"instance_id": "asesinar", "token_id": "p1_acero_1"}))

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/asesinar.json"))
	var validated: Dictionary = Catalog.new().validate(d)
	if not validated.ok:
		print(validated.errors)
		quit(1)
		return
	check(validated.ok, "ASE-01 catálogo válido")
	check(d.cartas[0].id == Rules.CARD and d.cartas[0].cantidad == 1 and d.cartas[0].coste_compra == 3 and d.cartas[0].metales == ["acero", "hierro"] and d.cartas[0].revision.estado == "borrador", "ASE-01 identidad y cantidad")
	check(FileAccess.get_sha256("C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.2.png") == d.fuentes[0].sha256, "ASE-01 fuente local cotejada")
	test_primary()
	test_secondary()
	test_invalid()
	test_limits()
	test_market_recycling()
	if failures == 0:
		print("E3_ASESINAR_OK %d comprobaciones" % checks)
	quit(0 if failures == 0 else 1)
