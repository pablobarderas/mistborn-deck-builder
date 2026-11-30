extends SceneTree
const Play = preload("res://scripts/game/soldado_play.gd")
const Combat = preload("res://scripts/game/defender_combat.gd")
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

func make(count: int = 3, owner: String = "p2", target: Variant = "p2", in_hand: bool = false, scenario: String = "normal") -> Play:
	var e: Play = Play.new()
	check(e.is_supported(), "SOLD-01 perfil admitido")
	check(e.prepare_match("soldado_test", count, owner, target, in_hand, scenario).ok, "SOLD-02 escenario preparado")
	return e

func intent(e: Play, kind: String, payload: Dictionary = {}, id: String = "") -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "action_id": id if not id.is_empty() else "a%d" % s.revision, "expected_revision": s.revision, "tipo": kind, "payload": payload}

func act(e: Play, kind: String, payload: Dictionary = {}, actor: String = "") -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	return e.submit(s.turn.active_id if actor.is_empty() else actor, intent(e, kind, payload))

func reject(e: Play, request: Dictionary, actor: String = "p1") -> void:
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit(actor, request).ok, "SOLD-03 rechazo")
	check(e.export_authority_entry() == before, "SOLD-03 rechazo conserva estado RNG revisión recibos y registro")

func _initialize() -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/soldado.json"))
	check(Catalog.new().validate(doc).ok, "SOLD-01 descriptor borrador válido")
	check(FileAccess.get_sha256(doc.fuentes[0].ruta) == doc.fuentes[0].sha256, "SOLD-01 huella fuente física")
	for count: int in [2, 3, 4]:
		var target: Variant = null if count == 2 else "p2"
		var e: Play = make(count, "p2", target)
		check(act(e, "entrar_combate").ok, "REG-036 entrar combate")
		reject(e, intent(e, "atacar_aliado", {"instance_id": "p2_aliado"}))
		reject(e, intent(e, "resolver_combate", {"damage": 1, "target_order": []}))
		var request: Dictionary = intent(e, "atacar_aliado", {"instance_id": "soldado"})
		var result: Dictionary = e.submit("p1", request)
		check(result.ok, "REG-037 defensa completa")
		var before: Dictionary = e.export_authority_entry()
		check(e.submit("p1", request) == result and e.export_authority_entry() == before, "SOLD-03 reenvío idempotente")
		var state: Dictionary = e.get_authority_snapshot()
		check("soldado" in state.zones.p2_descarte.cards and "soldado" not in state.zones.p2_juego.cards and state.players[0].turn_resources.ataque == 5, "REG-025 traslado y gasto")
		check(act(e, "atacar_aliado", {"instance_id": "p2_aliado"}).ok, "REG-038 protección termina")
		check(act(e, "resolver_combate", {"damage": 2, "target_order": []}).ok, "REG-039 salud tras quitar Defensor")
		state = e.get_authority_snapshot()
		check(state.players[1].health == 8, "REG-039 salud efectiva")
		if count >= 3:
			check(state.turn.active_id == "p2", "REG-039 solo titular decide paso")
			reject(e, intent(e, "pasar_target", {"target_id": "p3"}))
			check(act(e, "pasar_target", {"target_id": "p1"}).ok, "REG-039 paso tras salud")
		var restored: Play = Play.new()
		check(restored.restore_match("soldado_test", Source.new(e.export_authority_entry())).ok and restored.get_authority_snapshot() == e.get_authority_snapshot(), "SOLD-03 restauración exacta")
		var entry: Dictionary = e.export_authority_entry()
		entry.snapshot.players[0].turn_resources.ataque += 1
		check(not Play.new().restore_match("soldado_test", Source.new(entry)).ok, "SOLD-03 snapshot adulterado")
		entry = e.export_authority_entry()
		entry.commands.append(entry.commands.back())
		check(not Play.new().restore_match("soldado_test", Source.new(entry)).ok, "SOLD-03 replay duplicado")
	var e: Play = make(2, "p2", null, false, "uno")
	check(act(e, "entrar_combate").ok, "REG-037 preparación insuficiente")
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}))
	check(e.get_authority_snapshot().instances.soldado.state == {"ability_uses": {}, "flags": {}}, "REG-037 ningún daño parcial")
	check(act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "REG-036 reservar combate")
	reject(e, intent(e, "pasar_target", {"target_id": "p1"}), "p2")
	for in_hand: bool in [true, false]:
		e = make(2, "p1", null, in_hand)
		reject(e, intent(e, "activar_soldado", {"instance_id": "soldado"}))
		check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok, "REG-026 quemar peltre")
		if in_hand:
			check(act(e, "jugar_soldado", {"instance_id": "soldado"}).ok, "REG-026 entra tras peltre")
		check(act(e, "activar_soldado", {"instance_id": "soldado"}).ok, "REG-026 +1 combate")
		check(e.get_authority_snapshot().players[0].turn_resources.ataque == 8, "SOLD-01 ganancia única")
		check(act(e, "quemar_peltre", {"token_id": "p1_peltre_2"}).ok, "REG-026 segundo peltre")
		reject(e, intent(e, "activar_soldado", {"instance_id": "soldado"}))
		for turn: int in 2:
			check(act(e, "entrar_combate").ok, "REG-025 combatir siguiente")
			check(act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "REG-025 omitir daño")
			check(act(e, "avanzar_turno_ensayo").ok, "REG-025 paso técnico sin limpieza de aliados")
		check("soldado" in e.get_authority_snapshot().zones.p1_juego.cards, "REG-025 persistente")
		check(act(e, "quemar_peltre", {"token_id": "p1_peltre_1"}).ok and act(e, "activar_soldado", {"instance_id": "soldado"}).ok, "REG-026 nueva oportunidad por turno")
		var restored: Play = Play.new()
		check(restored.restore_match("soldado_test", Source.new(e.export_authority_entry())).ok, "SOLD-03 marcas restauradas")
		reject(restored, intent(restored, "activar_soldado", {"instance_id": "soldado"}))
	e = make(3, "p2", "p1")
	check(act(e, "entrar_combate").ok, "REG-036 own Target enter combat")
	var omitted: Dictionary = e.get_authority_snapshot()
	reject(e, intent(e, "resolver_combate", {"damage": 1, "target_order": []}))
	check(act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "REG-036 own Target omit attack with positive pool")
	var after_omit: Dictionary = e.get_authority_snapshot()
	check(after_omit.players == omitted.players and after_omit.zones == omitted.zones and after_omit.target_id == "p1" and after_omit.turn.active_id == "p1" and after_omit.turn.counters == {"soldado_resuelto": 1}, "REG-036 omission preserves pool health allies and Target without pass")
	check(act(e, "avanzar_turno_ensayo").ok, "REG-036 own Target close omitted combat")
	for count: int in [3, 4]:
		e = make(count, "p2", "p1")
		check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "p3_aliado"}).ok, "REG-040 gasto previo 2")
		check(act(e, "resolver_combate", {"damage": 5, "target_order": []}).ok, "REG-040 resto íntegro por rival")
		var s: Dictionary = e.get_authority_snapshot()
		check(s.players[1].health == 7 and s.players[2].health == 5 and "soldado" in s.zones.p2_descarte.cards, "REG-040 ramas 3 y 5")
		e = make(count, "p2", "p1", false, "uno")
		check(act(e, "entrar_combate").ok and act(e, "resolver_combate", {"damage": 1, "target_order": []}).ok, "REG-040 rama insuficiente")
		s = e.get_authority_snapshot()
		check(s.players[1].health == 10 and "soldado" in s.zones.p2_juego.cards and not s.turn.counters.has("soldado_atacante"), "REG-037 sin parcial ni paso tras absorber")
	for count: int in [2, 3, 4]:
		e = make(count, "p2", null if count == 2 else "p2", false, "final")
		check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "soldado"}).ok, "REG-041 quitar protector")
		check(act(e, "resolver_combate", {"damage": 28, "target_order": ["p1"] if count == 4 else []}).ok, "REG-041 remanente y elección atacante")
		check(e.get_authority_snapshot().outcome.reason == "ultimo_superviviente" and e.get_authority_snapshot().target_id == null, "SOLD-02 final inmediato")
		reject(e, intent(e, "avanzar_turno_ensayo"))
		check(Play.new().restore_match("soldado_test", Source.new(e.export_authority_entry())).ok, "SOLD-03 final restaurable")
	e = make(4, "p2", "p3")
	check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "p4_aliado"}).ok, "REG-038 no protege otro rival; Target no restringe aliados")
	for kind: String in ["cloud", "riot", "derrotar_aliado", "usar_como_metal", "refrescar_metal"]:
		reject(e, intent(e, kind, {"instance_id": "soldado"}))
	for payload: Dictionary in [{"instance_id": "p1_oculta"}, {"instance_id": "p2_oculta"}, {"instance_id": "soldado", "damage": 1}, {"instance_id": "ajena"}]:
		reject(e, intent(e, "atacar_aliado", payload))
	var request: Dictionary = intent(e, "atacar_aliado", {"instance_id": "soldado"})
	request.expected_revision -= 1
	reject(e, request)
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}), "p3")
	reject(e, intent(e, "atacar_aliado", {"instance_id": "soldado"}), "intruso")
	request = intent(e, "atacar_aliado", {"instance_id": "soldado"})
	request.match_id = "otra"
	reject(e, request)
	e = make(3, "p2", "p2", false, "dos")
	check(act(e, "entrar_combate").ok and act(e, "atacar_aliado", {"instance_id": "soldado"}).ok and act(e, "resolver_combate", {"damage": 0, "target_order": []}).ok, "REG-039 absorbed damage has no health loss")
	check(e.get_authority_snapshot().players[1].health == 10 and e.get_authority_snapshot().turn.active_id == "p1", "REG-039 no target decision without health loss")
	reject(e, intent(e, "pasar_target", {"target_id": "p1"}), "p2")
	for invalid_kind: String in ["cloud", "other_defender"]:
		var corrupt: Dictionary = e.export_authority_entry()
		corrupt.snapshot.instances.soldado.definition_id = invalid_kind
		check(not Play.new().restore_match("soldado_test", Source.new(corrupt)).ok, "SOLD-03 unsupported content restore")
	var bad_mark: Dictionary = e.export_authority_entry()
	bad_mark.snapshot.instances.soldado.state.ability_uses["soldado_turno"] = 1
	check(not Play.new().restore_match("soldado_test", Source.new(bad_mark)).ok, "SOLD-03 forged activation mark")
	e = make(3, "p2", "p3")
	var view: Dictionary = e.get_view("p1")
	check(not view.zones.p2_mano.has("cards") and not view.has("authority") and not view.has("instances") and e.get_view("intruso").is_empty(), "SOLD-03 privacidad de mano RNG y recibos")
	check(view.zones.p2_juego.cards.any(func(c: Dictionary) -> bool: return c.instance_id == "soldado"), "SOLD-03 Defensor público")
	var bad: Dictionary = e.export_authority_entry()
	bad.profile_id = "otro"
	check(not Play.new().restore_match("soldado_test", Source.new(bad)).ok and not Play.new().load_authority_snapshot(e.get_authority_snapshot()).ok, "SOLD-03 perfil cerrado")
	if failures == 0:
		print("E3_SOLDADO_OK checks=", checks)
	quit(0 if failures == 0 else 1)
