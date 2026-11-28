extends SceneTree

const TrialEngine = preload("res://tests/set_aside_engine.gd")
const BaseEngine = preload("res://scripts/game/game_engine.gd")
const Profile = TrialEngine.Profile
const ACTOR: String = Profile.OWNER
const OPPONENT: String = "p2"
const PAUSE: int = 1
const RESERVED: int = 2
const FIRST_HANDOFF: int = 5
const SECOND_HANDOFF: int = 9
const DUE: int = 10
const RETURNED: int = 11
var _states: Array[Dictionary] = []
var _moves: Array[Dictionary] = []
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_record_run()
	if _states.size() == RETURNED + 1:
		_test_restoration_and_privacy()
		_test_rejections()
		_test_invalid_loads()
		_test_rollback()
	_test_hand_sizes()
	if _failures == 0:
		print("E3_SET_ASIDE_OK: %d comprobaciones." % _checks)
	else:
		push_error("E3 apartar: %d fallos en %d comprobaciones." % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _record_run() -> void:
	var profile: Profile = Profile.new()
	var initial: Dictionary = profile.initial()
	var engine: TrialEngine = _engine(initial, profile)
	_states.append(initial)
	if not _record(engine, ACTOR, TrialEngine.RESERVE_ACTION, "reserve"):
		return
	var paused: Dictionary = _states[PAUSE]
	var owner: Dictionary = engine.get_view(ACTOR)
	var observer: Dictionary = engine.get_view(OPPONENT)
	_expect(paused.zones == initial.zones and paused.authority.rng_state == initial.authority.rng_state
		and paused.resolution.context.hand_binding == "hand_" + JSON.stringify(initial.zones.p1_mano.cards).sha256_text(),
		"La pausa vincula el orden y conserva zonas y RNG")
	_expect(owner.resolution.options == ["o00001", "o00002"] and owner.resolution.min == 1 and owner.resolution.max == 1
		and not observer.resolution.has("options") and not observer.zones.p1_mano.has("cards"), "La oferta por copia es privada")
	if not _record(engine, ACTOR, "responder", "pick", _answer(paused, ["o00002"])):
		return
	var reserved: Dictionary = _states[RESERVED]
	var expected_zones: Dictionary = initial.zones.duplicate(true)
	expected_zones.p1_mano.cards = ["card_1"]
	expected_zones.p1_apartadas.cards = ["card_2"]
	_expect(reserved.zones == expected_zones and reserved.instances == initial.instances and reserved.players == initial.players
		and reserved.turn == initial.turn and reserved.resolution == null and reserved.authority.rng_state == paused.authority.rng_state,
		"La reserva modifica solo las dos listas y conserva identidad, propietario y RNG")
	_expect(_closed(reserved, Profile.RESERVE, Profile.RESERVE_OCCURRENCE, 1, RESERVED)
		and reserved.authority.receipts.p1.pick.revision_aplicada == RESERVED, "Reserva y recibo confirman juntos")
	for turn: int in [1, 2]:
		var actor: String = ACTOR if turn == 1 else OPPONENT
		var next: String = OPPONENT if turn == 1 else ACTOR
		if not _record(engine, actor, TrialEngine.ADVANCE_ACTION, "combat_%d" % turn) \
			or not _record(engine, actor, TrialEngine.ADVANCE_ACTION, "clean_%d" % turn) \
			or not _record(engine, actor, TrialEngine.CLEANUP_ACTION, "limpieza_%d" % turn, {}, true):
			return
		_expect(_states.back().turn == {"number": turn + 1, "active_id": next, "phase": "inicio", "counters": {}}
			and _states.back().zones.p1_apartadas.cards == ["card_2"], "Limpieza real pasa el turno y conserva la reserva")
		if not _record(engine, next, TrialEngine.START_TURN_ACTION, "inicio_%d" % (turn + 1), {}, true):
			return
		_expect(_states.back().players[turn % 2].training == initial.players[turn % 2].training + 1
			and _states.back().turn.phase == "libre", "Inicio real avanza el entrenamiento")
	var due: Dictionary = _states[DUE]
	var hand: Array = due.zones.p1_mano.cards
	_expect(hand.size() == 2 and "card_1" in hand and "c2" in hand
		and due.zones.p1_apartadas.cards == ["card_2"] and due.instances == initial.instances,
		"Los robos y limpiezas dejan la reservada fuera de la circulación")
	if not _record(engine, ACTOR, TrialEngine.RETURN_ACTION, TrialEngine.RETURN_PREFIX + "first", {}, true):
		return
	var after: Dictionary = _states[RETURNED]
	expected_zones = due.zones.duplicate(true)
	expected_zones.p1_apartadas.cards.clear()
	expected_zones.p1_mano.cards.append("card_2")
	_expect(after.zones == expected_zones and after.instances == due.instances and after.players == due.players
		and after.turn == due.turn and after.authority.rng_state == due.authority.rng_state and after.resolution == null,
		"La restitución añade al final sin alterar instancia ni RNG")
	_expect(_closed(after, Profile.RESERVE, Profile.RESERVE_OCCURRENCE, 1, RESERVED)
		and _closed(after, Profile.RETURN, Profile.RETURN_OCCURRENCE, 3, RETURNED)
		and after.authority.receipts.p1[TrialEngine.RETURN_PREFIX + "first"].revision_aplicada == RETURNED,
		"La restitución conserva el cierre previo y confirma un segundo cierre y recibo")


func _test_restoration_and_privacy() -> void:
	var profile: Profile = Profile.new()
	var final_engine: TrialEngine = _engine(_states[RETURNED], profile)
	for boundary: int in range(_states.size()):
		var restored: TrialEngine = _engine(bytes_to_var(var_to_bytes(_states[boundary])), profile)
		for index: int in range(boundary, _moves.size()):
			var record: Dictionary = _moves[index]
			_expect(_send(restored, record) == record.receipt and restored.get_authority_snapshot() == _states[index + 1],
				"El sufijo reproduce snapshot y recibo desde la frontera %d" % boundary)
		for actor: String in [ACTOR, OPPONENT]:
			_expect(restored.get_view(actor) == final_engine.get_view(actor),
				"Vista final reproducible tras restaurar")
	var continuous: TrialEngine = _engine(_states[0], profile)
	var alternate: TrialEngine = _engine(profile.initial(2, true), profile)
	for index: int in _states.size():
		if index > 0:
			_expect(_send(continuous, _moves[index - 1]).ok and _send(alternate, _moves[index - 1]).ok, "Ambos recorridos avanzan")
		var observer: Dictionary = continuous.get_view(OPPONENT)
		var owner: Dictionary = continuous.get_view(ACTOR)
		var occupied: int = 1 if index >= RESERVED and index <= DUE else 0
		_expect(observer == alternate.get_view(OPPONENT) and not observer.zones.p1_mano.has("cards")
			and observer.zones.p1_apartadas == {"kind": Profile.KIND, "holder_id": ACTOR, "count": occupied}
			and owner.zones.p1_apartadas == observer.zones.p1_apartadas, "La reserva y el retorno solo exponen su recuento")
		if index == RETURNED:
			var visible_card: Dictionary = owner.zones.p1_mano.cards.back()
			_expect(visible_card == {"instance_id": "card_2", "definition_id": "test_action", "owner_id": ACTOR},
				"El titular recibe la instancia restituida en su mano")


func _test_rejections() -> void:
	var profile: Profile = Profile.new()
	var paused: Dictionary = _states[PAUSE]
	var engine: TrialEngine = _engine(paused, profile)
	var response: Dictionary = _moves[PAUSE].intent
	_reject(engine, OPPONENT, response, "eleccion_invalida")
	for selected: Array in [[], ["o00001", "o00002"], ["o00001", "o00001"], ["o00003"], ["card_2"]]:
		_reject(engine, ACTOR, _intent(paused, "bad", "responder", _answer(paused, selected)), "eleccion_invalida")
	for key: String in ["resolution_id", "step_id"]:
		var changed: Dictionary = response.duplicate(true)
		changed.payload[key] = "unrelated"
		_reject(engine, ACTOR, changed, "eleccion_invalida")
	var changed: Dictionary = response.duplicate(true)
	changed.expected_revision = 0
	_reject(engine, ACTOR, changed, "revision_obsoleta")
	for boundary: int in [0, RESERVED, FIRST_HANDOFF, SECOND_HANDOFF]:
		var state: Dictionary = _states[boundary]
		_reject(_engine(state, profile), state.turn.active_id, _return_intent(state), "accion_ilegal", true)
	var reserved: Dictionary = _states[RESERVED]
	_reject(_engine(reserved, profile), ACTOR, _intent(reserved, "another_reserve", TrialEngine.RESERVE_ACTION), "accion_ilegal")
	var due: Dictionary = _states[DUE]
	engine = _engine(due, profile)
	_reject(engine, ACTOR, _return_intent(due), "accion_no_soportada")
	_reject(engine, OPPONENT, _return_intent(due), "accion_ilegal", true)
	_reject(engine, ACTOR, _return_intent(due, {"instance_id": "card_2"}), "formato_invalido", true)
	_reject(engine, ACTOR, _intent(due, "ordinary", TrialEngine.ADVANCE_ACTION), "accion_ilegal")
	var without: Dictionary = due.duplicate(true)
	without.zones.p1_mano.cards.append(without.zones.p1_apartadas.cards.pop_back())
	without.authority.completed_sequences.clear()
	_reject(_engine(without, profile), ACTOR, _return_intent(without), "accion_ilegal", true)
	_expect_replay(engine, _moves[0])
	_expect_replay(engine, _moves[PAUSE])
	var after: Dictionary = _states[RETURNED]
	engine = _engine(after, profile)
	_expect_replay(engine, _moves[PAUSE])
	_expect_replay(engine, _moves[DUE])
	_reject(engine, ACTOR, _return_intent(after), "accion_ilegal", true)
	_expect(engine.submit(ACTOR, _intent(after, "ordinary", TrialEngine.ADVANCE_ACTION)).ok, "El juego de ensayo continúa tras devolver")


func _test_invalid_loads() -> void:
	var profile: Profile = Profile.new()
	var paused: Dictionary = _states[PAUSE]
	var reserved: Dictionary = _states[RESERVED]
	var engine: TrialEngine = _engine(reserved, profile)
	var altered: Dictionary = paused.duplicate(true)
	altered.zones.p1_mano.cards.reverse()
	_reject_load(engine, altered)
	altered = paused.duplicate(true)
	altered.resolution.pending.options.reverse()
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.zones.p1_mano.cards.append("card_2")
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.instances.card_2.owner_id = OPPONENT
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.zones.p2_apartadas.cards.append(altered.zones.p1_apartadas.cards.pop_back())
	altered.instances.card_2.owner_id = OPPONENT
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.authority.completed_sequences.clear()
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.zones.p1_mano.cards.append(altered.zones.p1_apartadas.cards.pop_back())
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.zones.erase("p2_apartadas")
	_reject_load(engine, altered)
	altered = reserved.duplicate(true)
	altered.version_esquema = 8
	_reject_load(engine, altered)
	var normal: Dictionary = Profile.Fixtures.snapshot()
	_reject_load(engine, normal)
	var baseline: BaseEngine = BaseEngine.new(Profile.Fixtures.definitions(), Profile.CATALOG)
	_expect(not baseline.load_authority_snapshot(reserved).ok, "El registro ordinario rechaza el snapshot del ensayo")
	altered = reserved.duplicate(true)
	altered.version_esquema = normal.version_esquema
	altered.version_motor = normal.version_motor
	altered.authority.completed_sequences.clear()
	_expect(not baseline.load_authority_snapshot(altered).ok, "El perfil ordinario rechaza el tipo adicional incluso con su versión")
	_reject_load(engine, Profile.new(Profile.RETURN).initial())


func _test_rollback() -> void:
	var profile: Profile = Profile.new(Profile.RESERVE)
	var state: Dictionary = profile.initial()
	var engine: TrialEngine = _engine(state, profile)
	if not engine.submit(ACTOR, _intent(state, "reserve", TrialEngine.RESERVE_ACTION)).ok:
		_expect(false, "La variante de fallo abre la elección")
		return
	var paused: Dictionary = engine.get_authority_snapshot()
	_reject(engine, ACTOR, _intent(paused, "pick", "responder", _answer(paused, ["o00002"])), "accion_ilegal")
	profile = Profile.new(Profile.RETURN)
	state = _states[DUE].duplicate(true)
	state.version_motor = profile.engine_version
	engine = _engine(state, profile)
	_reject(engine, ACTOR, _return_intent(state), "accion_ilegal", true)


func _test_hand_sizes() -> void:
	var profile: Profile = Profile.new()
	for amount: int in [0, 1, 16, 17]:
		var state: Dictionary = profile.initial(amount)
		var engine: TrialEngine = _engine(state, profile)
		var start: Dictionary = _intent(state, "reserve", TrialEngine.RESERVE_ACTION)
		if amount == 0 or amount == 17:
			_reject(engine, ACTOR, start, "accion_ilegal")
			continue
		if not engine.submit(ACTOR, start).ok:
			_expect(false, "Se ofrece elección para %d cartas" % amount)
			continue
		var paused: Dictionary = engine.get_authority_snapshot()
		var view: Dictionary = engine.get_view(ACTOR)
		_expect(view.resolution.options.size() == amount and view.resolution.min == 1 and view.resolution.max == 1,
			"Los límites de mano cumplen la cardinalidad obligatoria")
		var take: Dictionary = _intent(paused, "pick", "responder", _answer(paused, [view.resolution.options.back()]))
		_expect(engine.submit(ACTOR, take).ok and engine.get_authority_snapshot().zones.p1_apartadas.cards == ["card_%d" % amount],
			"Puede seleccionarse la última instancia ofertada")


func _engine(state: Dictionary, profile: Profile) -> TrialEngine:
	var engine: TrialEngine = TrialEngine.new(profile)
	var loaded: Dictionary = engine.load_authority_snapshot(state)
	_expect(loaded.ok, "Carga de fixture: %s" % [loaded.errors])
	return engine


func _record(engine: TrialEngine, actor: String, type: String, id: String, payload: Dictionary = {}, internal: bool = false) -> bool:
	var record: Dictionary = {"actor": actor, "intent": _intent(_states.back(), id, type, payload), "internal": internal}
	var receipt: Dictionary = _send(engine, record)
	_expect(receipt.ok and receipt.get("revision_aplicada") == _states.size(), "Confirma %s: %s" % [id, receipt])
	if not receipt.ok:
		return false
	record["receipt"] = receipt
	_moves.append(record)
	_states.append(engine.get_authority_snapshot())
	return true


func _send(engine: TrialEngine, record: Dictionary) -> Dictionary:
	return engine.submit_internal(record.actor, record.intent) if record.internal else engine.submit(record.actor, record.intent)


func _closed(state: Dictionary, program: String, occurrence: String, turn: int, revision: int) -> bool:
	return {"program_id": program, "occurrence_id": occurrence, "owner_id": ACTOR,
		"turn_number": turn, "revision_aplicada": revision} in state.authority.completed_sequences.values()


func _intent(state: Dictionary, id: String, type: String, payload: Dictionary = {}) -> Dictionary:
	return {"version_accion": 1, "match_id": state.match_id, "action_id": id, "expected_revision": state.revision,
		"tipo": type, "payload": payload}


func _answer(state: Dictionary, tokens: Array) -> Dictionary:
	return {"resolution_id": state.resolution.resolution_id, "step_id": "choose", "options": tokens}


func _return_intent(state: Dictionary, payload: Dictionary = {}) -> Dictionary:
	return _intent(state, TrialEngine.RETURN_PREFIX + "new", TrialEngine.RETURN_ACTION, payload)


func _reject(engine: TrialEngine, actor: String, intent: Dictionary, code: String, internal: bool = false) -> void:
	var current: Dictionary = engine.get_authority_snapshot()
	var result: Dictionary = _send(engine, {"actor": actor, "intent": intent, "internal": internal})
	_expect(result == {"ok": false, "codigo": code, "revision": current.revision}
		and engine.get_authority_snapshot() == current, "Rechazo %s de %s: %s" % [code, intent.action_id, result])


func _reject_load(engine: TrialEngine, document: Dictionary) -> void:
	var current: Dictionary = engine.get_authority_snapshot()
	var original: Dictionary = document.duplicate(true)
	_expect(not engine.load_authority_snapshot(document).ok and engine.get_authority_snapshot() == current and document == original,
		"Una carga inválida conserva el snapshot válido")


func _expect_replay(engine: TrialEngine, record: Dictionary) -> void:
	var before: Dictionary = engine.get_authority_snapshot()
	var receipt: Dictionary = _send(engine, record)
	_expect(receipt.ok and receipt.get("revision_aplicada") == record.receipt.revision_aplicada
		and engine.get_authority_snapshot() == before, "El reenvío conserva el recibo y el snapshot")


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
