extends SceneTree

const EngineCore = preload("res://scripts/game/game_engine.gd")
const Rules = preload("res://scripts/game/rebelde_rules.gd")
const Base = preload("res://scripts/game/soldado_setup.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	var text := FileAccess.get_file_as_string("res://data/rebelde.json").replace("\r\n", "\n")
	_expect(text.sha256_text() == Rules.HASH, "Identidad de descriptor")
	for size: int in [2, 3, 4]:
		for burn_first: bool in [true, false]:
			_sequence(size, burn_first)
	_rejections()
	_bounds()
	if failures == 0:
		print("E3_REBELDE_OK: %d comprobaciones." % checks)
	quit(1 if failures else 0)


func _fixture(size: int = 2, in_hand: bool = false) -> Dictionary:
	var state := Base.create("ensayo", size, "p1", null if size == 2 else "p2", in_hand, "normal", Rules.PROFILE)
	var location: String = "p1_mano" if in_hand else "p1_juego"
	state.zones[location].cards.erase("soldado")
	state.instances.erase("soldado")
	Base.add_card(state, "rebelde", Rules.CARD, "p1", "mano" if in_hand else "juego")
	state.players[0].turn_resources.ataque = 0
	return state


func _engine(state: Dictionary) -> RefCounted:
	var definitions := Base.definitions()
	definitions.erase(Base.CARD)
	definitions[Rules.CARD] = {"id": Rules.CARD, "tipo": "aliado", "rasgos": {"escudos": 2}}
	var engine := EngineCore.new(definitions, Rules.PROFILE, {
		"activar_rebelde": Rules.activate, "entrada_ensayo": _enter, "cinc_ensayo": _burn})
	var loaded: Dictionary = engine.load_authority_snapshot(state)
	_expect(loaded.ok, "Carga de autoridad: " + str(loaded.get("errors", [])))
	return engine


# Estímulos de prueba. No se registran en ninguna partida del producto.
func _enter(state: Dictionary, _actor: String, _payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	state.zones.p1_mano.cards.erase("rebelde")
	state.zones.p1_juego.cards.append("rebelde")
	return ""


func _burn(state: Dictionary, _actor: String, _payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	state.players[0].burned["zinc"] = state.players[0].burned.get("zinc", 0) + 1
	return ""


func _intent(revision: int, id: String, kind: String = "activar_rebelde") -> Dictionary:
	return {"version_accion": 1, "match_id": "ensayo", "action_id": id, "expected_revision": revision,
		"tipo": kind, "payload": {"instance_id": "rebelde"} if kind == "activar_rebelde" else {}}


func _reject(engine: RefCounted, intent: Dictionary, actor: String = "p1") -> Dictionary:
	var before: Dictionary = engine.get_authority_snapshot()
	var response: Dictionary = engine.submit(actor, intent)
	_expect(not response.ok and engine.get_authority_snapshot() == before, "Rechazo atómico de " + intent.action_id)
	return response


func _sequence(size: int, burn_first: bool) -> void:
	var engine := _engine(_fixture(size, true))
	if engine.get_authority_snapshot().is_empty():
		return
	var own: Dictionary = engine.get_view("p1")
	var other: Dictionary = engine.get_view("p2")
	_expect("rebelde" in str(own.zones.p1_mano.cards) and not other.zones.p1_mano.has("cards")
			and other.zones.p1_mano.count == 2, "Mano propia visible y ajena oculta")
	var first := "cinc_ensayo" if burn_first else "entrada_ensayo"
	var second := "entrada_ensayo" if burn_first else "cinc_ensayo"
	_expect(engine.submit("p1", _intent(0, "primero", first)).ok, first)
	_reject(engine, _intent(1, "prematuro"))
	_expect(engine.submit("p1", _intent(1, "segundo", second)).ok, second)
	var before: Dictionary = engine.get_authority_snapshot()
	_expect(before.players[0].turn_resources.ataque == 0, "Opción sin cobro automático")
	_reject(engine, _intent(1, "obsoleta"))
	_reject(engine, _intent(2, "ajena"), "p2")
	var request := _intent(2, "normal")
	var accepted: Dictionary = engine.submit("p1", request)
	_expect(accepted.ok, "Activación tras ambas condiciones")
	var after: Dictionary = engine.get_authority_snapshot()
	_expect(after.players[0].turn_resources.ataque == 2 and after.players[0].burned == before.players[0].burned
			and after.players[0].metals == before.players[0].metals, "Dos de combate sin consumo")
	_expect(after.instances.rebelde.state.ability_uses.get(Rules.MARK) == 1 and after.revision == 3,
			"Marca de turno y revisión")
	_expect(after.players.slice(1) == before.players.slice(1) and after.target_id == before.target_id
			and after.zones == before.zones, "Sin daño, traslado ni cambio de Target")
	var visible: Dictionary = engine.get_view("p2")
	_expect("rebelde" in str(visible.zones.p1_juego.cards) and not visible.has("authority")
			and not visible.zones.p1_mano.has("cards"), "Aliado público sin recibos ni cartas privadas")
	var restored := _engine(after)
	_expect(restored.submit("p1", request) == accepted and restored.get_authority_snapshot() == after,
			"Reenvío después de restauración")
	_reject(restored, _intent(3, "normal", "cinc_ensayo"))
	_expect(restored.submit("p1", _intent(3, "otro", "cinc_ensayo")).ok, "Otro cinc registrado")
	_reject(restored, _intent(4, "duplicada"))
	# Estado de prueba del siguiente turno propio, sin simular limpieza ni turnos rivales.
	var later: Dictionary = restored.get_authority_snapshot()
	later.turn.number += size
	later.players[0].burned = {}
	later.players[0].turn_resources.ataque = 0
	var next := _engine(later)
	_reject(next, _intent(4, "sin_quema"))
	_expect(next.submit("p1", _intent(4, "nuevo_cinc", "cinc_ensayo")).ok
			and next.submit("p1", _intent(5, "nuevo_uso")).ok, "Nueva activación en otro turno propio")


func _rejections() -> void:
	var state := _fixture()
	state.players[1].burned["zinc"] = 1
	state.players[0].burned["acero"] = 1
	_reject(_engine(state), _intent(0, "otro_metal"))
	state.players[0].burned = {"zinc": 1}
	var engine := _engine(state)
	var expected: Dictionary = {}
	for id: String in ["p2_oculta", "p1_aliado", "inexistente"]:
		var request := _intent(0, "sondeo")
		request.payload.instance_id = id
		var response := _reject(engine, request)
		if expected.is_empty():
			expected = response
		_expect(response == expected, "No distingue cartas privadas")
	for field: String in ["cantidad", "objetivo", "burned"]:
		var request := _intent(0, "inyeccion")
		request.payload[field] = 2
		_reject(engine, request)
	for field: String in ["catalog_id", "mode", "lifecycle", "resolution", "phase", "eliminated", "zinc", "owner"]:
		var wrong := state.duplicate(true)
		match field:
			"catalog_id": wrong.catalog_id = "otro"
			"mode": wrong.mode = "cooperativo"
			"lifecycle": wrong.lifecycle = "terminada"
			"resolution": wrong.resolution = {}
			"phase": wrong.turn.phase = "combate"
			"eliminated": wrong.players[0].eliminated = true
			"zinc": wrong.players[0].burned["zinc"] = true
			"owner": wrong.instances.rebelde.owner_id = "p2"
		var before := wrong.duplicate(true)
		_expect(Rules.activate(wrong, "p1", {"instance_id": "rebelde"}, null) == "accion_ilegal"
				and wrong == before, "Guardia de " + field)
	for zone: String in ["p1_descarte", "eliminadas"]:
		var elsewhere := state.duplicate(true)
		elsewhere.zones.p1_juego.cards.erase("rebelde")
		elsewhere.zones[zone].cards.append("rebelde")
		_expect(Rules.activate(elsewhere, "p1", {"instance_id": "rebelde"}, null) == "accion_ilegal",
				"Fuera del juego: " + zone)


func _bounds() -> void:
	var state := _fixture()
	state.players[0].burned["zinc"] = 1
	state.players[0].turn_resources.ataque = Registry.MAX_INT - 1
	_reject(_engine(state), _intent(0, "exceso"))
	state.players[0].turn_resources.ataque = Registry.MAX_INT - 2
	var engine := _engine(state)
	_expect(engine.submit("p1", _intent(0, "exacto")).ok
			and engine.get_authority_snapshot().players[0].turn_resources.ataque == Registry.MAX_INT, "Tope exacto")


func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
