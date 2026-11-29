extends SceneTree

const F = preload("res://tests/trifulca_fixtures.gd")
const Play = preload("res://scripts/game/trifulca_play.gd")
const Rules = preload("res://scripts/game/trifulca_rules.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	print("TRI_STAGE: admission")
	_admission()
	for count: int in [2, 3, 4]:
		print("TRI_STAGE: routes/%d" % count)
		_routes(count)
	print("TRI_STAGE: rejections")
	_rejections()
	print("TRI_STAGE: restoration")
	_restoration()
	_identity_and_routes()
	if _failures == 0:
		print("E3_TRIFULCA_PLAY_OK: %d comprobaciones." % _checks)
	quit(0 if _failures == 0 else 1)


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("TRI_FAIL: " + label)


func _snapshot(count: int = 2) -> Dictionary:
	return F.snapshot(count, [1, 5, 8], true)


func _loaded(state: Dictionary) -> Play:
	var engine: Play = F.engine()
	var source = F.F.Missions.LatestSource.new()
	source.confirm(engine.profile_identity(), state)
	var result: Dictionary = engine.restore_match(state.match_id, source)
	_expect(result.ok, "carga fiable: " + str(result.get("errors", [])))
	return engine


func _bad_load(state: Dictionary, label: String) -> void:
	var engine: Play = F.engine()
	var source = F.F.Missions.LatestSource.new()
	source.confirm(engine.profile_identity(), state)
	var before: Dictionary = state.duplicate(true)
	_expect(not engine.restore_match(state.match_id, source).ok and engine.get_authority_snapshot().is_empty() and state == before, "carga rechazada: " + label)


func _reject(engine: Play, action: Dictionary, label: String, actor: String = "p1") -> void:
	var before: Dictionary = engine.get_authority_snapshot()
	var result: Dictionary = engine.submit(actor, action)
	_expect(not result.ok and before == engine.get_authority_snapshot(), "rechazo atomico: " + label + " " + str(result))


func _admission() -> void:
	_expect(F.engine().is_supported(), "TRI-01 perfil soportado")
	var actual: Dictionary = F.draft(true)
	_expect(not Play.new(actual, {}, {}, {}).is_supported(), "borrador/fuera de perfil no se promueve")
	var catalog: Dictionary = F.catalog(true)
	_expect(not F.F.engine(catalog).is_supported(), "perfil integrado anterior rechaza Trifulca")
	for kind: String in ["draft", "version", "source", "other_source", "primary", "savant", "sense", "quantity", "metals", "copy", "observer"]:
		var document: Dictionary = F.catalog(true)
		var card: Dictionary = document.cartas[-1]
		match kind:
			"draft": card.revision.estado = "borrador"
			"version": document.version_esquema = 3
			"source": document.fuentes[-1].sha256 = "0".repeat(64)
			"other_source":
				document.fuentes[-1].ruta = "res://tests/trifulca_fixtures.gd"
				document.fuentes[-1].sha256 = FileAccess.get_sha256(document.fuentes[-1].ruta)
			"primary": card.habilidades[0].condicion = {"op": "metales_quemados", "metales": ["peltre"]}
			"savant": card.habilidades[1].condicion = {"op": "siempre"}
			"sense": card.habilidades[0].efectos[0].cantidad = 4
			"quantity": card.cantidad = 2
			"metals": card.metales = ["peltre"]
			"copy": card.vinculos = ["test_action"]
			"observer": document.cartas[8].habilidades[0].efectos = [{"op": "ganar", "recurso": "mision", "cantidad": 1, "objetivo": "propio"}]
		_expect(not F.engine(document).is_supported(), "TRI-01 perfil rechaza " + kind)
	var engine: Play = F.engine()
	var state: Dictionary = _snapshot()
	_expect(not engine.load_authority_snapshot(state).ok and not engine.restore_match(state.match_id, state).ok, "TRI-06 sólo SnapshotSource tipada")
	var source = F.F.Missions.LatestSource.new()
	source.confirm("foreign", state)
	_expect(not engine.restore_match(state.match_id, source).ok, "perfil fuente exacto")


func _routes(count: int) -> void:
	for mode: String in ["peltre_p1", "atium_1", "c2", "omit", "estano", "peltre", "savant_omit"]:
		var state: Dictionary = _snapshot(count)
		var payload: Dictionary = F.payload()
		if mode in ["atium_1", "c2"]:
			payload = F.payload("primaria", true, mode)
		elif mode == "omit":
			payload = F.payload("primaria", false, "", null)
		elif mode in ["estano", "peltre", "savant_omit"]:
			payload = F.payload("metal", mode != "savant_omit", "", "estano" if mode == "savant_omit" else mode)
		var engine: Play = _loaded(state)
		var action: Dictionary = F.intent(state, payload)
		var result: Dictionary = engine.submit("p1", action)
		_expect(result.ok, "TRI-02/03 ruta %s/%d: %s" % [mode, count, str(result)])
		var after: Dictionary = engine.get_authority_snapshot()
		if not result.ok:
			continue
		var attack: int = 0 if mode in ["omit", "savant_omit"] else (2 if mode in ["estano", "peltre"] else 3)
		_expect(after.players[0].turn_resources.ataque == attack and after.players[0].turn_resources.mision == 0 and after.players[0].turn_resources.recursos == (2 if mode in ["peltre_p1", "atium_1", "c2"] else 0) and after.players[0].persistent.boxings == state.players[0].persistent.boxings, "ganancias exactas sin Boxings")
		_expect(after.missions == state.missions and after.authority.rng_state == state.authority.rng_state and after.authority.completed_sequences == state.authority.completed_sequences, "reserva no avanza ni concede premio/azar")
		_expect("c1" not in after.zones.p1_mano.cards and after.zones.p1_juego.cards.count("c1") == 1 and after.instances.c1.state.ability_uses == {Rules.MARK: 1}, "movimiento y cierre único")
		var used: int = 0
		for token: Dictionary in after.players[0].metals:
			if token.used_this_turn:
				used += 1
				_expect(not token.exhausted, "quema ordinaria y Atium conservan la ficha sin agotar")
		_expect(used == (1 if mode in ["peltre_p1", "atium_1"] else 0), "carta y omisiones no consumen cupo")
		_expect(("c2" in after.zones.p1_juego.cards) == (mode == "c2"), "combustible se mueve sólo cuando alimenta")
		_expect(engine.submit("p1", action) == result and after == engine.get_authority_snapshot(), "TRI-05 reenvío idempotente")
		_reject(engine, F.intent(after, payload, "new_id"), "instancia consumida")
		var restored: Play = _loaded(after)
		_expect(restored.get_authority_snapshot() == after and restored.submit("p1", action) == result, "TRI-06 restauración sin reaplicar")
		var view: Dictionary = engine.get_view("p2")
		var text_view: String = JSON.stringify(view)
		_expect(not text_view.contains("trifulca_revision") and not text_view.contains("canonical") and not text_view.contains("rng_state") and not text_view.contains("ability_uses"), "TRI-07 marcas/recibos/RNG privados")
		_expect(mode == "c2" or not text_view.contains('"c2"'), "tercero no recibe combustible oculto en mano")
		_expect(not JSON.stringify(engine.get_view("p1")).contains("trifulca_revision"), "propietario no recibe marcas")


func _rejections() -> void:
	for kind: String in ["extra", "partial", "receptor", "flaring", "old_burn", "spent", "exhausted", "limit", "self", "foreign", "zone", "resource", "attack", "revision", "phase", "dead"]:
		var state: Dictionary = _snapshot()
		var payload: Dictionary = F.payload()
		match kind:
			"extra": payload["ganancia"] = 2
			"partial": payload.aplicar = "mision"
			"receptor": payload = F.payload("metal"); payload["receptora"] = "c2"
			"flaring": payload.origen["flaring"] = true
			"old_burn": payload.origen.id = "cobre_1"
			"spent", "limit":
				if kind == "spent":
					state.players[0].metals[-1].used_this_turn = true
					state.players[0].burned["peltre"] = 1
				else:
					state.players[0].metals[0].used_this_turn = true
					state.players[0].burned["cobre"] = 1
			"exhausted": state.players[0].metals[-1].exhausted = true
			"self": payload.origen = {"tipo": "carta", "id": "c1"}
			"foreign": payload.instance_id = "absent"
			"zone": state.zones.p1_mano.cards.erase("c1"); state.zones.p1_mazo.cards.append("c1")
			"resource": state.players[0].turn_resources.recursos = Registry.MAX_INT - 1
			"attack": state.players[0].turn_resources.ataque = Registry.MAX_INT - 2
			"revision": state.revision = Registry.MAX_INT
			"phase": state.turn.phase = "inicio"
			"dead": state.players[1].health = 0; state.players[1].eliminated = true
		if kind == "dead":
			_bad_load(state, "menos de dos vivos")
			continue
		var engine: Play = _loaded(state)
		_reject(engine, F.intent(state, payload), kind)
	var state: Dictionary = _snapshot()
	var engine: Play = _loaded(state)
	_reject(engine, F.intent(state, F.payload()), "plaza ajena", "p2")
	# El combustible no utiliza cupo aunque ya esté lleno.
	state.players[0].metals[0].used_this_turn = true
	state.players[0].burned["cobre"] = 1
	engine = _loaded(state)
	_expect(engine.submit("p1", F.intent(state, F.payload("primaria", true, "c2"))).ok, "carta combustible con cupo de fichas lleno")
	# Un manejador sustituido no puede ganar recursos ni mover cartas adicionales.
	engine = _loaded(_snapshot())
	engine._handlers[Rules.ACTION] = _forged_handler
	_reject(engine, F.intent(engine.get_authority_snapshot(), F.payload()), "manejador alterado")


func _forged_handler(candidate: Dictionary, _actor: String, _payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	candidate.players[0].turn_resources.ataque += 99
	return ""


func _restoration() -> void:
	var engine: Play = _loaded(_snapshot())
	_expect(engine.submit("p1", F.intent(engine.get_authority_snapshot(), F.payload())).ok, "semilla restauración")
	var confirmed: Dictionary = engine.get_authority_snapshot()
	for kind: String in ["mark", "receipt", "canonical", "revision", "hand", "used", "exhausted", "burned", "unknown", "second", "ledger"]:
		var state: Dictionary = confirmed.duplicate(true)
		match kind:
			"mark": state.instances.c1.state.ability_uses.clear()
			"receipt": state.authority.receipts.clear()
			"canonical": state.authority.receipts.p1.trifulca.canonical = "invalid"
			"revision": state.instances.c1.state.ability_uses[Rules.MARK] = 0
			"hand": state.zones.p1_juego.cards.erase("c1"); state.zones.p1_mano.cards.append("c1")
			"used": state.players[0].metals[-1].used_this_turn = false; state.players[0].burned.clear()
			"exhausted": state.players[0].metals[-1].exhausted = true
			"burned": state.players[0].burned.peltre = 2
			"unknown": state.instances.c2.state.flags["sense"] = true
			"second": state.instances.c2.definition_id = "mercado_05_f01_izquierda"
			"ledger": state.authority.completed_sequences["fake"] = {}
		_bad_load(state, kind)
	# Fuente y descriptores se vuelven a comprobar en la autoridad.
	engine._catalog.fuentes[-1].sha256 = "0".repeat(64)
	_reject(engine, F.intent(confirmed, F.payload(), "source_changed"), "fuente cambiada")


func _identity_and_routes() -> void:
	var state: Dictionary = _snapshot()
	var engine: Play = F.engine()
	var source = F.F.Missions.LatestSource.new()
	source.confirm("foreign_profile", state)
	_expect(not engine.restore_match(state.match_id, source).ok, "TRI-03 identidad distinta rechazada")
	for route: String in ["primaria", "metal"]:
		engine = _loaded(state)
		var payload: Dictionary = F.payload() if route == "primaria" else F.payload("metal")
		_expect(engine.submit("p1", F.intent(state, payload)).ok, "primera oportunidad " + route)
		var after: Dictionary = engine.get_authority_snapshot()
		var other: Dictionary = F.payload("metal") if route == "primaria" else F.payload()
		_reject(engine, F.intent(after, other, "other_route"), "exclusion mutua " + route)
	engine = _loaded(state)
	var wrong: Dictionary = F.payload()
	wrong.metal = "hierro"
	_reject(engine, F.intent(state, wrong), "metal no indicado")
	state = _snapshot()
	state.instances.c1.owner_id = "p2"
	state.zones.p1_mano.cards.erase("c1")
	state.zones.p2_mano.cards.append("c1")
	engine = _loaded(state)
	_reject(engine, F.intent(state, F.payload()), "instancia ajena")

	# Savant is tied to an explicit card-as-metal intent, not a refresh operation.
	state = _snapshot()
	engine = _loaded(state)
	for metal: Variant in ["hierro", ["peltre", "estano"], null]:
		wrong = F.payload("metal")
		wrong.metal = metal
		_reject(engine, F.intent(state, wrong), "metal Savant invalido")
	wrong = F.payload("metal")
	wrong.origen = {"tipo": "refrescar", "id": "c2"}
	_reject(engine, F.intent(state, wrong), "refrescar no activa Savant")
	state.players[0].turn_resources.ataque = Registry.MAX_INT - 1
	engine = _loaded(state)
	_reject(engine, F.intent(state, F.payload("metal")), "Savant overflow atomico")
	state.players[0].turn_resources.ataque = Registry.MAX_INT - 3
	state.players[0].turn_resources.recursos = Registry.MAX_INT - 2
	engine = _loaded(state)
	_expect(engine.submit("p1", F.intent(state, F.payload())).ok, "primaria admite limite exacto")
	var exact: Dictionary = engine.get_authority_snapshot()
	_expect(exact.players[0].turn_resources.ataque == Registry.MAX_INT and exact.players[0].turn_resources.recursos == Registry.MAX_INT, "ambos saldos alcanzan limite exacto")
	# Savant and card fuel are both outside the metal-token burn capacity.
	state = _snapshot()
	state.players[0].metals[0].used_this_turn = true
	state.players[0].burned["cobre"] = 1
	engine = _loaded(state)
	_expect(engine.submit("p1", F.intent(state, F.payload("metal"))).ok, "Savant con cupo de fichas lleno")
