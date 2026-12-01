extends SceneTree
const Play = preload("res://scripts/game/brazo_esconderse_play.gd")
const Rules = preload("res://scripts/game/brazo_esconderse_rules.gd")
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

func make(count: int = 3, owner: String = "p2", scenario: String = "normal", location: String = "mano", multiple: bool = false, target: String = "p2") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "BRAESC-01 descriptores fijados")
	check(e.prepare_match("braesc_test", count, owner, null if count == 2 else target, scenario, location, multiple).ok, "BRAESC-02 preparación cerrada")
	return e

func intent(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary = {}, actor: String = "p1") -> Dictionary:
	return e.submit(actor, intent(e, kind, payload))

func response(e: Play, use: bool) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"window_id": Rules.window_id(s), "ally_id": Rules.pending_ally(s), "instance_id": "esconderse", "use": use}

func react(e: Play, use: bool) -> Dictionary:
	return act(e, "reaccionar_esconderse", response(e, use), e.get_authority_snapshot().instances.esconderse.owner_id)

func reject(e: Play, request: Variant, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, request).ok, "BRAESC-03 rechazo previsto")
	check(e.export_authority_entry() == before, "BRAESC-03 rechazo conserva estado RNG revisión recibos y comandos")

func restored(e: Play) -> Play:
	var copy: Play = Play.new()
	var entry: Dictionary = e.export_authority_entry()
	check(copy.restore_match("braesc_test", Source.new(entry)).ok, "BRAESC-03 restauración reproducida")
	check(copy.export_authority_entry() == entry, "BRAESC-03 restauración exacta")
	for id: String in entry.snapshot.player_order:
		check(copy.get_view(id) == e.get_view(id), "BRAESC-03 vista restaurada idéntica")
	return copy

func test_ordinary() -> void:
	for count: int in [2, 3, 4]:
		for owner: String in ["p2", "p1" if count == 2 else "p3"]:
			for use: bool in [true, false]:
				var e: Play = restored(make(count, owner))
				check(act(e, "entrar_combate").ok, "BRAESC-01 entrar combate")
				reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
				var before: Dictionary = e.get_authority_snapshot()
				var attack: Dictionary = intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"})
				var attack_result: Dictionary = e.submit("p1", attack)
				check(attack_result.ok, "BRAESC-01 ataque de Defensa tres")
				var entry: Dictionary = e.export_authority_entry()
				check(e.submit("p1", attack) == attack_result and e.export_authority_entry() == entry, "BRAESC-03 ataque reenviado sin nuevo pago ni ventana")
				check(entry.snapshot.players[0].turn_resources.ataque == 4, "BRAESC-01 tres de combate pagados")
				check(entry.snapshot.authority.rng_seed == before.authority.rng_seed and entry.snapshot.authority.rng_state == before.authority.rng_state, "BRAESC-03 sin consumo de RNG")
				var eligible: bool = owner != "p1"
				if eligible:
					check("brazo_peltre" in entry.snapshot.zones.p2_juego.cards and entry.snapshot.zones.p2_descarte.cards.is_empty(), "BRAESC-01 aliado pendiente no trasladado")
					e = restored(e)
					var request: Dictionary = intent(e, "reaccionar_esconderse", response(e, use))
					var result: Dictionary = e.submit(owner, request)
					check(result.ok, "BRAESC-01 uso u omisión")
					entry = e.export_authority_entry()
					check(e.submit(owner, request) == result and e.export_authority_entry() == entry, "BRAESC-03 respuesta reenviada idempotente")
				var s: Dictionary = e.get_authority_snapshot()
				check(("brazo_peltre" in s.zones.p2_juego.cards) == (eligible and use), "BRAESC-01 uso conserva Brazo; omisión lo derrota")
				check(("esconderse" in s.zones[owner + "_descarte"].cards) == (eligible and use), "BRAESC-01 Esconderse se descarta al usar")
				check(s.players[0].turn_resources.ataque == 4 and s.turn.active_id == "p1" and s.turn.counters.is_empty(), "BRAESC-01 combate gastado y turno conservados")
				check(s.players[1].burned == {} and s.players[1].ability_uses == {} and s.instances.brazo_peltre.state.ability_uses == {}, "BRAESC-01 Defensor sin pagar ni activar peltre")
				e = restored(e)
				if eligible and use:
					reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
					check(Rules.Combat.protectors(e.get_authority_snapshot(), "p2") == ["brazo_peltre"], "BRAESC-02 Defensor salvado sigue protegiendo")
					check(act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok, "BRAESC-01 segundo ataque requiere nuevo pago")
					s = e.get_authority_snapshot()
					check(s.players[0].turn_resources.ataque == 1 and "brazo_peltre" in s.zones.p2_descarte.cards and s.turn.counters.is_empty(), "BRAESC-01 segundo pago y derrota sin Esconderse")
				else:
					reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
					check(act(e, "atacar_aliado", {"instance_id": "p2_aliado"}).ok, "BRAESC-02 sin Brazo termina protección")
				restored(e)

func test_multiple_and_limits() -> void:
	for count: int in [2, 3, 4]:
		for use: bool in [true, false]:
			var e: Play = make(count, "p2", "normal", "mano", true, "p1")
			check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and react(e, use).ok, "BRAESC-02 ataque explícito con dos Defensores y Target propio")
			reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
			reject(e, intent(e, "resolver_combate", {"damage": 4, "target_order": []}))
			check(Rules.Combat.protectors(e.get_authority_snapshot(), "p2").size() == (2 if use else 1), "BRAESC-02 protección conjunta conserva supervivientes")
			restored(e)
		for scenario: String in ["uno", "dos", "tres"]:
			var e: Play = make(count, "p2", scenario)
			check(act(e, "entrar_combate").ok, "BRAESC-02 reserva limitada")
			if scenario == "tres":
				check(act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and react(e, true).ok, "BRAESC-01 pago exacto y rescate")
				check(e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "BRAESC-01 no devolución al salvar")
			else:
				reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
			reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
			restored(e)
		var absent: Play = make(count, "p2", "normal", "descarte")
		check(act(absent, "entrar_combate").ok and act(absent, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and absent.get_authority_snapshot().turn.counters.is_empty(), "BRAESC-02 fuera de mano no reacciona")
		check("brazo_peltre" in absent.get_authority_snapshot().zones.p2_descarte.cards, "BRAESC-02 derrota inmediata sin reactor")

func test_privacy_and_rejections() -> void:
	for count: int in [2, 3, 4]:
		var owner: String = "p2" if count == 2 else "p3"
		var e: Play = make(count, owner)
		reject(e, intent(e, "reaccionar_esconderse", {}), owner)
		reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
		check(act(e, "entrar_combate").ok, "BRAESC-03 combate")
		for value: Variant in [null, 1, false, [], {}, "inexistente", "p1_aliado", "p2_aliado", "p2_oculta", "esconderse"]:
			reject(e, intent(e, "atacar_aliado", {"instance_id": value}))
		var views: Dictionary = {}
		for id: String in e.get_authority_snapshot().player_order:
			views[id] = e.get_view(id)
		check(act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok, "BRAESC-03 ventana privada")
		var payload: Dictionary = response(e, true)
		for id: String in e.get_authority_snapshot().player_order:
			var view: Dictionary = e.get_view(id)
			check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters"), "BRAESC-03 vista sin autoridad ni estado privado")
			check(view.zones[owner + "_mano"].has("cards") == (id == owner), "BRAESC-03 mano solo visible al titular")
			if id == owner:
				check(view.resolution.window_id == payload.window_id and view.resolution.ally_id == "brazo_peltre" and view.resolution.options == ["usar", "pasar"], "BRAESC-03 opciones solo para reactor")
			else:
				var old: Dictionary = views[id].duplicate(true)
				old.erase("revision")
				view.erase("revision")
				old.players[0].turn_resources.ataque -= 3
				check(view == old, "BRAESC-03 vista ajena sin pista del reactor ni su carta")
				reject(e, intent(e, "reaccionar_esconderse", payload), id)
		check(e.get_view("intruso").is_empty(), "BRAESC-03 intruso sin vista")
		reject(e, intent(e, "reaccionar_esconderse", payload), "intruso")
		for field: String in ["window_id", "ally_id", "instance_id", "use"]:
			for value: Variant in [null, 1, false, [], {}, "falso"]:
				if field == "use" and value is bool:
					continue
				var bad: Dictionary = payload.duplicate(true)
				bad[field] = value
				reject(e, intent(e, "reaccionar_esconderse", bad), owner)
		var extra: Dictionary = payload.duplicate(true)
		extra.resultado = "salvado"
		reject(e, intent(e, "reaccionar_esconderse", extra), owner)
		for kind: String in ["entrar_combate", "atacar_aliado", "resolver_combate", "ensayo_asesinar", "activar_brazo_peltre"]:
			reject(e, intent(e, kind, {"instance_id": "brazo_peltre"}))
		for field: String in ["match_id", "expected_revision", "action_id"]:
			var bad: Dictionary = intent(e, "reaccionar_esconderse", payload)
			bad[field] = 0 if field == "expected_revision" else ("inicio_falso" if field == "action_id" else "otra")
			reject(e, bad, owner)
		for value: Variant in [null, 1, false, [], {}, {"tipo": "reaccionar_esconderse"}]:
			reject(e, value, owner)
		e = restored(e)
		check(react(e, true).ok, "BRAESC-03 respuesta válida después de rechazos")
		reject(e, intent(e, "reaccionar_esconderse", payload), owner)

func test_restore_and_exhaustion() -> void:
	var e: Play = make(4, "p3")
	check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok, "BRAESC-03 ventana para restauración adversa")
	for field: String in ["profile_id", "match_id", "count", "owner", "target", "location", "scenario", "multiple"]:
		for value: Variant in [null, 1, false, [], {}, "otra"]:
			var entry: Dictionary = e.export_authority_entry()
			if field != "profile_id" and typeof(value) == typeof(entry.preparation[field]) and value == entry.preparation[field]:
				continue
			if field == "profile_id":
				entry.profile_id = value
			else:
				entry.preparation[field] = value
			var fresh: Play = Play.new()
			check(not fresh.restore_match("braesc_test", Source.new(entry)).ok and fresh.get_authority_snapshot().is_empty(), "BRAESC-03 fuente adulterada no instala estado")
	for field: String in ["be_ally", "be_window"]:
		var entry: Dictionary = e.export_authority_entry()
		entry.snapshot.turn.counters[field] += 1
		check(not Play.new().restore_match("braesc_test", Source.new(entry)).ok, "BRAESC-03 ventana forjada rechazada")
	var duplicate: Dictionary = e.export_authority_entry()
	duplicate.commands.append(duplicate.commands.back())
	check(not Play.new().restore_match("braesc_test", Source.new(duplicate)).ok, "BRAESC-03 replay con comando duplicado rechazado")
	check(not Play.new().load_authority_snapshot(e.get_authority_snapshot()).ok, "BRAESC-03 no instala snapshot de cliente")
	var exhausted: Play = make()
	check(act(exhausted, "entrar_combate").ok, "BRAESC-03 agotamiento de ventana")
	var state: Dictionary = exhausted.get_authority_snapshot()
	state.authority.next_id = Rules.R.MAX_INT
	check(exhausted._state.try_load(state).ok, "BRAESC-03 fixture interno de límite entero")
	reject(exhausted, intent(exhausted, "atacar_aliado", {"instance_id": "brazo_peltre"}))
	for args: Array in [[1, "p2", null, "normal", "mano", false], [5, "p2", "p2", "normal", "mano", false], [3, "p2", "p2", "varios_reactores", "mano", false], [3, "p2", "p2", "normal", "juego", false], [3, "intruso", "p2", "normal", "mano", false]]:
		var fresh: Play = Play.new()
		check(not fresh.prepare_match("fuera", args[0], args[1], args[2], args[3], args[4], args[5]).ok and fresh.get_authority_snapshot().is_empty(), "BRAESC-02 preparación fuera de alcance rechazada")

func _initialize() -> void:
	for path: String in ["res://data/brazo_peltre.json", "res://data/esconderse.json"]:
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(Catalog.new().validate(doc).ok, "BRAESC-01 catálogo borrador válido")
		check(FileAccess.get_sha256(doc.fuentes[0].ruta) == doc.fuentes[0].sha256, "BRAESC-01 fuente física trazada")
	test_ordinary()
	test_multiple_and_limits()
	test_privacy_and_rejections()
	test_restore_and_exhaustion()
	if failures == 0:
		print("E3_BRAZO_ESCONDERSE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
