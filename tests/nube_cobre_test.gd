extends SceneTree
const Play = preload("res://scripts/game/nube_cobre_play.gd")
const Rules = preload("res://scripts/game/nube_cobre_rules.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
var failures: int = 0
var checks: int = 0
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

func make(count: int = 3, owner: String = "p2", target: Variant = "p2", scenario: String = "normal", location: String = "mano") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "NUBE-01 fuente y descriptor admitidos solo en ensayo")
	check(e.prepare_match("nube_test", count, owner, target, scenario, location).ok, "NUBE-02 preparación determinista")
	return e

func intent(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary = {}, actor: String = "p1") -> Dictionary:
	return e.submit(actor, intent(e, kind, payload))

func react_payload(e: Play, use: bool) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"window_id": Rules.window_id(s), "recipient_id": Rules.id_at(s, s.turn.counters.n_recipient), "instance_id": "nube", "use": use}

func react(e: Play, use: bool = true) -> Dictionary:
	return act(e, "reaccionar_nube", react_payload(e, use), e.get_authority_snapshot().instances.nube.owner_id)

func reject(e: Play, request: Variant, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, request).ok, "NUBE-03 rechazo previsto")
	check(e.export_authority_entry() == before, "NUBE-03 rechazo conserva estado RNG revisión recibos y comandos")

func restored(e: Play) -> Play:
	var copy: Play = Play.new()
	var entry: Dictionary = e.export_authority_entry()
	check(copy.restore_match("nube_test", Source.new(entry)).ok, "NUBE-03 restauración de autoridad por reproducción")
	check(copy.export_authority_entry() == entry, "NUBE-03 igualdad exacta tras restaurar")
	return copy

func test_amounts() -> void:
	for count: int in [2, 3, 4]:
		for amount: int in [1, 3, 4]:
			for use: bool in [true, false]:
				var e: Play = make(count, "p2", null if count == 2 else "p2")
				check(act(e, "entrar_combate").ok, "NUBE-02 entrar en combate")
				check(act(e, "resolver_combate", {"damage": amount}).ok, "NUBE-02 asignación validada")
				var s: Dictionary = e.get_authority_snapshot()
				check(s.players[1].health == 10 and s.turn.active_id == "p1", "NUBE-02 salud pendiente y turno original preservado")
				check(s.players[0].turn_resources.ataque == 7 - amount, "NUBE-02 reserva fijada antes de ventana")
				e = restored(e)
				var request: Dictionary = intent(e, "reaccionar_nube", react_payload(e, use))
				var result: Dictionary = e.submit("p2", request)
				check(result.ok, "NUBE-02 reacción u omisión")
				s = e.get_authority_snapshot()
				var remaining: int = maxi(0, amount - 3) if use else amount
				check(s.players[1].health == 10 - remaining, "NUBE-02 solo daño no reducido")
				check(("nube" in s.zones.p2_descarte.cards) == use and ("nube" in s.zones.p2_mano.cards) != use, "NUBE-02 descarte solo al usar")
				check(s.players[1].burned == {} and s.players[1].ability_uses == {} and not s.players[1].metals[0].used_this_turn, "NUBE-02 no exige ni quema metal ni activa habilidad de turno")
				check(s.turn.counters.n_stage == (3 if remaining > 0 and count > 2 else 4), "NUBE-02 Target solo tras salud perdida")
				var entry: Dictionary = e.export_authority_entry()
				check(e.submit("p2", request) == result and e.export_authority_entry() == entry, "NUBE-03 reenvío idempotente después de cierre")
				e = restored(e)
				if count > 2 and remaining > 0:
					check(act(e, "pasar_target", {"target_id": "p3"}, "p2").ok and e.get_authority_snapshot().target_id == "p3", "NUBE-02 paso al cerrar todo el daño")
				else:
					reject(e, intent(e, "pasar_target", {"target_id": null}), "p2")

func test_privacy_and_rejections() -> void:
	var e: Play = make(4, "p3", "p2")
	reject(e, intent(e, "reaccionar_nube", {}), "p3")
	reject(e, intent(e, "resolver_combate", {"damage": 1}))
	check(act(e, "entrar_combate").ok, "NUBE-02 entrar en combate para reacción de tercero")
	var before_views: Dictionary = {}
	for id: String in ["p1", "p2", "p4"]:
		before_views[id] = e.get_view(id)
	check(act(e, "resolver_combate", {"damage": 4}).ok, "NUBE-02 reactor puede proteger otro jugador")
	var pending: Dictionary = react_payload(e, true)
	for actor: String in ["p1", "p2", "p4", "desconocido"]:
		reject(e, intent(e, "reaccionar_nube", pending), actor)
	for field: String in ["window_id", "recipient_id", "instance_id"]:
		var bad: Dictionary = pending.duplicate(true)
		bad[field] = "falso"
		reject(e, intent(e, "reaccionar_nube", bad), "p3")
	var invalid: Dictionary = pending.duplicate(true)
	invalid.use = 1
	reject(e, intent(e, "reaccionar_nube", invalid), "p3")
	invalid = pending.duplicate(true)
	invalid["extra"] = "nube"
	reject(e, intent(e, "reaccionar_nube", invalid), "p3")
	var bad_intent: Dictionary = intent(e, "reaccionar_nube", pending)
	bad_intent.expected_revision -= 1
	reject(e, bad_intent, "p3")
	bad_intent = intent(e, "reaccionar_nube", pending)
	bad_intent.match_id = "otra"
	reject(e, bad_intent, "p3")
	bad_intent = intent(e, "reaccionar_nube", pending)
	bad_intent.action_id = "inicio_falso"
	reject(e, bad_intent, "p3")
	bad_intent = intent(e, "reaccionar_nube", pending)
	bad_intent.action_id = "limpieza_falsa"
	reject(e, bad_intent, "p3")
	reject(e, {}, "p3")
	for id: String in ["p1", "p2", "p3", "p4"]:
		var view: Dictionary = e.get_view(id)
		check(not view.has("authority") and not view.has("instances") and not view.turn.has("counters"), "NUBE-03 proyección no filtra autoridad")
		if id == "p3":
			check(view.resolution.instance_id == "nube" and view.resolution.pending_recipients == ["p3"], "NUBE-03 ventana y opciones solo para reactor")
		else:
			check(view.resolution == null and view.resolution == before_views[id].resolution, "NUBE-03 no publica existencia ni destinatario de reacción oculta")
			var public_before: Dictionary = before_views[id].duplicate(true)
			var public_during: Dictionary = view.duplicate(true)
			# Solo se hacen públicos la revisión y el combate ya comprometido.
			public_before.erase("revision")
			public_during.erase("revision")
			public_before.players[0].turn_resources.ataque = public_during.players[0].turn_resources.ataque
			check(public_before == public_during, "NUBE-03 vista pública sin metadatos que permitan deducir carta o reactor durante ventana")
		check(view.zones.p3_mano.has("cards") == (id == "p3"), "NUBE-03 mano solo visible al titular")
	var original: Dictionary = e.export_authority_entry()
	var forged: Dictionary = original.duplicate(true)
	forged.snapshot.turn.counters.n_amount = 0
	var fresh: Play = Play.new()
	check(not fresh.restore_match("nube_test", Source.new(forged)).ok and fresh.get_authority_snapshot().is_empty(), "NUBE-03 snapshot falsificado no restaura")
	forged = original.duplicate(true)
	forged.commands.append(forged.commands.back().duplicate(true))
	fresh = Play.new()
	check(not fresh.restore_match("nube_test", Source.new(forged)).ok, "NUBE-03 recibo repetido no simula nueva revisión en registro")
	check(not e.load_authority_snapshot(original.snapshot).ok, "NUBE-03 carga de estado cliente bloqueada")
	check(react(e).ok, "NUBE-02 proteger rival distinto del titular")
	var s: Dictionary = e.get_authority_snapshot()
	check(s.players[1].health == 9 and s.players[2].health == 10 and "nube" in s.zones.p3_descarte.cards, "NUBE-02 reducción aplicada al receptor elegido")
	reject(e, intent(e, "reaccionar_nube", pending), "p3")

func test_own_target() -> void:
	for count: int in [3, 4]:
		for protect_first: bool in [true, false]:
			var e: Play = make(count, "p3", "p1")
			check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 7}).ok, "NUBE-02 Target propio fija reserva completa")
			check(e.get_authority_snapshot().turn.counters.n_recipient == 2, "NUBE-02 primera rama aislada")
			if not protect_first:
				check(react(e, false).ok, "NUBE-02 conservar carta para otra rama")
				check(e.get_authority_snapshot().players[1].health == 3 and e.get_authority_snapshot().players[2].health == 10, "NUBE-02 primera rama confirmada antes de siguiente")
				e = restored(e)
			check(react(e).ok, "NUBE-02 reducción individual en Target propio")
			var s: Dictionary = e.get_authority_snapshot()
			check(s.players[1].health == (6 if protect_first else 3), "NUBE-02 salud de primera rama")
			check(s.players[2].health == (3 if protect_first else 6), "NUBE-02 salud de segunda rama")
			if count == 4:
				check(s.players[3].health == 3, "NUBE-02 reducción no se propaga a tercera rama")
			check(s.target_id == "p1" and s.turn.counters.n_stage == 4 and s.players[0].turn_resources.ataque == 0, "NUBE-02 Target propio y gasto único")
			e = restored(e)

func test_unavailable_and_zero() -> void:
	for location: String in ["mano", "descarte"]:
		var e: Play = make(3, "p1", "p2", "normal", location)
		check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 3}).ok, "NUBE-02 resolver sin reactor fuera de turno")
		check(e.get_authority_snapshot().players[1].health == 7 and e.get_authority_snapshot().turn.counters.n_stage == 3, "NUBE-02 carta del atacante no reacciona")
		reject(e, intent(e, "reaccionar_nube", {}))
		check(e.get_view("p2").resolution.options == ["p1", "p3", null], "NUBE-03 proyección ofrece conservar Target además de pasarlo")
		check(act(e, "pasar_target", {"target_id": null}, "p2").ok and e.get_authority_snapshot().target_id == "p2", "NUBE-03 opción publicada conserva Target al elegir null")
	var e: Play = make(3, "p2", "p2", "normal", "descarte")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 3}).ok, "NUBE-02 carta fuera de mano no ofrece reacción")
	check(e.get_authority_snapshot().players[1].health == 7, "NUBE-02 daño íntegro sin Nube")
	e = make()
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 0}).ok, "NUBE-02 daño cero sin ventana")
	check(e.get_authority_snapshot().turn.counters.n_stage == 4 and "nube" in e.get_authority_snapshot().zones.p2_mano.cards, "NUBE-02 cero conserva carta y salud")

func test_elimination() -> void:
	var e: Play = make(2, "p2", null, "baja_salud")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 4}).ok and react(e).ok, "NUBE-02 reducción evita eliminación")
	check(e.get_authority_snapshot().players[1].health == 2 and e.get_authority_snapshot().lifecycle == "en_curso", "NUBE-02 límite inferior de salud")
	e = make(2, "p2", null, "baja_salud")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 4}).ok and react(e, false).ok, "NUBE-02 omisión permite derrota")
	check(e.get_authority_snapshot().outcome.winner_id == "p1" and e.get_authority_snapshot().players[1].health == 0, "NUBE-02 final atómico tras daño")
	e = restored(e)
	e = make(4, "p3", "p2", "baja_salud")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 7}).ok and react(e).ok, "NUBE-02 eliminación con daño reducido y reserva restante")
	check(e.get_authority_snapshot().turn.counters.n_stage == 2 and e.get_authority_snapshot().players[1].eliminated, "NUBE-02 atacante elige reemplazo tras reducción")
	reject(e, intent(e, "elegir_target", {"target_id": "p2"}))
	reject(e, intent(e, "elegir_target", {"target_id": "p4"}), "p3")
	e = restored(e)
	check(act(e, "elegir_target", {"target_id": "p4"}).ok, "NUBE-02 reemplazo legal del portador")
	check(e.get_authority_snapshot().players[3].health == 2 and e.get_authority_snapshot().target_id == "p4", "NUBE-02 reducción consume combate; solo un punto restante")
	e = make(4, "p3", "p2", "baja_salud")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 7}).ok and react(e, false).ok, "NUBE-02 omisión antes de elegir atacante como Target")
	check(act(e, "elegir_target", {"target_id": "p1"}).ok, "NUBE-02 resto convertido en ramas por Target propio")
	check(react(e).ok and e.get_authority_snapshot().players[2].health == 2 and e.get_authority_snapshot().players[3].eliminated, "NUBE-02 reducción propia y otra rama letal independientes")
	e = restored(e)
	e = make(4, "p2", "p3", "final", "descarte")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 4}).ok, "TARGET-01 elección pendiente tras eliminar portador")
	check(e.get_authority_snapshot().turn.counters.n_stage == 2, "TARGET-01 elección reanudable")
	reject(e, intent(e, "elegir_target", {"target_id": "p1"}))
	e = restored(e)
	check(act(e, "elegir_target", {"target_id": "p4"}).ok, "TARGET-01 otro portador sigue permitido")

func test_defender_and_atomicity() -> void:
	var e: Play = make(3, "p3", "p2", "defensor")
	check(act(e, "entrar_combate").ok, "NUBE-02 Defensor antes de salud")
	reject(e, intent(e, "resolver_combate", {"damage": 4}))
	check(act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "NUBE-02 derrota de aliado no abre reacción de jugador")
	check(e.get_view("p3").resolution == null and "nube" in e.get_authority_snapshot().zones.p3_mano.cards, "NUBE-02 Nube no protege aliado")
	check(act(e, "resolver_combate", {"damage": 4}).ok and react(e).ok and e.get_authority_snapshot().players[1].health == 9, "NUBE-02 daño al jugador después del Defensor")
	e = make(3, "p3", "p1", "defensor")
	check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 7}).ok, "NUBE-02 rama Target propio consume defensa")
	check(e.get_authority_snapshot().turn.counters.n_amount == 5 and "soldado" in e.get_authority_snapshot().zones.p2_descarte.cards, "NUBE-02 reacción solo tras defensa absorbida")
	check(react(e).ok and e.get_authority_snapshot().players[1].health == 8 and e.get_authority_snapshot().players[2].health == 3, "NUBE-02 reducción no salva Defensor ni altera otras ramas")
	e = make()
	check(act(e, "entrar_combate").ok, "NUBE-03 combate para entradas inválidas")
	for payload: Dictionary in [{"damage": -1}, {"damage": 8}, {"damage": "3"}, {"damage": 3, "target_order": []}]:
		reject(e, intent(e, "resolver_combate", payload))
	var s: Dictionary = e.get_authority_snapshot()
	# La carga de snapshots no es pública: simular agotamiento solo dentro del test
	# y exigir reversión completa si falla abrir la ventana tras reservar combate.
	s.authority.next_id = Rules.R.MAX_INT
	check(e._state.try_load(s).ok, "NUBE-03 fixture de agotamiento")
	reject(e, intent(e, "resolver_combate", {"damage": 3}))

func _init() -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/nube_cobre.json"))
	check(document is Dictionary and Catalog.new().validate(document).ok, "NUBE-01 contrato y fuente local válidos")
	check(document.cartas[0].revision.estado == "borrador" and document.cartas[0].id == Rules.CARD, "NUBE-01 ID estable y sin admisión")
	check(FileAccess.get_sha256("res://evidencia_local/src_005/actual/mercado.6.png") == document.fuentes[0].sha256, "NUBE-01 SHA-256 de fuente")
	test_amounts()
	test_privacy_and_rejections()
	test_own_target()
	test_unavailable_and_zero()
	test_elimination()
	test_defender_and_atomicity()
	if failures == 0:
		print("E3_NUBE_COBRE_OK %d comprobaciones" % checks)
	quit(0 if failures == 0 else 1)
