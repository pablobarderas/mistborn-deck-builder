extends SceneTree
const Play = preload("res://scripts/game/lanzamonedas_play.gd")
const Rules = preload("res://scripts/game/lanzamonedas_rules.gd")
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

func make(count: int = 3, owner: String = "p2", scenario: String = "defensores", location: String = "mano", ally_location: String = "mano") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "LAN-01 descriptor fijado")
	check(e.prepare_match("lan_test", count, owner, null if count == 2 else "p2", scenario, location, ally_location).ok, "LAN-02 fixture cerrado")
	return e

func intent(e: Play, kind: String, payload: Dictionary) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary, actor: String = "p1") -> Dictionary:
	return e.submit(actor, intent(e, kind, payload))

func burn(e: Play, index: int = 1) -> Dictionary:
	return act(e, "quemar_acero", {"token_id": "p1_acero_%d" % index})

func play(e: Play) -> Dictionary:
	return act(e, "jugar_aliado", {"instance_id": "lanzamonedas"})

func primary(e: Play) -> Dictionary:
	return act(e, "activar_primaria", {"instance_id": "lanzamonedas"})

func secondary(e: Play, ally: String = "soldado") -> Dictionary:
	return act(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": ally})

func ready(e: Play) -> void:
	check(burn(e).ok and play(e).ok and primary(e).ok and burn(e, 2).ok, "LAN-02 preparar dos umbrales")

func response(e: Play, use: bool) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"window_id": Rules.window_id(s), "ally_id": Rules.pending_ally(s), "instance_id": "esconderse", "use": use}

func reject(e: Play, input: Dictionary, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, input).ok and e.export_authority_entry() == before, "LAN-03 rechazo atómico con RNG y recibos")

func restore(e: Play) -> Play:
	var fresh: Play = Play.new()
	check(fresh.restore_match("lan_test", Source.new(e.export_authority_entry())).ok, "LAN-03 restauración reproducida")
	check(fresh.export_authority_entry() == e.export_authority_entry(), "LAN-03 snapshot y diario idénticos")
	return fresh

func test_thresholds() -> void:
	for count: int in [2, 3, 4]:
		for order: String in ["previo", "posterior", "dos_previos", "en_juego"]:
			var e: Play = make(count, "p2", "defensores", "mano", "juego" if order == "en_juego" else "mano")
			var rng: int = e.get_authority_snapshot().authority.rng_state
			if order != "posterior":
				check(burn(e).ok, "FAQ Errata 1 acero previo")
			if order == "dos_previos":
				check(burn(e, 2).ok, "FAQ Errata 1 dos aceros previos")
			if order != "en_juego":
				check(play(e).ok, "LAN-02 aliado entra sin pagar metal")
			if order == "posterior":
				reject(e, intent(e, "activar_primaria", {"instance_id": "lanzamonedas"}))
				check(burn(e).ok, "LAN-02 acero posterior")
			var before: Dictionary = e.get_authority_snapshot()
			var request: Dictionary = intent(e, "activar_primaria", {"instance_id": "lanzamonedas"})
			check(e.submit("p1", request).ok, "LAN-02 primaria observa acero sin asignarlo")
			var s: Dictionary = e.get_authority_snapshot()
			check(s.players[0].turn_resources.ataque == 2 and s.players[0].metals == before.players[0].metals and s.players[0].burned == before.players[0].burned, "LAN-02 +2 sin consumir metal adicional")
			check(s.zones.p1_juego.cards.has("lanzamonedas") and not s.zones.p1_mano.cards.has("lanzamonedas"), "LAN-02 aliado persistente en juego")
			check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "LAN-03 reenvio primaria idempotente")
			e = restore(e)
			reject(e, intent(e, "activar_primaria", request.payload))
			if order != "dos_previos":
				reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": "soldado"}))
				check(burn(e, 2).ok, "LAN-02 segundo acero independiente")
			check(secondary(e).ok, "LAN-02 secundaria observa ambos aceros")
			check(e.get_authority_snapshot().authority.rng_state == rng, "LAN-03 RNG intacto")
			restore(e)
	var e: Play = make()
	check(burn(e).ok and burn(e, 2).ok, "LAN-02 dos quemas sin aliado")
	reject(e, intent(e, "activar_primaria", {"instance_id": "lanzamonedas"}))
	check(play(e).ok, "LAN-02 jugar tras dos quemas")
	reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": "soldado"}))
	check(primary(e).ok and secondary(e).ok, "LAN-02 ambos umbrales previos despues de entrar")

func test_secondary() -> void:
	for count: int in [2, 3, 4]:
		for ally: String in ["soldado", "defensor_ficticio"]:
			for use: bool in [true, false]:
				var e: Play = make(count)
				ready(e)
				reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": "p2_aliado"}))
				var views: Dictionary = {}
				for id: String in e.get_authority_snapshot().player_order:
					views[id] = e.get_view(id)
				var request: Dictionary = intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": ally})
				var before: Dictionary = e.get_authority_snapshot()
				check(e.submit("p1", request).ok, "DEC-053 cualquiera de dos Defensores")
				var s: Dictionary = e.get_authority_snapshot()
				check(s.players[0].turn_resources.ataque == 2 and s.players[0].metals == before.players[0].metals and s.players[0].burned == before.players[0].burned, "LAN-02 derrota directa no consume combate ni metal")
				check(ally in s.zones.p2_juego.cards and s.turn.counters.e_stage == 1, "DEC-054 suspende derrota")
				check(e.submit("p1", request).ok and e.get_authority_snapshot() == s, "LAN-03 reenvio durante ventana")
				for id: String in s.player_order:
					var view: Dictionary = e.get_view(id)
					check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters"), "LAN-03 sin autoridad en vistas")
					check(view.zones.p2_mano.has("cards") == (id == "p2"), "LAN-03 Esconderse privada")
					if id == "p2":
						check(view.resolution.options == ["usar", "pasar"] and view.resolution.ally_id == ally, "LAN-03 ventana solo al reactor")
					else:
						var old: Dictionary = views[id].duplicate(true)
						old.erase("revision")
						view.erase("revision")
						check(view == old, "LAN-03 sin identidad del reactor ni metadatos de ventana")
				e = restore(e)
				var answer: Dictionary = intent(e, "reaccionar_esconderse", response(e, use))
				check(e.submit("p2", answer).ok, "DEC-054 usar o pasar")
				s = e.get_authority_snapshot()
				check((ally in s.zones.p2_juego.cards) == use and (ally in s.zones.p2_descarte.cards) != use, "DEC-054 salva instancia o derrota al descarte propio")
				check(("esconderse" in s.zones.p2_descarte.cards) == use and s.turn.counters == {} and s.players[0].turn_resources.ataque == 2, "LAN-02 conserva combate y cierra reaccion")
				check(Rules.Combat.protectors(s, "p2").size() == (2 if use else 1), "DEC-053 proteccion persiste")
				check(e.submit("p2", answer).ok and e.get_authority_snapshot() == s, "LAN-03 reenvio reaccion")
				e = restore(e)
				reject(e, intent(e, "activar_secundaria", request.payload))
	for count: int in [3, 4]:
		var e: Play = make(count, "p1")
		ready(e)
		check(secondary(e, "p3_aliado").ok, "DEC-053 proteccion por oponente")
		check("p3_aliado" in e.get_authority_snapshot().zones.p3_descarte.cards and Rules.Combat.protectors(e.get_authority_snapshot(), "p2").size() == 2, "LAN-02 no exige derrotar Defensores ajenos")
	for owner: String in ["p1", "p2"]:
		var e: Play = make(3, owner, "normal", "descarte")
		ready(e)
		check(secondary(e, "soldado").ok and "soldado" in e.get_authority_snapshot().zones.p2_descarte.cards, "LAN-02 sin reactor aplica derrota")
	# Esconderse de una tercera plaza puede salvar un aliado ajeno.
	var e: Play = make(4, "p3")
	ready(e)
	check(secondary(e).ok and act(e, "reaccionar_esconderse", response(e, true), "p3").ok, "DEC-054 reactor ajeno salva aliado rival")
	check("soldado" in e.get_authority_snapshot().zones.p2_juego.cards, "DEC-054 aliado protegido por otra plaza")

func test_invalid() -> void:
	var e: Play = make(4, "p3")
	for kind: String in ["activar_primaria", "activar_secundaria"]:
		reject(e, intent(e, kind, {"instance_id": "lanzamonedas"}))
	for token: Variant in ["p2_peltre_1", "falsa", true, 1, [], {}]:
		reject(e, intent(e, "quemar_acero", {"token_id": token}))
	reject(e, intent(e, "quemar_acero", {"token_id": "p1_acero_1"}), "p2")
	ready(e)
	for ally: Variant in ["p1_aliado", "p2_oculta", "esconderse", "lanzamonedas", "inexistente", "p2_aliado", 1, true, [], {}]:
		reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": ally}))
	for kind: String in ["activar_primaria", "activar_secundaria", "jugar_aliado"]:
		reject(e, intent(e, kind, {"instance_id": "lanzamonedas", "token_id": "p1_acero_2"}))
	reject(e, intent(e, "quemar_acero", {"token_id": "p1_acero_1"}))
	check(secondary(e).ok, "LAN-03 secundaria tras rechazos")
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
	for kind: String in Play.KINDS:
		if kind != "reaccionar_esconderse":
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
	check(not fresh.restore_match("lan_test", Source.new(forged)).ok and fresh.get_authority_snapshot().is_empty(), "LAN-03 restauracion falsificada")
	check(not e.load_authority_snapshot(e.get_authority_snapshot()).ok, "LAN-03 snapshot de cliente rechazado")
	check(e.get_view("desconocido").is_empty(), "LAN-03 vista no autorizada")
	e = make()
	request = intent(e, "quemar_acero", {"token_id": "p1_acero_1"})
	check(e.submit("p1", request).ok, "LAN-03 quema valida")
	request.payload.token_id = "p1_acero_2"
	reject(e, request)
	for count: int in [1, 5]:
		fresh = Play.new()
		check(not fresh.prepare_match("mal", count, "p2", null).ok and fresh.get_authority_snapshot().is_empty(), "LAN-03 plazas fuera de perfil")
	for scenario: String in ["multiple_reactors", "final", "sin_combate"]:
		fresh = Play.new()
		check(not fresh.prepare_match("mal", 3, "p2", "p2", scenario).ok and fresh.get_authority_snapshot().is_empty(), "LAN-03 fixture no soportado")
	fresh = Play.new()
	check(not fresh.prepare_match("mal", 3, "p2", "p2", "normal", "mano", "descarte").ok, "LAN-03 zona inicial del aliado cerrada")

func test_malformed_types() -> void:
	var e: Play = make()
	# Cada rechazo compara snapshot, RNG, recibos y diario completo.
	for kind: String in ["jugar_aliado", "activar_primaria", "activar_secundaria"]:
		for value: Variant in [1, 1.5, true, null, [], {}]:
			var payload: Dictionary = {"instance_id": value}
			if kind == "activar_secundaria":
				payload["ally_id"] = "soldado"
			reject(e, intent(e, kind, payload))
	check(play(e).ok and burn(e).ok, "LAN-03 autoridad util tras rechazos mal tipados")
	for value: Variant in [1, 1.5, true, null, [], {}]:
		reject(e, intent(e, "activar_primaria", {"instance_id": value}))
	check(primary(e).ok and burn(e, 2).ok, "LAN-03 primaria posterior a entradas mal tipadas")
	for value: Variant in [1, 1.5, true, null, [], {}]:
		reject(e, intent(e, "activar_secundaria", {"instance_id": value, "ally_id": "soldado"}))
	check(secondary(e).ok, "LAN-03 secundaria posterior a entradas mal tipadas")
	for field: String in ["window_id", "ally_id", "instance_id", "use"]:
		for value: Variant in [1, 1.5, null, [], {}]:
			var payload: Dictionary = response(e, true)
			payload[field] = value
			reject(e, intent(e, "reaccionar_esconderse", payload), "p2")
	check(act(e, "reaccionar_esconderse", response(e, true), "p2").ok, "LAN-03 reaccion util tras rechazos mal tipados")
	var original: Dictionary = make().export_authority_entry()
	for field: String in ["profile_id", "preparation", "commands", "snapshot"]:
		for value: Variant in [1, 1.5, true, null, [], {}]:
			var malformed: Dictionary = original.duplicate(true)
			malformed[field] = value
			if malformed == original:
				continue
			reject_restore(malformed, original)
	for field: String in ["match_id", "count", "owner", "target", "scenario", "location", "ally_location"]:
		for value: Variant in [1, 1.5, true, [], {}]:
			var malformed: Dictionary = original.duplicate(true)
			malformed.preparation[field] = value
			reject_restore(malformed, original)

func reject_restore(malformed: Dictionary, original: Dictionary) -> void:
	var fresh: Play = Play.new()
	var before: Dictionary = fresh.export_authority_entry()
	check(not fresh.restore_match("lan_test", Source.new(malformed)).ok and fresh.export_authority_entry() == before, "LAN-03 restauracion mal tipada atomica y sin diario")
	check(fresh.restore_match("lan_test", Source.new(original)).ok and fresh.export_authority_entry() == original, "LAN-03 restauracion valida posterior al rechazo")
	before = fresh.export_authority_entry()
	check(not fresh.restore_match("lan_test", Source.new(malformed)).ok and fresh.export_authority_entry() == before, "LAN-03 restauracion fallida conserva partida cargada")

func test_limits_and_turns() -> void:
	for scenario: String in ["agotada", "limite", "fase", "fuera_turno", "combate_max", "id_max", "quemado_max"]:
		var e: Play = make()
		var s: Dictionary = e.get_authority_snapshot()
		if scenario == "agotada":
			s.players[0].metals[0].exhausted = true
		elif scenario == "limite":
			s.players[0].burn_limit = 0
		elif scenario == "fase":
			s.turn.phase = "combate"
		elif scenario == "fuera_turno":
			s.turn.active_id = "p2"
		elif scenario == "quemado_max":
			s.players[0].burned["acero"] = Rules.R.MAX_INT
		elif scenario == "combate_max":
			s.players[0].turn_resources.ataque = Rules.R.MAX_INT - 1
		elif scenario == "id_max":
			s.authority.next_id = Rules.R.MAX_INT
		check(e._state.try_load(s).ok, "LAN-03 fixture interno de limite " + scenario)
		if scenario == "combate_max":
			check(burn(e).ok and play(e).ok, "LAN-03 previa al desbordamiento")
			reject(e, intent(e, "activar_primaria", {"instance_id": "lanzamonedas"}))
		elif scenario == "id_max":
			ready(e)
			reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": "soldado"}))
		else:
			reject(e, intent(e, "quemar_acero", {"token_id": "p1_acero_1"}))
	var e: Play = make(3, "p1")
	ready(e)
	check(secondary(e).ok, "LAN-02 consumir habilidades turno inicial")
	var s: Dictionary = e.get_authority_snapshot()
	# Fixture interno: nuevo turno del titular, sin inventar un cierre de producto.
	s.turn.number += 2
	s.players[0].burned = {}
	for token: Dictionary in s.players[0].metals:
		token.used_this_turn = false
	check(e._state.try_load(s).ok, "LAN-03 nuevo turno interno")
	reject(e, intent(e, "activar_primaria", {"instance_id": "lanzamonedas"}))
	check(burn(e).ok, "LAN-02 acero nuevo turno")
	reject(e, intent(e, "activar_secundaria", {"instance_id": "lanzamonedas", "ally_id": "defensor_ficticio"}))
	check(primary(e).ok and burn(e, 2).ok and secondary(e, "defensor_ficticio").ok, "LAN-02 habilidades una vez cada turno y primaria del turno actual")
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 4, "LAN-02 nueva activacion concede solo dos puntos")

func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lanzamonedas.json"))
	var validated: Dictionary = Catalog.new().validate(d)
	if not validated.ok:
		print(validated.errors)
		quit(1)
		return
	check(validated.ok, "LAN-01 catalogo valido")
	check(d.cartas[0].id == Rules.CARD and d.cartas[0].cantidad == 1 and d.cartas[0].coste_compra == 5 and d.cartas[0].rasgos.escudos == 3 and d.cartas[0].tipo == "aliado" and d.cartas[0].revision.estado == "borrador", "LAN-01 identidad coste defensa y cantidad")
	check(FileAccess.get_sha256("C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.1.png") == d.fuentes[0].sha256, "LAN-01 fuente local cotejada")
	test_thresholds()
	test_secondary()
	test_invalid()
	test_malformed_types()
	test_limits_and_turns()
	if failures == 0:
		print("E3_LANZAMONEDAS_OK %d comprobaciones" % checks)
	quit(0 if failures == 0 else 1)
