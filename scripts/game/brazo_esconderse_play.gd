extends "res://scripts/game/game_engine.gd"
## Autoridad cerrada del ensayo. Nunca recibe snapshots desde una intención.
const Setup = preload("res://scripts/game/brazo_esconderse_setup.gd")
const Rules = preload("res://scripts/game/brazo_esconderse_rules.gd")
const LocalState = preload("res://scripts/game/local_competitive_state.gd")
const Catalog = preload("res://scripts/catalog/catalog_validator.gd")
const PROFILE: String = "brazo_esconderse_aislado_v1_snapshot8"
const REACTION_HASH: String = "c97a8fa25c2cf54ddaa9745ad7918c8f15e65b133eaf33934c7b17c53bad490a"
const DESCRIPTOR_HASH: String = "60691958fd2c0d587282959f4587c389a74a83ebab7c2e68df67ec2e0c72687b"
const KINDS: Array[String] = ["entrar_combate", "atacar_aliado", "reaccionar_esconderse"]
class SnapshotSource extends RefCounted:
	func latest(_match_id: String, _profile_id: String) -> Dictionary:
		return {}
var _identity: String = ""
var _supported: bool = false
var _preparation: Dictionary = {}
var _commands: Array = []
var _thread: int = OS.get_thread_caller_id()
var _busy: bool = false

func _init() -> void:
	var text: String = _descriptor_text()
	var reaction: String = _reaction_text()
	var reaction_document: Variant = JSON.parse_string(reaction)
	var document: Variant = JSON.parse_string(text)
	_supported = reaction.sha256_text() == REACTION_HASH and reaction_document is Dictionary and Catalog.new().validate(reaction_document).ok and text.sha256_text() == DESCRIPTOR_HASH and document is Dictionary and Catalog.new().validate(document).ok
	_identity = PROFILE + "_" + text.sha256_text() + "_" + reaction.sha256_text()
	super(Setup.definitions(), _identity)
	_state = LocalState.new(Setup.definitions(), _identity)

func is_supported() -> bool:
	return _supported

func profile_identity() -> String:
	return _identity

func _intact() -> bool:
	return _supported and _state._definitions == Setup.definitions() and _state._catalog_id == _identity and _identity == PROFILE + "_" + DESCRIPTOR_HASH + "_" + REACTION_HASH and _reaction_text().sha256_text() == REACTION_HASH and _descriptor_text().sha256_text() == DESCRIPTOR_HASH

static func _descriptor_text() -> String:
	# Git puede convertir LF a CRLF en un checkout Windows. La identidad conserva el contenido.
	return FileAccess.get_file_as_string("res://data/brazo_peltre.json").replace("\r\n", "\n")

static func _reaction_text() -> String:
	return FileAccess.get_file_as_string("res://data/esconderse.json").replace("\r\n", "\n")

func load_authority_snapshot(_document: Variant) -> Dictionary:
	return {"ok": false}

func prepare_match(match_id: String, count: int, owner: String, target: Variant, scenario: String = "normal", location: String = "mano", multiple: bool = false) -> Dictionary:
	if not _begin():
		return {"ok": false}
	var result: Dictionary = {"ok": false}
	if _intact() and get_authority_snapshot().is_empty() and Registry.valid_id(match_id):
		var initial: Dictionary = Setup.create(match_id, count, owner, target, scenario, location, multiple, _identity)
		if not initial.is_empty():
			result = _state.try_load(initial)
			if result.ok:
				_preparation = {"match_id": match_id, "count": count, "owner": owner, "target": target, "location": location, "scenario": scenario, "multiple": multiple}
	_busy = false
	return result

func submit(actor_id: String, input: Variant) -> Dictionary:
	if not _begin():
		return _reject("estado_invalido", 0)
	var result: Dictionary = _submit_closed(actor_id, input)
	_busy = false
	return result

func _submit_closed(actor: String, input: Variant) -> Dictionary:
	var current: Dictionary = get_authority_snapshot()
	var revision: int = current.get("revision", 0)
	if not _intact() or current.is_empty():
		return _reject("estado_invalido", revision)
	if not _actor_exists(current.players, actor):
		return _reject("identidad_no_autorizada", revision)
	var syntax: String = _check_syntax(input)
	if not syntax.is_empty():
		return _reject(syntax, revision)
	if input.match_id != current.match_id:
		return _reject("partida_incorrecta", revision)
	for internal_kind: String in _internal_actions():
		if input.tipo == internal_kind or input.action_id.begins_with(_internal_actions()[internal_kind]):
			return _reject("accion_no_soportada", revision)
	var canonical: String = canonical_intent(input)
	if canonical.length() > MAX_CANONICAL_LENGTH:
		return _reject("formato_invalido", revision)
	var receipts: Dictionary = current.authority.receipts.get(actor, {})
	if receipts.has(input.action_id):
		var old: Dictionary = receipts[input.action_id]
		return _accepted(input.action_id, old.revision_aplicada) if old.canonical == canonical else _reject("id_reutilizado", revision)
	if input.expected_revision != revision:
		return _reject("revision_obsoleta", revision)
	if input.tipo not in KINDS:
		return _reject("accion_no_soportada", revision)
	if revision == Registry.MAX_INT:
		return _reject("estado_invalido", revision)
	var candidate: Dictionary = current.duplicate(true)
	var error: String = Rules.apply(candidate, actor, input.tipo, input.payload)
	if not error.is_empty():
		return _reject(_public_error(error), revision)
	candidate.revision += 1
	if not candidate.authority.receipts.has(actor):
		candidate.authority.receipts[actor] = {}
	candidate.authority.receipts[actor][input.action_id] = {"canonical": canonical, "revision_aplicada": candidate.revision}
	if not _state.validate_candidate(candidate).ok:
		return _reject("estado_invalido", revision)
	if not _state.try_load(candidate).ok:
		return _reject("estado_invalido", revision)
	_commands.append({"actor": actor, "intent": input.duplicate(true)})
	return _accepted(input.action_id, candidate.revision)

func get_view(recipient_id: String) -> Dictionary:
	var view: Dictionary = super.get_view(recipient_id)
	if view.is_empty():
		return view
	var s: Dictionary = get_authority_snapshot()
	if not s.turn.counters.is_empty() and s.instances.esconderse.owner_id == recipient_id:
		view.resolution = {"kind": "reaccion", "pending_recipients": [recipient_id], "window_id": Rules.window_id(s), "ally_id": Rules.pending_ally(s), "instance_id": "esconderse", "options": ["usar", "pasar"]}
	return view

func export_authority_entry() -> Dictionary:
	return {"profile_id": _identity, "preparation": _preparation.duplicate(true), "commands": _commands.duplicate(true), "snapshot": get_authority_snapshot()}

func restore_match(match_id: String, source: Variant) -> Dictionary:
	if not _begin():
		return {"ok": false}
	var result: Dictionary = _restore(match_id, source)
	_busy = false
	return result

func _restore(match_id: String, source: Variant) -> Dictionary:
	if not _intact() or not get_authority_snapshot().is_empty() or not source is SnapshotSource:
		return {"ok": false}
	var entry: Dictionary = source.latest(match_id, _identity)
	if not Registry.exact_keys(entry, ["profile_id", "preparation", "commands", "snapshot"]) or not entry.profile_id is String or entry.profile_id != _identity or not entry.preparation is Dictionary or not entry.commands is Array or entry.commands.size() > 10000 or not entry.snapshot is Dictionary:
		return {"ok": false}
	var p: Dictionary = entry.preparation
	if not Registry.exact_keys(p, ["match_id", "count", "owner", "target", "location", "scenario", "multiple"]) or not p.match_id is String or p.match_id != match_id or not p.count is int or not p.owner is String or (p.target != null and not p.target is String) or not p.location is String or not p.scenario is String or not p.multiple is bool:
		return {"ok": false}
	var replay: RefCounted = get_script().new()
	if not replay.prepare_match(match_id, p.count, p.owner, p.target, p.scenario, p.location, p.multiple).ok:
		return {"ok": false}
	for command: Variant in entry.commands:
		if not command is Dictionary or not Registry.exact_keys(command, ["actor", "intent"]) or not command.actor is String or not command.intent is Dictionary:
			return {"ok": false}
		var before: int = replay.get_authority_snapshot().revision
		if not replay.submit(command.actor, command.intent).ok or replay.get_authority_snapshot().revision != before + 1:
			return {"ok": false}
	if replay.get_authority_snapshot() != entry.snapshot:
		return {"ok": false}
	var result: Dictionary = _state.try_load(entry.snapshot)
	if result.ok:
		_preparation = p.duplicate(true)
		_commands = entry.commands.duplicate(true)
	return result

func _begin() -> bool:
	if _busy or OS.get_thread_caller_id() != _thread:
		return false
	_busy = true
	return true
