extends SceneTree

const Profile = preload("res://tests/private_peek_decision_registry.gd")
const GameEngine = preload("res://scripts/game/game_engine.gd")
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_window_and_close()
	_test_eliminate()
	_test_empty()
	_test_restoration_and_rejection()
	_test_rollback()
	if _failures == 0:
		print("E3_PEEK_DECISION_OK: %d comprobaciones." % _checks)
	else:
		push_error("E3 decisi?n: %d fallos en %d comprobaciones." % [_failures, _checks])
	quit(0 if _failures == 0 else 1)


func _engine(state: Dictionary, profile: Profile) -> GameEngine:
	var engine: GameEngine = GameEngine.new(Profile.Fixtures.definitions(), Profile.CATALOG, {}, profile, {Profile.ACTION: Profile.start})
	var loaded: Dictionary = engine.load_authority_snapshot(state)
	_expect(loaded.ok, "Carga del perfil")
	return engine


func _intent(action: String, id: String, revision: int, payload: Dictionary = {}) -> Dictionary:
	return {"version_accion": 1, "match_id": "test_match", "tipo": action, "action_id": id,
		"expected_revision": revision, "payload": payload}


func _answer(state: Dictionary, options: Array = ["conservar"]) -> Dictionary:
	return {"resolution_id": state.resolution.resolution_id,
		"step_id": state.resolution.steps[state.resolution.cursor], "options": options}


func _test_window_and_close() -> void:
	var profile: Profile = Profile.new()
	var initial: Dictionary = profile.initial(["low", "top"])
	var engine: GameEngine = _engine(initial, profile)
	var open: Dictionary = engine.submit("p1", _intent(Profile.ACTION, "peek_open", 0))
	_expect(open.ok, "A abre la consulta")
	var paused: Dictionary = engine.get_authority_snapshot()
	var own: Dictionary = engine.get_view("p1")
	var other: Dictionary = engine.get_view("p2")
	_expect(paused.zones == initial.zones and paused.instances == initial.instances \
		and paused.authority.rng_state == initial.authority.rng_state, "Pausa sin movimiento ni RNG")
	_expect(own.resolution.observed_card.instance_id == "top" and own.resolution.options == ["conservar", "eliminar"] \
		and own.zones.p1_mazo.count == 2 and not own.zones.p1_mazo.has("cards"), "A ve solo la cima en la ventana")
	_expect(not other.resolution.has("observed_card") and not other.resolution.has("options") \
		and not other.zones.p1_mazo.has("cards"), "B no ve el mazo ni su cima")
	_expect(not str(paused.authority.receipts).contains("top") and not str(other).contains("top"), "Recibo y vista ajena sin identidad")
	var response: Dictionary = _intent("responder", "peek_confirm", paused.revision, _answer(paused))
	var done: Dictionary = engine.submit("p1", response)
	_expect(done.ok, "Confirmación válida")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.zones == paused.zones and after.instances == paused.instances \
		and after.authority.rng_state == paused.authority.rng_state and after.resolution == null, "Cierre sin mover cartas ni RNG")
	_expect(after.authority.completed_sequences.size() == 1 and after.authority.receipts.p1.has("peek_confirm") \
		and not engine.get_view("p1").has("observed_card") and engine.get_view("p1").resolution == null,
		"Cierre único y ficha retirada")
	_expect(engine.submit("p1", response) == done, "Reenvío devuelve recibo")
	_expect(not engine.submit("p1", _intent(Profile.ACTION, "peek_again", after.revision)).ok,
		"La misma ocurrencia no se reinicia")
	var closed_engine: GameEngine = _engine(after, profile)
	_expect(closed_engine.submit("p1", response) == done, "Reenvío tras restaurar el cierre")
	_expect(not closed_engine.submit("p1", _intent("responder", "new_response", after.revision, _answer(paused))).ok,
		"Nueva respuesta a ventana consumida")
	var alternate: Dictionary = profile.initial(["low", "top"], true)
	var second: GameEngine = _engine(alternate, profile)
	_expect(second.submit("p1", _intent(Profile.ACTION, "peek_open", 0)).ok, "Segunda cima privada")
	_expect(second.get_view("p2") == other and second.get_view("p1").resolution.observed_card.instance_id == "alternate_top",
		"Solo difiere la ficha del titular")
	_expect(second.get_authority_snapshot().authority.receipts == paused.authority.receipts,
		"Los recibos de apertura no revelan la cima")
	var paused_engine: GameEngine = _engine(paused, profile)
	var bad_a: Dictionary = paused_engine.submit("p2", _intent("responder", "bad_actor", paused.revision, _answer(paused)))
	var bad_b: Dictionary = second.submit("p2", _intent("responder", "bad_actor", paused.revision,
		_answer(second.get_authority_snapshot())))
	_expect(bad_a == bad_b, "Errores públicos independientes de la cima")
	_expect(second.submit("p1", response).ok and second.get_authority_snapshot().authority.receipts == after.authority.receipts,
		"Los recibos del cierre no revelan la cima")


func _test_eliminate() -> void:
	var profile: Profile = Profile.new()
	var initial: Dictionary = profile.initial(["low", "top"])
	var engine: GameEngine = _engine(initial, profile)
	_expect(engine.submit("p1", _intent(Profile.ACTION, "open_eliminate", 0)).ok, "Abre decisión de eliminación")
	var paused: Dictionary = engine.get_authority_snapshot()
	var other_before: Dictionary = engine.get_view("p2")
	_expect(not str(other_before).contains("top"), "La otra plaza no conoce la cima")
	var response: Dictionary = _intent("responder", "eliminate", paused.revision, _answer(paused, ["eliminar"]))
	_expect(engine.submit("p1", response).ok, "Elimina la cima")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.zones.p1_mazo.cards == ["low"] and after.zones.eliminadas.cards.back() == "top" \
		and after.instances == paused.instances and after.authority.rng_state == paused.authority.rng_state,
		"Traslado único sin consumir RNG")
	_expect(engine.get_view("p2").zones.eliminadas.cards.back().instance_id == "top" \
		and not engine.get_view("p2").zones.p1_mazo.has("cards"), "Solo la eliminada se hace pública")
	_expect(engine.submit("p1", response).ok and engine.get_authority_snapshot() == after,
		"Reenvío no duplica la eliminada")
	var restored: GameEngine = _engine(paused, profile)
	_expect(restored.submit("p1", response).ok and restored.get_authority_snapshot() == after,
		"Restauración confirma el mismo traslado")


func _test_empty() -> void:
	var profile: Profile = Profile.new()
	var state: Dictionary = profile.initial([])
	state.zones.p1_descarte.cards.append("c2")
	state.instances["c2"] = Profile.Fixtures.instance("c2", "test_action", "p1")
	var engine: GameEngine = _engine(state, profile)
	_expect(engine.submit("p1", _intent(Profile.ACTION, "empty_open", 0)).ok, "Mazo vacío cierra")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.resolution == null and after.zones == state.zones \
		and after.authority.rng_state == state.authority.rng_state, "Sin reciclado ni revelación")


func _test_restoration_and_rejection() -> void:
	var profile: Profile = Profile.new()
	var engine: GameEngine = _engine(profile.initial(["low_a", "low_b", "top"]), profile)
	_expect(engine.submit("p1", _intent(Profile.ACTION, "open", 0)).ok, "Pausa para restaurar")
	var paused: Dictionary = engine.get_authority_snapshot()
	var restored: GameEngine = _engine(paused, profile)
	_expect(restored.get_view("p1") == engine.get_view("p1"), "Ficha restaurada")
	for variant: String in ["top", "lower", "order", "offer"]:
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
			"offer":
				altered.resolution.pending.options = ["o00002"]
		_expect(not restored.load_authority_snapshot(altered).ok and restored.get_authority_snapshot() == paused,
			"Rechazo de snapshot alterado: " + variant)
	var answer: Dictionary = _answer(paused)
	for attempt: Dictionary in [
		{"actor": "p2", "intent": _intent("responder", "bad_actor", paused.revision, answer)},
		{"actor": "p1", "intent": _intent("responder", "bad_revision", paused.revision - 1, answer)},
		{"actor": "p1", "intent": _intent("responder", "bad_resolution", paused.revision,
			{"resolution_id": "resolution_other", "step_id": answer.step_id, "options": answer.options})},
		{"actor": "p1", "intent": _intent("responder", "bad_step", paused.revision,
			{"resolution_id": answer.resolution_id, "step_id": "other", "options": answer.options})},
		{"actor": "p1", "intent": _intent("responder", "both_tokens", paused.revision,
			_answer(paused, ["conservar", "eliminar"]))},
		{"actor": "p1", "intent": _intent("responder", "card_id", paused.revision, _answer(paused, ["top"]))},
		{"actor": "p1", "intent": _intent("responder", "bad_token", paused.revision, _answer(paused, ["otro"]))}]:
		_expect(not restored.submit(attempt.actor, attempt.intent).ok and restored.get_authority_snapshot() == paused,
			"Respuesta inválida conserva ventana")
	_expect(restored.submit("p1", _intent("responder", "good", paused.revision, answer)).ok, "Restauración permite cerrar")
	var single: GameEngine = _engine(profile.initial(["only"]), profile)
	_expect(single.submit("p1", _intent(Profile.ACTION, "single_open", 0)).ok \
		and single.get_view("p1").resolution.observed_card.instance_id == "only", "Mazo de una carta")


func _test_rollback() -> void:
	var profile: Profile = Profile.new(true)
	var engine: GameEngine = _engine(profile.initial(["low", "top"]), profile)
	_expect(engine.submit("p1", _intent(Profile.ACTION, "open", 0)).ok, "Pausa del programa fallido")
	var paused: Dictionary = engine.get_authority_snapshot()
	_expect(not engine.submit("p1", _intent("responder", "fail", paused.revision, _answer(paused, ["eliminar"]))).ok \
		and engine.get_authority_snapshot() == paused, "Fallo posterior revierte respuesta entera")


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(label)
