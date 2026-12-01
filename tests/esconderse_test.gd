extends SceneTree
const Play = preload("res://scripts/game/esconderse_play.gd")
const Rules = preload("res://scripts/game/esconderse_rules.gd")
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

func make(count: int = 3, owner: String = "p2", scenario: String = "normal", location: String = "mano") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "ESC-01 descriptor fijado y fuente válida")
	check(e.prepare_match("esc_test", count, owner, null if count == 2 else "p2", scenario, location).ok, "ESC-02 preparación cerrada")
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
	check(not e.submit(actor, request).ok, "ESC-03 rechazo previsto")
	check(e.export_authority_entry() == before, "ESC-03 rechazo atómico estado RNG recibos comandos")

func restored(e: Play) -> Play:
	var copy: Play = Play.new()
	var entry: Dictionary = e.export_authority_entry()
	check(copy.restore_match("esc_test", Source.new(entry)).ok, "ESC-03 restauración por reproducción")
	check(copy.export_authority_entry() == entry, "ESC-03 restauración exacta")
	return copy

func test_ordinary() -> void:
	for count: int in [2, 3, 4]:
		for owner: String in ["p2", "p1" if count == 2 else "p3"]:
			for use: bool in [true, false]:
				var e: Play = make(count, owner)
				check(act(e, "entrar_combate").ok, "ESC-02 entrar combate")
				check(act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "ESC-02 ataque válido")
				var eligible: bool = owner != "p1"
				check(e.get_authority_snapshot().players[0].turn_resources.ataque == 5, "ESC-02 coste reservado")
				if eligible:
					e = restored(e)
					check("soldado" in e.get_authority_snapshot().zones.p2_juego.cards, "ESC-02 aliado pendiente sigue en juego")
					var request: Dictionary = intent(e, "reaccionar_esconderse", response(e, use))
					var result: Dictionary = e.submit(owner, request)
					check(result.ok, "ESC-02 uso u omisión")
					var entry: Dictionary = e.export_authority_entry()
					check(e.submit(owner, request) == result and e.export_authority_entry() == entry, "ESC-03 reenvío idempotente")
				var s: Dictionary = e.get_authority_snapshot()
				check(("soldado" in s.zones.p2_juego.cards) == (eligible and use), "ESC-02 solo uso salva al aliado propio o rival")
				check(s.players[0].turn_resources.ataque == 5 and s.turn.active_id == "p1", "ESC-02 sin devolver combate ni cambiar turno")
				check(("esconderse" in s.zones[owner + "_descarte"].cards) == (eligible and use), "ESC-02 descarte solo al usar")
				check(s.players[1].burned == {} and s.players[1].ability_uses == {} and not s.players[1].metals[0].used_this_turn, "ESC-02 sin quemar metal ni habilidad")
				e = restored(e)
				if eligible and use:
					check(act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "REG-051 segundo ataque al aliado salvado")
					s = e.get_authority_snapshot()
					check("soldado" in s.zones.p2_descarte.cards and s.players[0].turn_resources.ataque == 3, "REG-051 segundo coste y derrota definitiva")
				else:
					reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))

func test_defenders_direct() -> void:
	for kind: String in ["atacar_aliado", "ensayo_asesinar", "ensayo_lanzamonedas"]:
		var e: Play = make(4, "p3", "defensores")
		if kind == "atacar_aliado":
			check(act(e, "entrar_combate").ok, "ESC-02 combate con dos Defensores")
		reject(e, intent(e, kind, {"instance_id": "p2_aliado"}))
		check(act(e, kind, {"instance_id": "soldado"}).ok and react(e, true).ok, "ESC-02 salvar Defensor con otro presente")
		check(Rules.Combat.protectors(e.get_authority_snapshot(), "p2").size() == 2, "REG-038 protección conjunta conservada")
		reject(e, intent(e, kind, {"instance_id": "p2_aliado"}))
		check(act(e, kind, {"instance_id": "soldado"}).ok and act(e, kind, {"instance_id": "defensor_ficticio"}).ok, "ESC-02 derrotas posteriores independientes")
		var expected: int = 7 if kind != "atacar_aliado" else 0
		check(e.get_authority_snapshot().players[0].turn_resources.ataque == expected, "ESC-02 derrota directa no consume combate")
		e = restored(e)
	for kind: String in ["ensayo_asesinar", "ensayo_lanzamonedas"]:
		var e: Play = make(2, "p2", "sin_combate")
		check(act(e, kind, {"instance_id": "soldado"}).ok and react(e, false).ok, "DEC-054 omitir reacción directa sin combate")
		check("soldado" in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == 0, "DEC-054 derrota directa y reserva cero")

func test_voragine() -> void:
	for count: int in [2, 3, 4]:
		for save_first: bool in [true, false]:
			var e: Play = make(count)
			check(act(e, "ensayo_voragine").ok, "DEC-054 disparador Vorágine")
			check(Rules.pending_ally(e.get_authority_snapshot()) == "p2_aliado", "ESC-02 orden técnico determinista")
			check(e.get_authority_snapshot().zones.mercado.cards.size() == 2, "ESC-02 Mercado pendiente durante ventana")
			e = restored(e)
			var saved: String = "p2_aliado"
			if not save_first:
				check(react(e, false).ok, "DEC-054 pasar primer aliado")
				saved = Rules.pending_ally(e.get_authority_snapshot())
				e = restored(e)
			check(react(e, true).ok, "DEC-054 salvar un aliado en Vorágine")
			var s: Dictionary = e.get_authority_snapshot()
			for id: String in Rules.allies(s):
				var owner: String = s.instances[id].owner_id
				check((id in s.zones[owner + "_juego"].cards) == (owner == "p1" or id == saved), "DEC-054 solo aliado salvado y aliados activos sobreviven")
			check(s.zones.mercado.cards.is_empty() and s.zones.eliminadas.cards == ["mercado_a", "mercado_b"], "DEC-054 efecto continúa eliminando Mercado")
			check(s.players[0].turn_resources.ataque == 7 and s.turn.counters == {}, "DEC-054 sin gasto ni ventana residual")
			e = restored(e)
	var e: Play = make()
	check(act(e, "ensayo_voragine").ok, "ESC-02 Vorágine omisión completa")
	while e.get_authority_snapshot().turn.counters.get("e_stage", 0) == 1:
		check(react(e, false).ok, "ESC-02 omitir cada derrota independiente")
	check("esconderse" in e.get_authority_snapshot().zones.p2_mano.cards and e.get_authority_snapshot().zones.p2_juego.cards.is_empty(), "ESC-02 omisión conserva carta y derrota todos")

func test_privacy_invalid() -> void:
	var e: Play = make(4, "p3")
	reject(e, intent(e, "reaccionar_esconderse", {}), "p3")
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
	check(act(e, "entrar_combate").ok, "ESC-03 combate")
	var views: Dictionary = {}
	for id: String in ["p1", "p2", "p4"]:
		views[id] = e.get_view(id)
	check(act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "ESC-03 abrir ventana privada")
	var payload: Dictionary = response(e, true)
	for id: String in ["p1", "p2", "p4", "desconocido"]:
		reject(e, intent(e, "reaccionar_esconderse", payload), id)
	for field: String in ["window_id", "ally_id", "instance_id"]:
		var bad: Dictionary = payload.duplicate(true)
		bad[field] = "falso"
		reject(e, intent(e, "reaccionar_esconderse", bad), "p3")
	for use: Variant in [null, 1, "true"]:
		var bad: Dictionary = payload.duplicate(true)
		bad.use = use
		reject(e, intent(e, "reaccionar_esconderse", bad), "p3")
	var bad: Dictionary = payload.duplicate(true)
	bad.resultado = "salvado"
	reject(e, intent(e, "reaccionar_esconderse", bad), "p3")
	for field: String in ["match_id", "expected_revision", "action_id"]:
		var request: Dictionary = intent(e, "reaccionar_esconderse", payload)
		request[field] = 0 if field == "expected_revision" else ("inicio_falso" if field == "action_id" else "otra")
		reject(e, request, "p3")
	for kind: String in ["ensayo_voragine", "ensayo_asesinar", "entrar_combate", "resolver_combate"]:
		reject(e, intent(e, kind))
	for id: String in ["p1", "p2", "p3", "p4"]:
		var view: Dictionary = e.get_view(id)
		check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters"), "ESC-03 vista sin autoridad")
		check(view.zones.p3_mano.has("cards") == (id == "p3"), "ESC-03 mano privada")
		if id == "p3":
			check(view.resolution.ally_id == "soldado" and view.resolution.instance_id == "esconderse", "ESC-03 opciones solo para reactor")
		else:
			var before: Dictionary = views[id].duplicate(true)
			view.erase("revision")
			before.erase("revision")
			before.players[0].turn_resources.ataque = 5
			check(view == before, "ESC-03 vistas ajenas sin pista de reacción ni reactor")
	var entry: Dictionary = e.export_authority_entry()
	var forged: Dictionary = entry.duplicate(true)
	forged.snapshot.turn.counters.e_ally = 1
	var fresh: Play = Play.new()
	check(not fresh.restore_match("esc_test", Source.new(forged)).ok and fresh.get_authority_snapshot().is_empty(), "ESC-03 snapshot falsificado rechazado")
	forged = entry.duplicate(true)
	forged.commands.append(forged.commands.back().duplicate(true))
	check(not fresh.restore_match("esc_test", Source.new(forged)).ok, "ESC-03 registro con comando repetido rechazado")
	check(not e.load_authority_snapshot(entry.snapshot).ok, "ESC-03 carga cliente prohibida")
	check(react(e, true).ok, "ESC-02 reacción válida tras rechazos")
	reject(e, intent(e, "reaccionar_esconderse", payload), "p3")

func test_private_views_by_count() -> void:
	for count: int in [2, 3, 4]:
		var e: Play = make(count)
		check(act(e, "entrar_combate").ok, "ESC-03 combate para vistas 2?4")
		var before: Dictionary = {}
		for id: String in e.get_authority_snapshot().player_order:
			before[id] = e.get_view(id)
		check(act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "ESC-03 ventana en 2?4")
		for id: String in e.get_authority_snapshot().player_order:
			var view: Dictionary = e.get_view(id)
			check(view.zones.p2_mano.has("cards") == (id == "p2"), "ESC-03 mano privada 2?4")
			if id == "p2":
				check(view.resolution.options == ["usar", "pasar"], "ESC-03 opciones del reactor 2?4")
			else:
				var previous: Dictionary = before[id].duplicate(true)
				previous.erase("revision")
				view.erase("revision")
				previous.players[0].turn_resources.ataque = 5
				check(previous == view, "ESC-03 sin metadatos de reacci?n 2?4")
		var request: Dictionary = intent(e, "reaccionar_esconderse", response(e, true))
		check(e.submit("p2", request).ok, "ESC-03 reacci?n 2?4")
		request.payload.use = false
		reject(e, request, "p2")

func test_limits() -> void:
	for location: String in ["mano", "descarte"]:
		var e: Play = make(3, "p1", "normal", location)
		check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "ESC-02 atacante no reacciona")
		check(e.get_view("p1").resolution == null and "soldado" in e.get_authority_snapshot().zones.p2_descarte.cards, "ESC-02 sin ventana del activo")
	var e: Play = make(3, "p2", "normal", "descarte")
	check(act(e, "ensayo_asesinar", {"instance_id": "soldado"}).ok and e.get_view("p2").resolution == null, "ESC-02 carta fuera de mano no reacciona")
	e = make(3, "p2", "sin_combate")
	check(act(e, "entrar_combate").ok, "ESC-03 ataque sin reserva")
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
	e = make()
	check(act(e, "entrar_combate").ok, "ESC-03 fixture de desbordamiento")
	for id: String in ["p1_aliado", "p2_oculta", "esconderse", "inexistente", "p2_aliado"]:
		reject(e, intent(e, "atacar_aliado", {"instance_id": id}))
	var s: Dictionary = e.get_authority_snapshot()
	s.authority.next_id = Rules.R.MAX_INT
	check(e._state.try_load(s).ok, "ESC-03 fixture interno de agotamiento")
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
	for args: Array in [[1, "p2", null, "normal", "mano"], [5, "p2", "p2", "normal", "mano"], [3, "p2", "p2", "multiple_reactores", "mano"], [3, "p2", "p2", "normal", "juego"]]:
		var fresh: Play = Play.new()
		check(not fresh.prepare_match("fuera", args[0], args[1], args[2], args[3], args[4]).ok and fresh.get_authority_snapshot().is_empty(), "ESC-03 preparación fuera de alcance rechazada")

func _init() -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/esconderse.json"))
	check(document is Dictionary and Catalog.new().validate(document).ok, "ESC-01 catálogo validado")
	check(document.cartas[0].revision.estado == "borrador" and document.cartas[0].id == Rules.CARD and document.cartas[0].cantidad == 2 and document.cartas[0].coste_compra == 4 and document.cartas[0].rasgos == {}, "ESC-01 identidad y cifras sin defensa propia")
	check(FileAccess.get_sha256("res://evidencia_local/src_005/mercado.3.png") == document.fuentes[0].sha256, "ESC-01 huella fuente local")
	test_ordinary()
	test_defenders_direct()
	test_voragine()
	test_privacy_invalid()
	test_private_views_by_count()
	test_limits()
	if failures == 0:
		print("E3_ESCONDERSE_OK %d comprobaciones" % checks)
	quit(0 if failures == 0 else 1)
