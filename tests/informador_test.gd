extends SceneTree

const Profile = preload("res://scripts/game/informador_profile.gd")
const Fixtures = preload("res://tests/informador_fixtures.gd")
const GameEngine = preload("res://scripts/game/game_engine.gd")
const CatalogValidator = preload("res://scripts/catalog/catalog_validator.gd")
var _checks: int = 0
var _failures: int = 0

class FailingProfile extends Profile:
	func _init(catalog: Dictionary, after_move: bool) -> void:
		super(catalog)
		_operations["peek" if after_move else "gain"].execute = _fail_after.bind(after_move)

	static func _fail_after(state: Dictionary, context: Dictionary, params: Dictionary, rng: RandomNumberGenerator, selected: Array, after_move: bool) -> bool:
		if after_move:
			Profile._confirm(state, context, params, rng, selected)
		else:
			Profile._gain(state, context, params, rng, selected)
		return false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_keep()
	_test_eliminate()
	_test_empty()
	_test_activation()
	_test_restoration()
	_test_rollback()
	if _failures == 0:
		print("E3_INFORMADOR_OK: %d comprobaciones." % _checks)
	else:
		push_error("E3 Informador: %d fallos en %d comprobaciones." % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _profile() -> Profile:
	var profile: Profile = Profile.new(Fixtures.catalog())
	_expect(profile.supported(), "Fuente y definición admitidas solo al perfil")
	return profile


func _engine(state: Dictionary, profile: Profile) -> GameEngine:
	var engine: GameEngine = GameEngine.new(Fixtures.definitions(profile), Profile.CATALOG, {}, profile, {Profile.ACTION: profile.start})
	_expect(engine.load_authority_snapshot(state).ok, "Carga del ensayo")
	return engine


func _intent(action: String, id: String, revision: int, payload: Dictionary = {}) -> Dictionary:
	return {"version_accion": 1, "match_id": "test_match", "tipo": action, "action_id": id,
		"expected_revision": revision, "payload": payload}


func _activate(id: String = "open", revision: int = 0, instance_id: String = "informador_1") -> Dictionary:
	return _intent(Profile.ACTION, id, revision, {"instance_id": instance_id})


func _answer(state: Dictionary, options: Array = ["conservar"]) -> Dictionary:
	return {"resolution_id": state.resolution.resolution_id,
		"step_id": state.resolution.steps[state.resolution.cursor], "options": options}


func _test_catalog() -> void:
	var catalog: Dictionary = Fixtures.catalog()
	var checked: Dictionary = CatalogValidator.new().validate(catalog)
	_expect(checked.ok and checked.cards.size() == 1 and checked.verified.is_empty(), "Borrador v5 válido y excluido de verificados")
	_expect(not CatalogValidator.new()._has_pending(catalog.cartas[0]), "El borrador modela misión y cima sin notas ejecutables")
	var profile: Profile = _profile()
	_expect(profile.definitions()[Profile.CARD].rasgos.escudos == 2, "Defensa cotejada")
	for variant: String in ["id", "cost", "defense", "metal", "source", "count", "effect", "verified"]:
		var altered: Dictionary = catalog.duplicate(true)
		match variant:
			"id": altered.cartas[0].id = "otra_carta"
			"cost": altered.cartas[0].coste_compra = 4
			"defense": altered.cartas[0].rasgos.escudos = 3
			"metal": altered.cartas[0].metales = ["cobre"]
			"source": altered.fuentes[0].sha256 = "0".repeat(64)
			"count": altered.cartas[0].cantidad = 2
			"effect": altered.cartas[0].habilidades[0].efectos[0].cantidad = 2
			"verified": altered.cartas[0].revision.estado = "verificada"
		_expect(not Profile.new(altered).supported(), "Rechaza descriptor o fuente distintos: " + variant)
	for field: String in ["reciclar", "visibilidad", "opciones", "destino_eliminar"]:
		var altered: Dictionary = catalog.duplicate(true)
		altered.cartas[0].habilidades[0].efectos[1][field] = null
		_expect(not Profile.new(altered).supported(), "Rechaza semántica distinta de cima: " + field)
	var reordered: Dictionary = catalog.duplicate(true)
	reordered.cartas[0].habilidades[0].efectos.reverse()
	_expect(not Profile.new(reordered).supported(), "El perfil exige misión antes de la consulta")
	var exposed: Dictionary = profile.definitions()
	exposed[Profile.CARD].coste_compra = 9
	_expect(profile.definitions()[Profile.CARD].coste_compra == 3, "API no expone definición mutable")
	profile._catalog.cartas[0].cantidad = 9
	_expect(not profile.supported(), "Mutación interna del catálogo invalida perfil")


func _test_keep() -> void:
	var profile: Profile = _profile()
	var initial: Dictionary = Fixtures.initial(profile)
	var engine: GameEngine = _engine(initial, profile)
	var activation: Dictionary = _activate()
	_expect(engine.submit("p1", activation).ok, "Aliado observa latón previamente quemado")
	var paused: Dictionary = engine.get_authority_snapshot()
	var own: Dictionary = engine.get_view("p1")
	var other: Dictionary = engine.get_view("p2")
	_expect(paused.players[0].turn_resources.mision == 1, "Misión se concede antes de consultar")
	_expect(paused.players[0].metals == initial.players[0].metals \
		and paused.players[0].burned == initial.players[0].burned \
		and paused.players[0].burn_limit == initial.players[0].burn_limit, "Activar no consume ni cambia metal")
	_expect(paused.zones == initial.zones and paused.authority.rng_state == initial.authority.rng_state, "Pausa sin movimiento ni RNG")
	_expect(own.resolution.observed_card.instance_id == "top" and own.resolution.options == ["conservar", "eliminar"] \
		and not own.zones.p1_mazo.has("cards"), "Titular ve solo la cima durante ventana")
	_expect(not other.resolution.has("observed_card") and not other.resolution.has("options") \
		and not other.zones.p1_mazo.has("cards") and not str(other).contains("top"), "Otra plaza no conoce cima ni decisión")
	_expect(not str(paused.authority.receipts).contains("top"), "Recibo no contiene cima")
	_expect(engine.submit("p1", activation).ok and engine.get_authority_snapshot() == paused, "Reenvío de activación no gana otra misión")
	var response: Dictionary = _intent("responder", "keep", paused.revision, _answer(paused))
	_expect(engine.submit("p1", response).ok, "Conservar cierra")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.zones == paused.zones and after.instances == paused.instances \
		and after.players == paused.players and after.resolution == null, "Conservar no mueve ni repite misión")
	_expect(after.authority.completed_sequences.size() == 1 and engine.get_view("p1").resolution == null, "Cierre único y revelación retirada")
	_expect(engine.submit("p1", response).ok and engine.get_authority_snapshot() == after, "Reenvío de respuesta estable")
	_expect(not engine.submit("p1", _activate("twice", after.revision)).ok and engine.get_authority_snapshot() == after, "Una activación por turno")
	var restored: GameEngine = _engine(after, profile)
	_expect(restored.submit("p1", response).ok and restored.get_authority_snapshot() == after, "Recibo conservado al restaurar cierre")
	var alternate: Dictionary = Fixtures.initial(profile, ["low", "different_top"])
	var second: GameEngine = _engine(alternate, profile)
	_expect(second.submit("p1", activation).ok, "Segunda cima abre")
	_expect(second.get_view("p2") == other and second.get_authority_snapshot().authority.receipts == paused.authority.receipts, "Vista ajena y recibos independientes de identidad privada")


func _test_eliminate() -> void:
	var profile: Profile = _profile()
	var initial: Dictionary = Fixtures.initial(profile)
	var engine: GameEngine = _engine(initial, profile)
	_expect(engine.submit("p1", _activate()).ok, "Abre eliminación")
	var paused: Dictionary = engine.get_authority_snapshot()
	var response: Dictionary = _intent("responder", "eliminate", paused.revision, _answer(paused, ["eliminar"]))
	_expect(engine.submit("p1", response).ok, "Elimina cima")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.zones.p1_mazo.cards == ["low"] and after.zones.eliminadas.cards == ["top"], "Mueve solo la instancia elegida entre dos del mismo diseño")
	_expect(after.instances == paused.instances and after.players == paused.players \
		and after.authority.rng_state == paused.authority.rng_state, "Eliminar conserva propiedad, misión y RNG")
	_expect(engine.get_view("p2").zones.eliminadas.cards[0].instance_id == "top" \
		and not engine.get_view("p2").zones.p1_mazo.has("cards"), "Solo eliminada pasa a vista pública")
	_expect(engine.submit("p1", response).ok and engine.get_authority_snapshot() == after, "No duplica eliminación")
	var restored: GameEngine = _engine(paused, profile)
	_expect(restored.submit("p1", response).ok and restored.get_authority_snapshot() == after, "Restauración mantiene traslado exacto")
	var single: GameEngine = _engine(Fixtures.initial(profile, ["only"]), profile)
	_expect(single.submit("p1", _activate()).ok and single.get_view("p1").resolution.observed_card.instance_id == "only", "Mazo de una carta")
	var single_paused: Dictionary = single.get_authority_snapshot()
	_expect(single.submit("p1", _intent("responder", "one", single_paused.revision, _answer(single_paused, ["eliminar"]))).ok \
		and single.get_authority_snapshot().zones.p1_mazo.cards.is_empty(), "Elimina última carta")


func _test_empty() -> void:
	var profile: Profile = _profile()
	var state: Dictionary = Fixtures.initial(profile, [])
	state.zones.p1_mano.cards.erase("c1")
	state.zones.p1_descarte.cards.append("c1")
	var engine: GameEngine = _engine(state, profile)
	_expect(engine.submit("p1", _activate()).ok, "Mazo vacío permite misión")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.resolution == null and after.zones == state.zones and after.players[0].turn_resources.mision == 1 \
		and after.authority.rng_state == state.authority.rng_state, "Vacío cierra sin reciclar descarte ni RNG")
	_expect(engine.get_view("p1").resolution == null and after.authority.completed_sequences.size() == 1, "Vacío consume oportunidad sin revelación")
	_expect(not engine.submit("p1", _activate("twice", after.revision)).ok, "Vacío no repite misión")


func _test_activation() -> void:
	var profile: Profile = _profile()
	for variant: String in ["no_laton", "atium_only", "hand", "other_owner", "overflow"]:
		var state: Dictionary = Fixtures.initial(profile)
		match variant:
			"no_laton": state.players[0].burned.erase("laton")
			"atium_only":
				state.players[0].burned.erase("laton")
				state.players[0].burned["atium"] = 1
			"hand":
				state.zones.p1_juego.cards.erase("informador_1")
				state.zones.p1_mano.cards.append("informador_1")
			"other_owner":
				state.zones.p1_juego.cards.erase("informador_1")
				state.zones.p2_juego.cards.append("informador_1")
				state.instances.informador_1.owner_id = "p2"
			"overflow": state.players[0].turn_resources.mision = Profile.MAX_INT
		var engine: GameEngine = _engine(state, profile)
		_expect(not engine.submit("p1", _activate()).ok and engine.get_authority_snapshot() == state, "Rechazo atómico: " + variant)
	var state: Dictionary = Fixtures.initial(profile)
	state.players[0].burned.laton = 2
	var engine: GameEngine = _engine(state, profile)
	_expect(engine.submit("p1", _activate()).ok and engine.get_authority_snapshot().players[0].turn_resources.mision == 1, "Varias quemas dan una sola misión")
	var fresh: GameEngine = _engine(Fixtures.initial(profile), profile)
	var original: Dictionary = fresh.get_authority_snapshot()
	for attempt: Dictionary in [
		{"actor": "p2", "intent": _activate()},
		{"actor": "p1", "intent": _activate("unknown", 0, "c1")},
		{"actor": "p1", "intent": _intent(Profile.ACTION, "quantity", 0, {"instance_id": "informador_1", "cantidad": 10})},
		{"actor": "p1", "intent": _intent(Profile.ACTION, "missing", 0)},
		{"actor": "p1", "intent": _activate("future", 1)}]:
		_expect(not fresh.submit(attempt.actor, attempt.intent).ok and fresh.get_authority_snapshot() == original, "Entrada inválida intacta")


func _test_restoration() -> void:
	var profile: Profile = _profile()
	var engine: GameEngine = _engine(Fixtures.initial(profile, ["low_a", "low_b", "top"]), profile)
	_expect(engine.submit("p1", _activate()).ok, "Abre para restauración")
	var paused: Dictionary = engine.get_authority_snapshot()
	var restored: GameEngine = _engine(paused, profile)
	_expect(restored.get_view("p1") == engine.get_view("p1"), "Restaura identidad privada y opciones")
	for variant: String in ["top", "lower", "order", "offer", "mission", "mark", "source", "metal"]:
		var altered: Dictionary = paused.duplicate(true)
		match variant:
			"top":
				altered.zones.p1_mazo.cards[-1] = "c1"
				altered.zones.p1_mano.cards[0] = "top"
			"lower":
				altered.zones.p1_mazo.cards[0] = "c1"
				altered.zones.p1_mano.cards[0] = "low_a"
			"order":
				altered.zones.p1_mazo.cards[0] = "low_b"
				altered.zones.p1_mazo.cards[1] = "low_a"
			"offer": altered.resolution.pending.options = ["otro"]
			"mission": altered.players[0].turn_resources.mision += 1
			"mark": altered.instances.informador_1.state.ability_uses.clear()
			"source": altered.resolution.source_id = "c1"
			"metal": altered.players[0].burned.erase("laton")
		_expect(not restored.load_authority_snapshot(altered).ok and restored.get_authority_snapshot() == paused, "Snapshot alterado rechazado: " + variant)
	for attempt: Dictionary in [
		{"actor": "p2", "intent": _intent("responder", "wrong_owner", paused.revision, _answer(paused))},
		{"actor": "p1", "intent": _intent("responder", "old", 0, _answer(paused))},
		{"actor": "p1", "intent": _intent("responder", "both", paused.revision, _answer(paused, ["conservar", "eliminar"]))},
		{"actor": "p1", "intent": _intent("responder", "card", paused.revision, _answer(paused, ["top"]))},
		{"actor": "p1", "intent": _intent("responder", "empty", paused.revision, _answer(paused, []))},
		{"actor": "p1", "intent": _activate("reenter", paused.revision)}]:
		_expect(not restored.submit(attempt.actor, attempt.intent).ok and restored.get_authority_snapshot() == paused, "Respuesta inválida conserva ventana")
	_expect(restored.submit("p1", _intent("responder", "valid", paused.revision, _answer(paused))).ok, "Restaura y cierra")


func _test_rollback() -> void:
	var profile: Profile = FailingProfile.new(Fixtures.catalog(), false)
	var initial: Dictionary = Fixtures.initial(profile)
	var engine: GameEngine = _engine(initial, profile)
	_expect(not engine.submit("p1", _activate()).ok and engine.get_authority_snapshot() == initial, "Fallo tras ganar revierte misión y marca")
	profile = FailingProfile.new(Fixtures.catalog(), true)
	engine = _engine(Fixtures.initial(profile), profile)
	_expect(engine.submit("p1", _activate()).ok, "Abre programa con fallo posterior")
	var paused: Dictionary = engine.get_authority_snapshot()
	_expect(not engine.submit("p1", _intent("responder", "fail", paused.revision, _answer(paused, ["eliminar"]))).ok \
		and engine.get_authority_snapshot() == paused, "Fallo tras eliminar revierte respuesta sin repetir misión")


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(label)
