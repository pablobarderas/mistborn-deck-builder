extends SceneTree
const Play = preload("res://scripts/game/brazo_peltre_play.gd")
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

func make(count: int = 3, owner: String = "p2", target: Variant = "p2", in_hand: bool = false, scenario: String = "normal", multiple: bool = false) -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "BRA-01 descriptor fijado")
	check(e.prepare_match("brazo_test", count, owner, target, in_hand, scenario, multiple).ok, "BRA-02 preparación cerrada")
	return e

func test_target_transition() -> void:
	for count: int in [4]:
		var e: Play = make(count, "p2", "p3", false, "final")
		check(act(e, "entrar_combate").ok, "TARGET-01 combate preparado")
		for amount: int in [3, 4]:
			reject(e, intent(e, "resolver_combate", {"damage": amount, "target_order": ["p1"]}))
		e = restored(e)
		check(act(e, "resolver_combate", {"damage": 30, "target_order": ["p1"]}).ok, "TARGET-01 reserva íntegra legal")
	var three: Play = make(3, "p2", "p3", false, "final")
	check(act(three, "entrar_combate").ok and act(three, "resolver_combate", {"damage": 3, "target_order": []}).ok and three.get_authority_snapshot().target_id == null, "TARGET-01 sin relevo con dos supervivientes")

func intent(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> Dictionary:
	return e.submit(e.get_authority_snapshot().turn.active_id if actor.is_empty() else actor, intent(e, kind, payload))

func reject(e: Play, request: Variant, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, request).ok, "BRA-03 intención inválida rechazada")
	check(e.export_authority_entry() == before, "BRA-03 rechazo conserva estado RNG revisión recibos y comandos")

func restored(e: Play) -> Play:
	var copy: Play = Play.new()
	check(copy.restore_match("brazo_test", Source.new(e.export_authority_entry())).ok, "BRA-03 restauración reproducida")
	check(copy.export_authority_entry() == e.export_authority_entry(), "BRA-03 estado marcas y recibos idénticos")
	return copy

func test_activation() -> void:
	for count: int in [2, 3, 4]:
		var played: Play = make(count, "p1", null if count == 2 else "p2", true)
		check(act(played, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok, "BRA-02 jugar antes de quemar")
		reject(played, intent(played, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
		check(act(played, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok and act(played, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok, "BRA-02 jugar quemar y activar")
		check(played.get_authority_snapshot().players[0].turn_resources.ataque == 9, "BRA-02 dos de combate tras entrar primero")
		for in_hand: bool in [true, false]:
			var e: Play = make(count, "p1", null if count == 2 else "p2", in_hand)
			reject(e, intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
			check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "BRA-02 observa peltre quemado")
			if in_hand:
				reject(e, intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
				check(act(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok, "BRA-02 jugar después de quemar")
			var before: Dictionary = e.get_authority_snapshot().players[0].duplicate(true)
			var request: Dictionary = intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"})
			var result: Dictionary = e.submit("p1", request)
			check(result.ok and e.get_authority_snapshot().players[0].turn_resources.ataque == 9, "BRA-02 gana dos combate")
			check(e.get_authority_snapshot().players[0].metals == before.metals and e.get_authority_snapshot().players[0].burned == before.burned, "BRA-02 activar no paga otro metal")
			var entry: Dictionary = e.export_authority_entry()
			check(e.submit("p1", request) == result and e.export_authority_entry() == entry, "BRA-03 reenvío idempotente")
			check(act(e, "quemar_peltre", {"token_id": "p1_peltre_2"}).ok, "BRA-02 más peltre disponible")
			for kind: String in ["activar_brazo_peltre", "jugar_brazo_peltre"]:
				reject(e, intent(e, kind, {"instance_id": "brazo_peltre"}))
			e = restored(e)
			reject(e, intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
			for turn: int in count:
				check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok and act(e, "avanzar_turno_ensayo").ok, "BRA-02 persistencia y frontera de turno de ensayo")
			check("brazo_peltre" in e.get_authority_snapshot().zones.p1_juego.cards, "BRA-02 aliado permanece en juego")
			check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok and act(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok and e.get_authority_snapshot().players[0].turn_resources.ataque == 11, "BRA-02 una nueva activación en turno propio")
	for scenario: String in ["limite", "limite_exacto"]:
		var e: Play = make(2, "p1", null, false, scenario)
		check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "BRA-03 límite de entero preparado")
		if scenario == "limite":
			reject(e, intent(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}))
		else:
			check(act(e, "activar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok and e.get_authority_snapshot().players[0].turn_resources.ataque == R.MAX_INT, "BRA-03 suma exacta sin desbordar")
		restored(e)

func test_defense() -> void:
	for count: int in [2, 3, 4]:
		for scenario: String in ["uno", "dos", "tres", "normal"]:
			var e: Play = make(count, "p2", null if count == 2 else "p2", false, scenario)
			check(act(e, "entrar_combate").ok, "BRA-02 combate")
			reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
			reject(e, intent(e, "resolver_combate", {"damage": 1, "target_order": []}))
			if scenario in ["uno", "dos"]:
				reject(e, intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"}))
				check(e.get_authority_snapshot().instances.brazo_peltre.state == {"ability_uses": {}, "flags": {}}, "BRA-02 defensa tres sin daño parcial")
			else:
				var request: Dictionary = intent(e, "atacar_aliado", {"instance_id": "brazo_peltre"})
				var result: Dictionary = e.submit("p1", request)
				check(result.ok, "BRA-02 derrotar pagando tres")
				var entry: Dictionary = e.export_authority_entry()
				check(entry.snapshot.players[0].turn_resources.ataque == (0 if scenario == "tres" else 4) and entry.snapshot.zones.p2_descarte.cards == ["brazo_peltre"], "BRA-02 gasto y descarte propios")
				check(e.submit("p1", request) == result and e.export_authority_entry() == entry, "BRA-03 derrota idempotente")
				if scenario == "normal":
					check(act(e, "atacar_aliado", {"instance_id": "p2_aliado"}).ok and act(e, "resolver_combate", {"damage": 2, "target_order": []}).ok, "BRA-02 termina protección")
					check(e.get_authority_snapshot().players[1].health == 8, "BRA-02 daño al titular ya descubierto")
					if count >= 3:
						reject(e, intent(e, "pasar_target", {"target_id": "p1"}))
						check(act(e, "pasar_target", {"target_id": "p1"}).ok, "BRA-02 titular decide Target después de daño")
			restored(e)
		var hidden: Play = make(count, "p2", null if count == 2 else "p2", true)
		check(act(hidden, "entrar_combate").ok and act(hidden, "atacar_aliado", {"instance_id": "p2_aliado"}).ok, "BRA-02 aliado en mano no protege")
		var final: Play = make(count, "p2", null if count == 2 else "p2", false, "final")
		check(act(final, "entrar_combate").ok and act(final, "atacar_aliado", {"instance_id": "brazo_peltre"}).ok and act(final, "resolver_combate", {"damage": 27, "target_order": ["p1"] if count == 4 else []}).ok, "BRA-02 combate hasta último superviviente")
		check(final.get_authority_snapshot().lifecycle == "finalizada" and final.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "BRA-02 final atómico")
		reject(final, intent(final, "avanzar_turno_ensayo"))
		restored(final)
	for count: int in [3, 4]:
		var e: Play = make(count, "p2", "p1")
		check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "p3_aliado"}).ok and act(e, "resolver_combate", {"damage": 5, "target_order": []}).ok, "BRA-02 Target propio reparte resto íntegro")
		check(e.get_authority_snapshot().players[1].health == 8 and e.get_authority_snapshot().players[2].health == 5, "BRA-02 Defensa tres solo en su rama")
		e = make(count, "p2", "p1", false, "dos")
		check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 2, "target_order": []}).ok, "BRA-02 rama absorbida")
		check(e.get_authority_snapshot().players[1].health == 10 and "brazo_peltre" in e.get_authority_snapshot().zones.p2_juego.cards and not e.get_authority_snapshot().turn.counters.has("brazo_atacante"), "BRA-02 sin daño parcial ni paso Target")

func test_multiple() -> void:
	for count: int in [2, 3, 4]:
		for order: Array in [["brazo_peltre", "defensor_ficticio"], ["defensor_ficticio", "brazo_peltre"]]:
			var e: Play = make(count, "p2", null if count == 2 else "p2", false, "normal", true)
			check(act(e, "entrar_combate").ok, "BRA-02 varios Defensores")
			for index: int in 2:
				reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
				reject(e, intent(e, "resolver_combate", {"damage": 1, "target_order": []}))
				check(act(e, "atacar_aliado", {"instance_id": order[index]}).ok, "BRA-02 elección individual de Defensor")
				check(e.get_authority_snapshot().players[0].turn_resources.ataque == (7 - (3 if order[index] == "brazo_peltre" else 2) if index == 0 else 2), "BRA-02 defensa individual correcta")
				e = restored(e)
			check(e.get_authority_snapshot().zones.p2_descarte.cards == order and act(e, "atacar_aliado", {"instance_id": "p2_aliado"}).ok, "BRA-02 cae protección al perder ambos")
		if count >= 3:
			for first: String in ["brazo_peltre", "defensor_ficticio"]:
				var branch: Play = make(count, "p2", "p1", false, "normal", true)
				var remaining: int = 4 if first == "brazo_peltre" else 5
				check(act(branch, "entrar_combate").ok and act(branch, "atacar_aliado", {"instance_id": first}).ok and act(branch, "resolver_combate", {"damage": remaining, "target_order": []}).ok, "BRA-02 Target propio con un solo Defensor restante")
				check(branch.get_authority_snapshot().players[1].health == 8 and branch.get_authority_snapshot().players[2].health == 10 - remaining, "BRA-02 rama usa Defensa del superviviente")
			var e: Play = make(count, "p2", "p1", false, "normal", true)
			check(act(e, "entrar_combate").ok, "BRA-02 Target propio con varios")
			reject(e, intent(e, "resolver_combate", {"damage": 7, "target_order": []}))
			check(act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "BRA-02 permite omitir sin inventar orden")

func test_adversarial() -> void:
	var e: Play = make(4, "p1", "p3", true)
	for kind: String in ["jugar_brazo_peltre", "activar_brazo_peltre", "atacar_aliado"]:
		for value: Variant in [null, 1, false, [], {}, "ausente", "p2_oculta"]:
			reject(e, intent(e, kind, {"instance_id": value}))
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
	check(act(e, "jugar_brazo_peltre", {"instance_id": "brazo_peltre"}).ok, "BRA-03 entrada pública")
	var view: Dictionary = e.get_view("p2")
	check(not view.has("authority") and not view.has("instances") and not view.zones.p1_mano.has("cards") and e.get_view("intruso").is_empty(), "BRA-03 privacidad de mano RNG y recibos")
	check(view.zones.p1_juego.cards.any(func(c: Dictionary) -> bool: return c.instance_id == "brazo_peltre"), "BRA-03 aliado público")
	for field: String in ["profile_id", "match_id", "count", "owner", "target", "in_hand", "scenario", "multiple"]:
		for value: Variant in [null, 1, false, [], {}, "otra"]:
			var entry: Dictionary = e.export_authority_entry()
			if field != "profile_id" and typeof(value) == typeof(entry.preparation[field]) and value == entry.preparation[field]:
				continue
			if field == "profile_id":
				entry.profile_id = value
			else:
				entry.preparation[field] = value
			var empty: Play = Play.new()
			check(not empty.restore_match("brazo_test", Source.new(entry)).ok and empty.get_authority_snapshot().is_empty(), "BRA-03 restauración adulterada no instala estado")
	var corrupt: Dictionary = e.export_authority_entry()
	corrupt.snapshot.instances.brazo_peltre.state.ability_uses["brazo_peltre_turno"] = 1
	check(not Play.new().restore_match("brazo_test", Source.new(corrupt)).ok, "BRA-03 marca forjada rechazada")
	corrupt = e.export_authority_entry()
	corrupt.commands.append(corrupt.commands.back())
	check(not Play.new().restore_match("brazo_test", Source.new(corrupt)).ok, "BRA-03 replay duplicado rechazado")
	check(not Play.new().load_authority_snapshot(e.get_authority_snapshot()).ok, "BRA-03 no recibe snapshots de clientes")
	e = make(4, "p2", "p3")
	check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "p4_aliado"}).ok, "BRA-02 Target no restringe aliados; protección por propietario")

func _initialize() -> void:
	test_target_transition()
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/brazo_peltre.json"))
	check(Catalog.new().validate(doc).ok, "BRA-01 catálogo borrador válido")
	check(FileAccess.get_sha256(doc.fuentes[0].ruta) == doc.fuentes[0].sha256, "BRA-01 fuente física trazada")
	check(doc.cartas[0].id == "mercado_02_f04_derecha" and doc.cartas[0].cantidad == 1 and doc.cartas[0].coste_compra == 5 and doc.cartas[0].rasgos.escudos == 3, "BRA-01 identidad coste cantidad Defensa")
	test_activation()
	test_defense()
	test_multiple()
	test_adversarial()
	if failures == 0:
		print("E3_BRAZO_PELTRE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
