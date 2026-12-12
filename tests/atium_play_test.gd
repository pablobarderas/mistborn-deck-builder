extends SceneTree

const Core = preload("res://scripts/game/game_engine.gd")
const Rules = preload("res://scripts/game/atium_action_rules.gd")
const Base = preload("res://scripts/game/soldado_setup.gd")
const MAX = preload("res://scripts/game/sequence_registry.gd").MAX_INT
const LIMIT = preload("res://scripts/game/state_validator.gd").MAX_ITEMS
const CARDS := {
	"equilibrio": ["mercado_01_f03_izquierda", 4, 4],
	"conservar": ["mercado_02_f03_derecha", 5, 2],
	"ruina": ["mercado_08_f03_derecha", 1, 7],
}
var checks := 0
var failures := 0
var definitions := Base.definitions()


func _initialize() -> void:
	var cards := Rules.definitions()
	_expect(cards.size() == 3, "Tres borradores fijados")
	if cards.size() != 3:
		quit(1)
		return
	definitions.merge(cards)
	for id: String in CARDS:
		var card: Dictionary = cards[CARDS[id][0]]
		_expect(card.revision.estado == "borrador" and card.metales == ["atium"] and card.cantidad == 1, id)
		var effects: Array = card.habilidades[0].efectos
		_expect(effects[0].cantidad == CARDS[id][1] and effects[1].cantidad == CARDS[id][2], "Ganancias " + id)
	for size: int in [2, 3, 4]:
		for id: String in CARDS:
			_route(size, id, "a1")
			_route(size, id, "")
			for other: String in CARDS:
				if other != id:
					_route(size, id, other)
		_authority(size)
	_limits()
	_failures()
	if not failures:
		print("E3_ATIUM_PLAY_OK: %d comprobaciones." % checks)
	quit(1 if failures else 0)


func _fixture(size: int = 2) -> Dictionary:
	var s := Base.create("ensayo", size, "p1", null if size == 2 else "p2", true, "normal", Rules.PROFILE)
	s.zones.p1_mano.cards.erase("soldado")
	s.instances.erase("soldado")
	for id: String in CARDS:
		Base.add_card(s, id, CARDS[id][0], "p1", "mano")
	var p: Dictionary = s.players[0]
	p.turn_resources.mision = 3
	p.persistent.atium = 2
	for id: String in ["a1", "a2"]:
		p.metals.append({"token_id": id, "metal": "atium", "exhausted": false, "used_this_turn": false})
	return s


func _engine(s: Dictionary) -> Core:
	var engine := Core.new(definitions, Rules.PROFILE, {Rules.ACTION: Rules.activate})
	var result := engine.load_authority_snapshot(s)
	_expect(result.ok, "Carga " + str(result.get("errors", [])))
	return engine


func _intent(id: String, fuel: String, rev: int = 0) -> Dictionary:
	var source := {} if fuel.is_empty() else {"tipo": "carta" if fuel in CARDS else "ficha", "id": fuel}
	return {"version_accion": 1, "match_id": "ensayo", "action_id": "paso_%d" % rev,
		"expected_revision": rev, "tipo": Rules.ACTION,
		"payload": {"instance_id": id, "aplicar": not source.is_empty(), "origen": source}}


func _reject(engine: Core, request: Dictionary, actor: String = "p1") -> void:
	var before := engine.get_authority_snapshot()
	var view := engine.get_view("p2")
	var response := engine.submit(actor, request)
	_expect(not response.ok and engine.get_authority_snapshot() == before and view == engine.get_view("p2"),
			"Rechazo atómico " + str(request.payload))


func _route(size: int, id: String, fuel: String) -> void:
	var s := _fixture(size)
	if fuel in CARDS:
		s.players[0].burn_limit = 1
		s.players[0].metals[0].used_this_turn = true
		s.players[0].burned["peltre"] = 1
	var engine := _engine(s)
	if engine.get_authority_snapshot().is_empty():
		return
	_expect(not engine.get_view("p2").zones.p1_mano.has("cards") and id in str(engine.get_view("p1").zones.p1_mano.cards), "Privacidad")
	var request := _intent(id, fuel)
	var result := engine.submit("p1", request)
	_expect(result.ok, "Ruta " + id + "/" + fuel + str(result))
	if not result.ok:
		return
	var after := engine.get_authority_snapshot()
	var p: Dictionary = after.players[0]
	var expected: Dictionary = s.players[0].duplicate(true)
	if fuel != "":
		expected.turn_resources.mision += CARDS[id][1]
		expected.turn_resources.ataque += CARDS[id][2]
		expected.burned["atium"] = 1
	if fuel == "a1":
		expected.metals[2].used_this_turn = true
	_expect(p == expected and after.players.slice(1) == s.players.slice(1), "Reservas, ficha y saldo")
	var zones: Dictionary = s.zones.duplicate(true)
	for moved: String in ([id, fuel] if fuel in CARDS else [id]):
		zones.p1_mano.cards.erase(moved)
		zones.p1_juego.cards.append(moved)
		_expect(after.instances[moved].state.ability_uses == {Rules.MARK: 1}, "Cierre por instancia")
		_reject(engine, _intent(moved, "", 1))
	_expect(after.zones == zones and after.authority.rng_state == s.authority.rng_state and after.target_id == s.target_id, "Zonas y RNG")
	_expect(after.revision == 1 and after.authority.receipts.p1.size() == 1 and not engine.get_view("p2").has("authority"), "Recibo privado")
	_expect(engine.submit("p1", request) == result and after == engine.get_authority_snapshot(), "Reenvío")
	_reject(engine, _intent(id, "a2"))


func _authority(size: int) -> void:
	var s := _fixture(size)
	var engine := _engine(s)
	var request := _intent("ruina", "a1")
	_reject(engine, request, "p2")
	_reject(engine, _intent("ruina", "a1", 1))
	for change: String in ["fase", "eliminado", "pendiente", "perfil", "ajena", "usada", "fuera"]:
		var bad := s.duplicate(true)
		match change:
			"fase": bad.turn.phase = "limpieza"
			"eliminado": bad.players[0].eliminated = true
			"pendiente": bad.resolution = {}
			"perfil": bad.catalog_id = "otro"
			"ajena": bad.instances.ruina.owner_id = "p2"
			"usada": bad.instances.ruina.state.ability_uses[Rules.MARK] = 1
			"fuera": bad.zones.p1_mano.cards.erase("ruina")
		_direct_reject(bad, request.payload)


func _direct_reject(s: Dictionary, payload: Dictionary) -> void:
	var before := s.duplicate(true)
	_expect(Rules.activate(s, "p1", payload, null) != "" and s == before, "Guardia sin mutación")


func _failures() -> void:
	var s := _fixture()
	var engine := _engine(s)
	for fuel: String in ["ruina", "ausente", "p1_peltre_1", "p2_peltre_1"]:
		_reject(engine, _intent("ruina", fuel))
	for value: Variant in [null, 1, "true", [], {}]:
		var broken := _intent("ruina", "a1")
		broken.payload.aplicar = value
		_reject(engine, broken)
	for value: Variant in [null, {}, {"tipo": "ficha", "id": "a1", "extra": 1}, {"tipo": "otro", "id": "a1"}, {"tipo": "carta", "id": 8}]:
		var broken := _intent("ruina", "a1")
		broken.payload.origen = value
		_reject(engine, broken)
	for key: String in ["flaring", "cantidad", "metal", "objetivo"]:
		var extra := _intent("ruina", "a1")
		extra.payload[key] = true
		_reject(engine, extra)
	var wrong := _intent("ruina", "a1")
	wrong.payload.aplicar = false
	_reject(engine, wrong)
	for id: String in ["p1_oculta", "p2_oculta", "ausente"]:
		wrong = _intent("ruina", "conservar")
		wrong.payload.origen.id = id
		_reject(engine, wrong)
	for owner: String in ["p1", "p2"]:
		var other := _fixture()
		other.zones.p1_mano.cards.erase("conservar")
		other.instances.conservar.owner_id = owner
		other.zones[owner + ("_juego" if owner == "p1" else "_mano")].cards.append("conservar")
		_reject(_engine(other), _intent("ruina", "conservar"))
	var borrowed := _fixture()
	borrowed.players[1].metals.append({"token_id": "prestada", "metal": "atium", "exhausted": false, "used_this_turn": false})
	borrowed.players[1].persistent.atium = 1
	_reject(_engine(borrowed), _intent("ruina", "prestada"))
	for cap: int in [1, 2]:
		s = _fixture()
		s.players[0].burn_limit = cap
		engine = _engine(s)
		_expect(engine.submit("p1", _intent("ruina", "a1")).ok, "Primera ficha")
		_reject(engine, _intent("conservar", "a1", 1))
		if cap == 1:
			_reject(engine, _intent("conservar", "a2", 1))
		else:
			_expect(engine.submit("p1", _intent("conservar", "a2", 1)).ok, "Segunda ficha")
			_expect(engine.get_authority_snapshot().players[0].burned.atium == 2, "Dos quemas")
	s = _fixture()
	s.players[0].burn_limit = 1
	engine = _engine(s)
	_expect(engine.submit("p1", _intent("equilibrio", "ruina")).ok, "Pago con carta")
	_reject(engine, _intent("conservar", "ruina", 1))
	_expect(engine.submit("p1", _intent("conservar", "a1", 1)).ok, "Queda cupo")
	_expect(engine.get_authority_snapshot().players[0].burned.atium == 2, "Carta y ficha")


func _limits() -> void:
	for key: String in ["mision", "ataque", "atium"]:
		var s := _fixture()
		var counters: Dictionary = s.players[0].burned if key == "atium" else s.players[0].turn_resources
		counters[key] = MAX - (7 if key == "ataque" else 1)
		var engine := _engine(s)
		_expect(engine.submit("p1", _intent("ruina", "a1")).ok, "Máximo exacto " + key)
		counters[key] += 1
		_reject(_engine(s), _intent("ruina", "a1"))
		_reject(_engine(s), _intent("ruina", "conservar"))
	# El presupuesto global de nodos impide construir 10000 instancias completas.
	for fuel: String in ["a1", "conservar"]:
		var s := _fixture()
		var zone: Array = s.zones.p1_juego.cards
		zone.resize(LIMIT - (1 if fuel == "conservar" else 0))
		var payload: Dictionary = _intent("ruina", fuel).payload
		_direct_reject(s, payload)
		zone.pop_back()
		_expect(Rules.activate(s, "p1", payload, null) == "" and zone.size() == LIMIT, "Capacidad exacta")


func _expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(label)
