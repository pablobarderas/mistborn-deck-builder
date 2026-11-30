extends SceneTree

const F = preload("res://tests/sobrevivir_fixtures.gd")
const Play = preload("res://scripts/game/sobrevivir_play.gd")
const Rules = preload("res://scripts/game/sobrevivir_rules.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_admission()
	_routes()
	_health_limits()
	_two_instances()
	_later_additional()
	_rejections()
	_restoration()
	if failures == 0:
		print("E3_SOBREVIVIR_OK: %d comprobaciones." % checks)
	quit(0 if failures == 0 else 1)


func _expect(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("SOB_FAIL: " + label)


func _loaded(state: Dictionary) -> Play:
	var engine: Play = F.engine()
	var source = F.F.Missions.LatestSource.new()
	source.confirm(engine.profile_identity(), state)
	var result: Dictionary = engine.restore_match(state.match_id, source)
	_expect(result.ok, "carga fiable: " + str(result) + " state=" + str({"phase": state.turn.phase, "resources": state.players[0].turn_resources, "burn": state.players[0].burned, "limit": state.players[0].burn_limit}))
	return engine


func _bad_load(state: Dictionary, label: String) -> void:
	var engine: Play = F.engine()
	var source = F.F.Missions.LatestSource.new()
	source.confirm(engine.profile_identity(), state)
	_expect(not engine.restore_match(state.match_id, source).ok and engine.get_authority_snapshot().is_empty(), "carga rechazada: " + label)


func _reject(engine: Play, action: Dictionary, label: String, actor: String = "p1") -> void:
	var before: Dictionary = engine.get_authority_snapshot()
	var result: Dictionary = engine.submit(actor, action)
	_expect(not result.ok and before == engine.get_authority_snapshot(), "rechazo atomico: " + label + " " + str(result))


func _admission() -> void:
	var document: Dictionary = F.draft()
	var checked: Dictionary = Catalog.new().validate(document)
	_expect(checked.ok and checked.verified.is_empty() and checked.counts.borrador == 1, "descriptor borrador v4 valido: " + str(checked))
	_expect(Rules.card_supported(document.cartas[0]) and Rules.source_supported(document), "descriptor y fuente exactos")
	_expect(F.engine().is_supported(), "perfil soportado")
	_expect(not Play.new(document, {}, {}, {}).is_supported(), "borrador no promovido")
	_expect(not F.F.engine(F.catalog()).is_supported(), "perfil anterior rechaza carta")
	for kind: String in ["source", "quantity", "primary", "additional", "metal", "draft", "observer"]:
		var catalog: Dictionary = F.catalog()
		match kind:
			"source": catalog.fuentes[-1].sha256 = "0".repeat(64)
			"quantity": catalog.cartas[-1].cantidad = 1
			"primary": catalog.cartas[-1].habilidades[0].efectos[0].cantidad = 2
			"additional": catalog.cartas[-1].habilidades[1].efectos[0].cantidad = 3
			"metal": catalog.cartas[-1].metales = ["peltre"]
			"draft": catalog.cartas[-1].revision.estado = "borrador"
			"observer": catalog.cartas[8].habilidades[0].efectos = [{"op": "ganar", "recurso": "mision", "cantidad": 1, "objetivo": "propio"}]
		_expect(not F.engine(catalog).is_supported(), "admision rechaza " + kind)
	var state: Dictionary = F.snapshot()
	_expect(not F.engine().load_authority_snapshot(state).ok and not F.engine().restore_match(state.match_id, state).ok, "solo fuente tipada")
	_bad_load(F.snapshot(3), "tres plazas fuera del perfil")
	state.turn.number = 2
	_bad_load(state, "turno posterior fuera del perfil")
	state = F.snapshot()
	var second: Dictionary = state.players[0].metals[-1].duplicate(true)
	second.token_id = "second_pewter"
	state.players[0].metals.append(second)
	_bad_load(state, "segunda ficha ordinaria de peltre")


func _routes() -> void:
	for mode: String in ["token", "card", "omit", "estano", "peltre"]:
		var state: Dictionary = F.snapshot()
		var engine: Play = _loaded(state)
		var payload: Dictionary = F.payload()
		if mode == "card": payload = F.payload("primaria", true, "c2")
		if mode == "omit": payload = F.payload("primaria", false, "", null)
		if mode in ["estano", "peltre"]: payload = F.payload("metal", true, "", mode)
		var action: Dictionary = F.intent(state, payload)
		var result: Dictionary = engine.submit("p1", action)
		_expect(result.ok, "primera ruta " + mode + " " + str(result))
		if not result.ok: continue
		var after: Dictionary = engine.get_authority_snapshot()
		var paid: bool = mode in ["token", "card"]
		_expect(after.players[0].health == (33 if paid else 30) and after.players[0].turn_resources == state.players[0].turn_resources, "ganancias exactas " + mode)
		_expect(after.authority.rng_state == state.authority.rng_state and after.missions == state.missions, "sin RNG ni avance automatico")
		_expect(after.instances.c1.state.ability_uses == {Rules.MARK: 1} and "c1" in after.zones.p1_juego.cards, "cierre primera ruta")
		_expect(engine.submit("p1", action) == result and after == engine.get_authority_snapshot(), "reenvio primera ruta")
		_reject(engine, F.intent(after, F.payload(), "repeat"), "segunda primaria")
		var restored: Play = _loaded(after)
		_expect(restored.get_authority_snapshot() == after and restored.submit("p1", action) == result, "restauracion primera ruta")
		if not paid:
			_reject(engine, F.intent(after, F.payload("adicional", true, "c2"), "extra"), "adicional sin primaria pagada")
			continue
		_reject(engine, F.intent(after, F.payload("adicional", true, "peltre_p1" if mode == "token" else "c2"), "reuse"), "fuente anterior no reutilizable")
		var source: String = "c2" if mode == "token" else "peltre_p1"
		var extra: Dictionary = F.intent(after, F.payload("adicional", true, source), "extra")
		var added: Dictionary = engine.submit("p1", extra)
		_expect(added.ok, "adicional posterior con fuente distinta " + mode + " " + str(added))
		if not added.ok: continue
		var final: Dictionary = engine.get_authority_snapshot()
		_expect(final.players[0].health == 37 and final.players[0].turn_resources == state.players[0].turn_resources, "total de ambos escalones")
		_expect(final.instances.c1.state.ability_uses == {Rules.MARK: 1, Rules.ADD_MARK: 2} and final.instances.c2.state.ability_uses.size() == 1, "cierres separados")
		_expect(final.players[0].metals[-1].used_this_turn and not final.players[0].metals[-1].exhausted and final.players[0].burned.peltre == 1, "una ficha usada sin refrescar")
		_expect(engine.submit("p1", extra) == added and final == engine.get_authority_snapshot(), "reenvio adicional")
		restored = _loaded(final)
		_expect(restored.get_authority_snapshot() == final and restored.submit("p1", extra) == added, "restauracion ambos escalones y reenvio")
		_reject(engine, F.intent(final, F.payload("adicional", true, source), "extra_again"), "segundo adicional")
		var view: String = JSON.stringify(engine.get_view("p2"))
		_expect(not view.contains(Rules.MARK) and not view.contains(Rules.ADD_MARK) and not view.contains("canonical") and not view.contains("rng_state"), "vista sin cierres privados")


func _later_additional() -> void:
	var state: Dictionary = F.snapshot()
	state.players[0].turn_resources.mision = 1
	var engine: Play = _loaded(state)
	_expect(engine.submit("p1", F.intent(state, F.payload())).ok, "primaria antes de otra accion")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(engine.submit("p1", F.F.advance(after, 5, "between")).ok, "avance de mision entre escalones")
	after = engine.get_authority_snapshot()
	var before: int = after.players[0].health
	_expect(engine.submit("p1", F.intent(after, F.payload("adicional", true, "c2"), "later")).ok, "adicional tras otra accion del turno")
	var final: Dictionary = engine.get_authority_snapshot()
	_expect(final.players[0].health == mini(40, before + 4) and final.players[0].turn_resources == after.players[0].turn_resources, "solo ganancias adicionales tras otra accion")
	_expect(_loaded(final).get_authority_snapshot() == final, "restauracion con recibo intermedio")


func _rejections() -> void:
	for kind: String in ["extra", "wrong_metal", "atium", "spent", "exhausted", "limit", "self", "foreign", "zone", "phase", "additional_first"]:
		var state: Dictionary = F.snapshot()
		var payload: Dictionary = F.payload()
		match kind:
			"extra": payload["ganancia"] = 9
			"wrong_metal": payload.metal = "estano"
			"atium": payload.origen.id = "atium_1"
			"spent": state.players[0].metals[-1].used_this_turn = true; state.players[0].burned["peltre"] = 1
			"exhausted": state.players[0].metals[-1].exhausted = true
			"limit": state.players[0].burn_limit = 0
			"self": payload.origen = {"tipo": "carta", "id": "c1"}
			"foreign": payload.instance_id = "missing"
			"zone": state.zones.p1_mano.cards.erase("c1"); state.zones.p1_mazo.cards.append("c1")
			"phase": state.turn.phase = "inicio"
			"additional_first": payload.ruta = "adicional"
		if kind == "limit":
			state.players[0].burn_limit = 1
			state.players[0].metals[0].used_this_turn = true
			state.players[0].burned[state.players[0].metals[0].metal] = 1
		var engine: Play = _loaded(state)
		_reject(engine, F.intent(state, payload), kind)
	var state: Dictionary = F.snapshot()
	var engine: Play = _loaded(state)
	_reject(engine, F.intent(state, F.payload()), "plaza ajena", "p2")
	_expect(engine.submit("p1", F.intent(state, F.payload())).ok, "primaria para rechazos del adicional")
	var paid: Dictionary = engine.get_authority_snapshot()
	_reject(engine, F.intent(paid, F.payload("adicional"), "same_token"), "misma ficha no paga dos escalones")
	_reject(engine, F.intent(paid, F.payload("adicional", false, "", null), "omit_extra"), "omision adicional no consume oportunidad")
	_reject(engine, F.intent(paid, F.payload("adicional", true, "c1"), "self_extra"), "carta propia no paga su adicional")

	engine = _loaded(F.snapshot())
	engine._handlers[Rules.ACTION] = _forged
	_reject(engine, F.intent(engine.get_authority_snapshot(), F.payload()), "manejador alterado")


func _forged(candidate: Dictionary, _actor: String, _payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	candidate.players[0].turn_resources.ataque += 99
	return ""


func _restoration() -> void:
	var engine: Play = _loaded(F.snapshot())
	_expect(engine.submit("p1", F.intent(engine.get_authority_snapshot(), F.payload())).ok, "primaria restauracion")
	var state: Dictionary = engine.get_authority_snapshot()
	_expect(engine.submit("p1", F.intent(state, F.payload("adicional", true, "c2"), "extra")).ok, "adicional restauracion")
	var confirmed: Dictionary = engine.get_authority_snapshot()
	for kind: String in ["mark", "receipt", "canonical", "revision", "hand", "used", "exhausted", "unknown", "third", "receipt_id"]:
		state = confirmed.duplicate(true)
		match kind:
			"mark": state.instances.c1.state.ability_uses.erase(Rules.ADD_MARK)
			"receipt": state.authority.receipts.p1.erase("extra")
			"canonical": state.authority.receipts.p1.extra.canonical = "invalid"
			"revision": state.instances.c2.state.ability_uses[Rules.MARK] = 1
			"hand": state.zones.p1_juego.cards.erase("c2"); state.zones.p1_mano.cards.append("c2")
			"used": state.players[0].metals[-1].used_this_turn = false; state.players[0].burned.clear()
			"exhausted": state.players[0].metals[-1].exhausted = true
			"unknown": state.instances.c2.state.flags["sense"] = true
			"third":
				F.F.cards(state, 2, "p1_mano", "p1", Rules.CARD)
			"receipt_id":
				state.authority.receipts.p1["other"] = state.authority.receipts.p1.extra
				state.authority.receipts.p1.erase("extra")
		_bad_load(state, kind)
	engine._catalog.fuentes[-1].sha256 = "0".repeat(64)
	_reject(engine, F.intent(confirmed, F.payload(), "source_changed"), "fuente cambiada")


func _health_limits() -> void:
	for health: int in [38, 40]:
		var state: Dictionary = F.snapshot()
		state.players[0].health = health
		var engine: Play = _loaded(state)
		var first: Dictionary = F.intent(state, F.payload())
		var first_result: Dictionary = engine.submit("p1", first)
		_expect(first_result.ok, "primaria en limite " + str(health))
		var after: Dictionary = engine.get_authority_snapshot()
		_expect(after.players[0].health == 40 and after.players[0].metals[-1].used_this_turn, "tope consume ficha")
		var extra: Dictionary = F.intent(after, F.payload("adicional", true, "c2"), "cap_extra")
		var result: Dictionary = engine.submit("p1", extra)
		var final: Dictionary = engine.get_authority_snapshot()
		_expect(result.ok and final.players[0].health == 40 and "c2" in final.zones.p1_juego.cards, "tope consume carta adicional")
		_expect(engine.submit("p1", extra) == result and engine.get_authority_snapshot() == final, "tope reenvio sin consumo doble")
		_expect(_loaded(final).get_authority_snapshot() == final, "tope restaurable")


func _two_instances() -> void:
	var state: Dictionary = F.snapshot()
	F.F.cards(state, 1, "p1_mano", "p1", Rules.CARD)
	var second_id: String = "integrated_p1_mano_00000"
	var engine: Play = _loaded(state)
	_expect(engine.submit("p1", F.intent(state, F.payload())).ok, "primaria primera copia")
	var after: Dictionary = engine.get_authority_snapshot()
	var second: Dictionary = F.payload("adicional", true, "c2")
	second.instance_id = second_id
	_reject(engine, F.intent(after, second, "second_extra_first"), "primaria ajena no abre adicional")
	second = F.payload("primaria", true, "c2")
	second.instance_id = second_id
	_expect(engine.submit("p1", F.intent(after, second, "second_primary")).ok, "primaria segunda copia con pago propio")
	after = engine.get_authority_snapshot()
	_expect(after.players[0].health == 36 and after.instances.c1.state.ability_uses == {Rules.MARK: 1} and after.instances[second_id].state.ability_uses == {Rules.MARK: 2}, "copias con marcas independientes")
	_reject(engine, F.intent(after, F.payload("adicional", true, "c2"), "shared_payment"), "fuente segunda copia no paga primera")
	_expect(_loaded(after).get_authority_snapshot() == after, "dos copias restaurables")
