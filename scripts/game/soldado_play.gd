extends "res://scripts/game/game_engine.gd"
## Autoridad de ensayo cerrada, sin entrada de snapshots desde clientes.
const Setup = preload("res://scripts/game/soldado_setup.gd")
const Rules = preload("res://scripts/game/soldado_rules.gd")
const Combat = preload("res://scripts/game/defender_combat.gd")
const LocalState = preload("res://scripts/game/local_competitive_state.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
const Funding = preload("res://scripts/game/funding_play.gd")
const PROFILE: String = "soldado_aislado_v1_snapshot8"
const MULTIPLE_PROFILE: String = "soldado_varios_defensores_aislado_v2_snapshot8"
const KINDS: Array[String] = ["jugar_soldado", "activar_soldado", "quemar_peltre", "entrar_combate", "atacar_aliado", "resolver_combate", "pasar_target", "avanzar_turno_ensayo"]
class SnapshotSource extends RefCounted:
	func latest(_match_id: String, _profile_id: String) -> Dictionary:
		return {}
var _multiple_defenders: bool = false
var _identity: String = ""
var _supported: bool = false
var _preparation: Dictionary = {}
var _commands: Array = []
var _submission: Dictionary = {}
var _actor: String = ""
var _thread: int = OS.get_thread_caller_id()
var _busy: bool = false

func _init() -> void:
	var text: String = FileAccess.get_file_as_string("res://data/soldado.json")
	var document: Variant = JSON.parse_string(text)
	if document is Dictionary:
		var checked: Dictionary = Catalog.new().validate(document)
		_supported = checked.ok and document.id_catalogo == "mistborn_es_soldado_perfil_aislado" and document.version_esquema == 5 and document.cartas.size() == 1 and _descriptor(document.cartas[0]) and document.fuentes.size() == 1 and document.fuentes[0].id == "src_005_mercado_5" and document.fuentes[0].tipo == "carta_fisica" and document.fuentes[0].ruta == "res://evidencia_local/src_005/e32/mercado.5.png" and document.fuentes[0].sha256 == "28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573"
	_identity = PROFILE + "_" + text.sha256_text()
	var handlers: Dictionary = {}
	for kind: String in KINDS:
		handlers[kind] = _apply.bind(kind)
	super(Setup.definitions(), _identity, handlers)
	_state = LocalState.new(Setup.definitions(), _identity)

func _descriptor(c: Dictionary) -> bool:
	return c.id == Combat.CARD and c.tipo == "aliado" and c.coste_compra == 3 and c.cantidad == 1 and c.metales == ["peltre"] and Funding._same_descriptor(c.rasgos, {"escudos": 2}) and c.vinculos == [] and c.fuentes == [{"id": "src_005_mercado_5", "localizador": "mercado.5.png, fila 1 derecha; cotejo E3.2"}] and c.revision.estado == "borrador" and Funding._same_descriptor(c.habilidades, [
		{"id": "peltre_combate", "momento": "metal_quemado", "condicion": {"op": "metales_quemados", "metales": ["peltre"]}, "limite_por_turno": 1, "efectos": [{"op": "ganar", "recurso": "ataque", "cantidad": 1, "objetivo": "propio"}]},
		{"id": "defensor_permanente", "momento": "continuo", "condicion": {"op": "siempre"}, "limite_por_turno": null, "efectos": [{"op": "pendiente", "nota": "Defensor permanente; perfil aislado por ID, sin ampliar contrato compartido."}]}])

func is_supported() -> bool:
	return _supported

func profile_identity() -> String:
	return _identity

func _intact() -> bool:
	return _supported and _state._definitions == Setup.definitions(_multiple_defenders) and _state._catalog_id == _identity and _identity == (MULTIPLE_PROFILE if _multiple_defenders else PROFILE) + "_" + FileAccess.get_file_as_string("res://data/soldado.json").sha256_text()

func load_authority_snapshot(_document: Variant) -> Dictionary:
	return {"ok": false}

func prepare_match(match_id: String, count: int, owner: String, target: Variant, in_hand: bool = false, scenario: String = "normal", multiple_defenders: bool = false) -> Dictionary:
	if not _begin():
		return {"ok": false}
	var result: Dictionary = _prepare(match_id, count, owner, target, in_hand, scenario, multiple_defenders)
	_busy = false
	return result

func _prepare(match_id: String, count: int, owner: String, target: Variant, in_hand: bool, scenario: String, multiple_defenders: bool) -> Dictionary:
	if not _intact() or not _state.get_snapshot().is_empty() or not Registry.valid_id(match_id):
		return {"ok": false}
	var identity: String = (MULTIPLE_PROFILE if multiple_defenders else PROFILE) + "_" + FileAccess.get_file_as_string("res://data/soldado.json").sha256_text()
	var initial: Dictionary = Setup.create(match_id, count, owner, target, in_hand, scenario, identity, multiple_defenders)
	if initial.is_empty():
		return {"ok": false}
	var candidate_state: RefCounted = LocalState.new(Setup.definitions(multiple_defenders), identity)
	var result: Dictionary = candidate_state.try_load(initial)
	if result.ok:
		_state = candidate_state
		_identity = identity
		_multiple_defenders = multiple_defenders
		_preparation = {"match_id": match_id, "count": count, "owner": owner, "target": target, "in_hand": in_hand, "scenario": scenario}
		if multiple_defenders:
			_preparation["multiple_defenders"] = true
	return result

func _apply(candidate: Dictionary, actor: String, payload: Dictionary, _rng: RandomNumberGenerator, kind: String) -> String:
	return Rules.apply(candidate, actor, kind, payload)

func submit(actor_id: String, input: Variant) -> Dictionary:
	if _busy or OS.get_thread_caller_id() != _thread:
		return _reject("estado_invalido", 0)
	_busy = true
	var before: Dictionary = get_authority_snapshot()
	var result: Dictionary = _reject("estado_invalido", before.get("revision", 0))
	if _intact() and not before.is_empty():
		_submission = input.duplicate(true) if input is Dictionary else {}
		_actor = actor_id
		result = super.submit(actor_id, input)
		if result.ok and get_authority_snapshot().revision > before.revision:
			_commands.append({"actor": actor_id, "intent": input.duplicate(true)})
	_submission = {}
	_actor = ""
	_busy = false
	return result

func _protected_fields(candidate: Dictionary, current: Dictionary) -> bool:
	if not super._protected_fields(candidate, current) or not _intact():
		return false
	var expected: Dictionary = current.duplicate(true)
	return Rules.apply(expected, _actor, _submission.tipo, _submission.payload).is_empty() and expected == candidate

func _candidate_error(candidate: Dictionary) -> String:
	return "" if candidate.authority.rng_state == get_authority_snapshot().authority.rng_state else "estado_invalido"

func export_authority_entry() -> Dictionary:
	return {"profile_id": _identity, "preparation": _preparation.duplicate(true), "commands": _commands.duplicate(true), "snapshot": get_authority_snapshot()}

func restore_match(match_id: String, source: Variant) -> Dictionary:
	if not _begin():
		return {"ok": false}
	var result: Dictionary = _restore(match_id, source)
	_busy = false
	return result

func _restore(match_id: String, source: Variant) -> Dictionary:
	if not _intact() or not _state.get_snapshot().is_empty() or not source is SnapshotSource:
		return {"ok": false}
	var requested_profile: String = _identity
	var entry: Dictionary = source.latest(match_id, requested_profile)
	var multiple_identity: String = MULTIPLE_PROFILE + "_" + FileAccess.get_file_as_string("res://data/soldado.json").sha256_text()
	if entry.is_empty():
		requested_profile = multiple_identity
		entry = source.latest(match_id, requested_profile)
	if not Registry.exact_keys(entry, ["profile_id", "preparation", "commands", "snapshot"]) or entry.profile_id != requested_profile or not entry.preparation is Dictionary or not entry.commands is Array or entry.commands.size() > 10000 or not entry.snapshot is Dictionary:
		return {"ok": false}
	var prep: Dictionary = entry.preparation
	var keys: Array = ["match_id", "count", "owner", "target", "in_hand", "scenario"]
	if prep.has("multiple_defenders"):
		keys.append("multiple_defenders")
		if not prep.multiple_defenders is bool:
			return {"ok": false}
	var multiple: bool = prep.get("multiple_defenders", false)
	if entry.profile_id != (multiple_identity if multiple else _identity):
		return {"ok": false}
	if not Registry.exact_keys(prep, keys) or prep.match_id != match_id or not prep.count is int or not prep.owner is String or (prep.target != null and not prep.target is String) or not prep.in_hand is bool or not prep.scenario is String:
		return {"ok": false}
	var replay: RefCounted = get_script().new()
	if not replay.prepare_match(match_id, prep.count, prep.owner, prep.target, prep.in_hand, prep.scenario, multiple).ok:
		return {"ok": false}
	for command: Variant in entry.commands:
		if not command is Dictionary or not Registry.exact_keys(command, ["actor", "intent"]) or not command.actor is String or not command.intent is Dictionary:
			return {"ok": false}
		var before: int = replay.get_authority_snapshot().revision
		if not replay.submit(command.actor, command.intent).ok or replay.get_authority_snapshot().revision != before + 1:
			return {"ok": false}
	if replay.get_authority_snapshot() != entry.snapshot:
		return {"ok": false}
	var candidate_state: RefCounted = LocalState.new(Setup.definitions(multiple), entry.profile_id)
	var loaded: Dictionary = candidate_state.try_load(entry.snapshot)
	if loaded.ok:
		_state = candidate_state
		_identity = entry.profile_id
		_multiple_defenders = multiple
		_preparation = prep.duplicate(true)
		_commands = entry.commands.duplicate(true)
	return loaded

func _begin() -> bool:
	if _busy or OS.get_thread_caller_id() != _thread:
		return false
	_busy = true
	return true
