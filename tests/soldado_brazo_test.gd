extends SceneTree
const Play = preload("res://scripts/game/soldado_brazo_play.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
const R = preload("res://scripts/game/sequence_registry.gd")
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

func make(count: int = 3, owner: String = "p2", target: Variant = "p2", in_hand: bool = false, scenario: String = "normal") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "SOLBRA-01 descriptor fijado")
	check(e.prepare_match("soldado_brazo_test", count, owner, target, in_hand, scenario).ok, "SOLBRA-02 preparación cerrada")
	return e

func intent(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> Dictionary:
	return e.submit(e.get_authority_snapshot().turn.active_id if actor.is_empty() else actor, intent(e, kind, payload))

func reject(e: Play, request: Variant, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, request).ok, "SOLBRA-03 intención inválida rechazada")
	check(e.export_authority_entry() == before, "SOLBRA-03 rechazo conserva estado RNG revisión recibos y comandos")

func restored(e: Play) -> Play:
	var copy: Play = Play.new()
	check(copy.restore_match("soldado_brazo_test", Source.new(e.export_authority_entry())).ok, "SOLBRA-03 restauración reproducida")
	check(copy.export_authority_entry() == e.export_authority_entry(), "SOLBRA-03 estado marcas y recibos idénticos")
	return copy

func test_activation() -> void:
	for count: int in [2, 3, 4]:
		for order: Array in [["soldado", "brazo_peltre"], ["brazo_peltre", "soldado"]]:
			for in_hand: bool in [true, false]:
				var e: Play = make(count, "p1", null if count == 2 else "p2", in_hand)
				for id: String in order:
					reject(e, intent(e, "activar_" + id, {"instance_id": id}))
				check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "SOLBRA-02 una quema compartida")
				var total: int = 7
				for id: String in order:
					if in_hand:
						reject(e, intent(e, "activar_" + id, {"instance_id": id}))
						check(act(e, "jugar_" + id, {"instance_id": id}).ok, "SOLBRA-02 entra despu\u00e9s de quemar")
					var before: Dictionary = e.get_authority_snapshot().players[0].duplicate(true)
					var request: Dictionary = intent(e, "activar_" + id, {"instance_id": id})
					var result: Dictionary = e.submit("p1", request)
					total += 1 if id == "soldado" else 2
					check(result.ok and e.get_authority_snapshot().players[0].turn_resources.ataque == total, "SOLBRA-02 importe individual y orden independiente")
					check(e.get_authority_snapshot().players[0].burned == before.burned and e.get_authority_snapshot().players[0].metals == before.metals, "SOLBRA-02 observaci\u00f3n no consumida")
					var entry: Dictionary = e.export_authority_entry()
					check(e.submit("p1", request) == result and e.export_authority_entry() == entry, "SOLBRA-03 reenv\u00edo sin doble cobro")
					e = restored(e)
					reject(e, intent(e, "activar_" + id, {"instance_id": id}))
				check(act(e, "quemar_peltre", {"token_id": "p1_peltre_2"}).ok, "SOLBRA-02 segundo peltre")
				for id: String in order:
					reject(e, intent(e, "activar_" + id, {"instance_id": id}))
				for turn: int in count:
					check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok and act(e, "avanzar_turno_ensayo").ok, "SOLBRA-02 frontera del turno de ensayo")
				check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "SOLBRA-02 nueva quema propia")
				for id: String in order:
					check(act(e, "activar_" + id, {"instance_id": id}).ok, "SOLBRA-02 nueva activaci\u00f3n por aliado")
				check(e.get_authority_snapshot().players[0].turn_resources.ataque == 13, "SOLBRA-02 ambos persisten y suman tres en turno nuevo")
		for chosen: String in ["soldado", "brazo_peltre", ""]:
			var omitted: Play = make(count, "p1", null if count == 2 else "p2")
			check(act(omitted, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "SOLBRA-02 omisi\u00f3n disponible")
			if not chosen.is_empty():
				check(act(omitted, "activar_" + chosen, {"instance_id": chosen}).ok, "SOLBRA-02 activa solo el elegido")
			check(act(omitted, "entrar_combate").ok and act(omitted, "resolver_combate", {"damage": 0, "target_order": []}).ok, "SOLBRA-02 omisi\u00f3n legal")
			check(omitted.get_authority_snapshot().players[0].turn_resources.ataque == 7 + (1 if chosen == "soldado" else (2 if chosen == "brazo_peltre" else 0)), "SOLBRA-02 no cobra automaticamente la omitida")
	for order: Array in [["soldado", "brazo_peltre"], ["brazo_peltre", "soldado"]]:
		var exact: Play = make(2, "p1", null, false, "limite_exacto")
		check(act(exact, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "SOLBRA-02 entero preparado")
		for id: String in order:
			check(act(exact, "activar_" + id, {"instance_id": id}).ok, "SOLBRA-02 suma l\u00edmite en ambos ordenes")
		check(exact.get_authority_snapshot().players[0].turn_resources.ataque == R.MAX_INT, "SOLBRA-02 l\u00edmite exacto")
		restored(exact)
	for scenario: String in ["limite", "limite_soldado"]:
		var e: Play = make(2, "p1", null, false, scenario)
		check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "SOLBRA-02 desbordamiento preparado")
		reject(e, intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
		if scenario == "limite":
			check(act(e, "activar_soldado", {"instance_id": "soldado"}).ok and e.get_authority_snapshot().players[0].turn_resources.ataque == R.MAX_INT, "SOLBRA-02 rechazo de Brazo no consume Soldado")
		reject(e, intent(e, "activar_soldado", {"instance_id": "soldado"}))
		restored(e)

func test_insufficient() -> void:
	for count: int in [2, 3, 4]:
		for scenario: String in ["uno", "dos", "tres"]:
			var e: Play = make(count, "p2", null if count == 2 else "p2", false, scenario)
			check(act(e, "entrar_combate").ok, "SOLBRA-01 combate limitado")
			if scenario == "uno":
				reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
			if scenario != "tres":
				reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
			else:
				check(act(e, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok, "SOLBRA-01 paga tres exactos")
				reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
			check(e.get_authority_snapshot().instances.soldado.state == {"ability_uses": {}, "flags": {}}, "SOLBRA-01 sin da\u00f1o parcial")
			restored(e)

func test_multiple() -> void:
	for count: int in [2, 3, 4]:
		for order: Array in [["brazo_peltre", "soldado"], ["soldado", "brazo_peltre"]]:
			var e: Play = make(count, "p2", null if count == 2 else "p2", false, "normal")
			check(act(e, "entrar_combate").ok, "SOLBRA-02 varios Defensores")
			for index: int in 2:
				reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
				reject(e, intent(e, "resolver_combate", {"damage": 1, "target_order": []}))
				check(act(e, "atacar_aliado", {"instance_id": order[index]}).ok, "SOLBRA-02 elección individual de Defensor")
				check(e.get_authority_snapshot().players[0].turn_resources.ataque == (7 - (3 if order[index] == "brazo_peltre" else 2) if index == 0 else 2), "SOLBRA-02 defensa individual correcta")
				var view: Dictionary = e.get_view("p1")
				check(view.zones.p2_descarte.count == index + 1 and not view.zones.p2_descarte.has("cards"), "SOLBRA-03 descarte ajeno solo en recuento")
				check(e.get_view("p2").zones.p2_descarte.cards.map(func(c: Dictionary) -> String: return c.instance_id) == order.slice(0, index + 1), "SOLBRA-03 titular ve ambas identidades descartadas")
				e = restored(e)
			check(e.get_authority_snapshot().zones.p2_descarte.cards == order and act(e, "atacar_aliado", {"instance_id": "p2_aliado"}).ok, "SOLBRA-02 cae protección al perder ambos")
		var damage: Play = make(count, "p2", null if count == 2 else "p2")
		check(act(damage, "entrar_combate").ok and act(damage, "atacar_aliado", {"instance_id": "soldado"}).ok and act(damage, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and act(damage, "resolver_combate", {"damage": 2, "target_order": []}).ok, "SOLBRA-01 titular recibe da\u00f1o tras ambas derrotas")
		check(damage.get_authority_snapshot().players[1].health == 8, "SOLBRA-01 da\u00f1o efectivo de dos")
		restored(damage)
		if count >= 3:
			for first: String in ["brazo_peltre", "soldado"]:
				var branch: Play = make(count, "p2", "p1", false, "normal")
				var remaining: int = 4 if first == "brazo_peltre" else 5
				check(act(branch, "entrar_combate").ok and act(branch, "atacar_aliado", {"instance_id": first}).ok and act(branch, "resolver_combate", {"damage": remaining, "target_order": []}).ok, "SOLBRA-02 Target propio con un solo Defensor restante")
				check(branch.get_authority_snapshot().players[1].health == 8 and branch.get_authority_snapshot().players[2].health == 10 - remaining, "SOLBRA-02 rama usa Defensa del superviviente")
			var e: Play = make(count, "p2", "p1", false, "normal")
			check(act(e, "entrar_combate").ok, "SOLBRA-02 Target propio con varios")
			reject(e, intent(e, "resolver_combate", {"damage": 7, "target_order": []}))
			check(act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "SOLBRA-02 permite omitir sin inventar orden")

func test_adversarial() -> void:
	var e: Play = make(4, "p1", "p3", true)
	for kind: String in ["jugar_soldado", "activar_soldado", "jugar_brazo_peltre", "activar_brazo_peltre", "atacar_aliado"]:
		for value: Variant in [null, 1, false, [], {}, "ausente", "p2_oculta"]:
			reject(e, intent(e, kind, {"instance_id": value}))
	for id: String in ["soldado", "brazo_peltre"]:
		reject(e, intent(e, "jugar_" + id, {"instance_id": "soldado" if id == "brazo_peltre" else "brazo_peltre"}))
	for kind: String in ["usar_como_metal", "refrescar_metal", "riot", "reaccionar_esconderse", "derrotar_aliado"]:
		reject(e, intent(e, kind, {"instance_id": "brazo_peltre"}))
	for value: Variant in [null, 1, false, [], {}, "p2_peltre_1", "inexistente"]:
		reject(e, intent(e, "quemar_peltre", {"token_id": value}))
	for actor: String in ["p2", "intruso"]:
		reject(e, intent(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"}), actor)
	for value: Variant in [null, 1, false, [], {}, {"tipo": "jugar_brazo_peltre"}]:
		reject(e, value)
	var request: Dictionary = intent(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"})
	request.expected_revision = 99
	reject(e, request)
	request = intent(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"})
	request.match_id = "otra"
	reject(e, request)
	check(act(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok, "SOLBRA-03 entrada pública")
	var view: Dictionary = e.get_view("p2")
	check(not view.has("authority") and not view.has("instances") and not view.zones.p1_mano.has("cards") and e.get_view("intruso").is_empty(), "SOLBRA-03 privacidad de mano RNG y recibos")
	check(view.zones.p1_juego.cards.any(func(c: Dictionary) -> bool: return c.instance_id == "brazo_peltre"), "SOLBRA-03 aliado público")
	for field: String in ["profile_id", "match_id", "count", "owner", "target", "in_hand", "scenario"]:
		for value: Variant in [null, 1, false, [], {}, "otra"]:
			var entry: Dictionary = e.export_authority_entry()
			if field != "profile_id" and typeof(value) == typeof(entry.preparation[field]) and value == entry.preparation[field]:
				continue
			if field == "profile_id":
				entry.profile_id = value
			else:
				entry.preparation[field] = value
			var empty: Play = Play.new()
			check(not empty.restore_match("soldado_brazo_test", Source.new(entry)).ok and empty.get_authority_snapshot().is_empty(), "SOLBRA-03 restauración adulterada no instala estado")
	var corrupt: Dictionary = e.export_authority_entry()
	corrupt.snapshot.instances.brazo_peltre.state.ability_uses["brazo_peltre_turno"] = 1
	check(not Play.new().restore_match("soldado_brazo_test", Source.new(corrupt)).ok, "SOLBRA-03 marca forjada rechazada")
	corrupt = e.export_authority_entry()
	corrupt.commands.append(corrupt.commands.back())
	check(not Play.new().restore_match("soldado_brazo_test", Source.new(corrupt)).ok, "SOLBRA-03 replay duplicado rechazado")
	check(not Play.new().load_authority_snapshot(e.get_authority_snapshot()).ok, "SOLBRA-03 no recibe snapshots de clientes")
	e = make(4, "p2", "p3")
	check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "p4_aliado"}).ok, "SOLBRA-02 Target no restringe aliados; protección por propietario")

func test_combat_inputs() -> void:
	var e: Play = make(4, "p2", "p3")
	check(act(e, "entrar_combate").ok, "SOLBRA-03 entradas de combate")
	for value: Variant in [null, 1, false, [], {}, "inexistente", "p2_oculta", "p1_aliado"]:
		reject(e, intent(e, "atacar_aliado", {"instance_id": value}))
	for value: Variant in [null, true, "1", [], {}, -1, 8]:
		reject(e, intent(e, "resolver_combate", {"damage": value, "target_order": []}))
	for value: Variant in [null, 1, false, "p2", {}, [null], [1], [false], [[]], [{}]]:
		reject(e, intent(e, "resolver_combate", {"damage": 0, "target_order": value}))
	for kind: String in ["atacar_aliado", "resolver_combate", "entrar_combate"]:
		reject(e, intent(e, kind, {"extra": 1}))
	var replay: Dictionary = e.export_authority_entry()
	for field: String in ["actor", "intent"]:
		for value: Variant in [null, 1, false, [], "otra"]:
			var entry: Dictionary = replay.duplicate(true)
			entry.commands[0][field] = value
			check(not Play.new().restore_match("soldado_brazo_test", Source.new(entry)).ok, "SOLBRA-03 comando adulterado rechazado")
	var transition: Play = make(4, "p2", "p3", false, "final")
	check(act(transition, "entrar_combate").ok, "SOLBRA-02 cambio de Target preparado")
	for amount: int in [3, 4, 30]:
		reject(transition, intent(transition, "resolver_combate", {"damage": amount, "target_order": ["p1"]}))
	var legal: Play = make(4, "p2", "p3", false, "final")
	check(act(legal, "entrar_combate").ok and act(legal, "atacar_aliado", {"instance_id": "soldado"}).ok and act(legal, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and act(legal, "resolver_combate", {"damage": 25, "target_order": ["p1"]}).ok, "SOLBRA-02 Target propio recibe remanente total tras quitar ambos")
	check(legal.get_authority_snapshot().lifecycle == "finalizada" and legal.get_authority_snapshot().players[0].turn_resources.ataque == 0, "SOLBRA-02 rama total legal sin reserva omitida")
	restored(legal)
	check(transition.get_view("p1").zones.p2_juego.cards.size() == 3, "SOLBRA-03 ambos Defensores publicos sin revelar mano")
	for count: int in [2, 3, 4]:
		var final: Play = make(count, "p2", null if count == 2 else "p2", false, "final")
		check(act(final, "entrar_combate").ok and act(final, "atacar_aliado", {"instance_id": "soldado"}).ok and act(final, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and act(final, "resolver_combate", {"damage": 25, "target_order": ["p1"] if count == 4 else []}).ok, "SOLBRA-01 final tras quitar ambos")
		check(final.get_authority_snapshot().lifecycle == "finalizada", "SOLBRA-01 unico superviviente")
		reject(final, intent(final, "avanzar_turno_ensayo"))
		restored(final)

func _initialize() -> void:
	var soldier: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/soldado.json"))
	check(Catalog.new().validate(soldier).ok and FileAccess.get_sha256(soldier.fuentes[0].ruta) == soldier.fuentes[0].sha256, "SOLBRA-01 Soldado borrador y fuente trazados")
	check(soldier.cartas[0].id == "mercado_05_f01_derecha" and soldier.cartas[0].rasgos.escudos == 2 and soldier.cartas[0].cantidad == 1, "SOLBRA-01 identidad y defensa Soldado")
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/brazo_peltre.json"))
	check(Catalog.new().validate(doc).ok, "SOLBRA-01 catálogo borrador válido")
	check(FileAccess.get_sha256(doc.fuentes[0].ruta) == doc.fuentes[0].sha256, "SOLBRA-01 fuente física trazada")
	check(doc.cartas[0].id == "mercado_02_f04_derecha" and doc.cartas[0].cantidad == 1 and doc.cartas[0].coste_compra == 5 and doc.cartas[0].rasgos.escudos == 3, "SOLBRA-01 identidad coste cantidad Defensa")
	test_activation()
	test_insufficient()
	test_multiple()
	test_adversarial()
	test_combat_inputs()
	if failures == 0:
		print("E3_SOLDADO_BRAZO_OK checks=", checks)
	quit(0 if failures == 0 else 1)
