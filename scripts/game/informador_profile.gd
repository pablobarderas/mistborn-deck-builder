extends "res://scripts/game/sequence_registry.gd"
## Ensayo cerrado de Informador. No admite contenido al producto ni ejecuta JSON.
## Dos plazas y primer turno; no implementa limpieza, Riot ni declaración de Atium.

const CatalogValidator = preload("res://scripts/catalog/catalog_validator.gd")
const Descriptor = preload("res://scripts/game/funding_play.gd")
const CARD: String = "mercado_06_f04_izquierda"
const SOURCE: String = "src_005_mercado_6_local"
const SOURCE_SHA: String = "2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96"
const CATALOG: String = "mistborn_es_informador_perfil_aislado"
const PROGRAM: String = "informador_peek_v1"
const OCCURRENCE: String = "informador_turn_1"
const ACTION: String = "activar_informador"
const SCHEMA: int = 15
const ENGINE: String = "e3-informador-isolated-1/godot-4.7.2"
const MARK: String = "informador_turn"
const MISSION_MARK: String = "informador_mision"
var _catalog: Dictionary = {}
var _content: Dictionary = {}
var _identity: String = ""


func _init(catalog: Dictionary) -> void:
	_catalog = catalog.duplicate(true)
	var checked: Dictionary = CatalogValidator.new().validate(catalog)
	if checked.ok and _supported_catalog(catalog):
		_content = checked.cards.duplicate(true)
		_identity = _fingerprint(catalog)
	var context: Dictionary = BASE_CONTEXT.duplicate()
	context.merge({"deck_binding": "id", "top_id": "id", "mission_before": "int"})
	super({"operations": {
		"gain": {"params": {}, "validate_params": _empty_params, "execute": _gain},
		"peek": {"params": {}, "validate_params": _empty_params, "offer": _offer,
			"auto_empty": _auto_empty, "execute": _confirm}
	}, "programs": {PROGRAM: {"steps": [
		{"step_id": "mission", "operation": "gain", "params": {}},
		{"step_id": "confirm", "operation": "peek", "params": {}}
	], "context": context, "scope": _scope, "allow_null_source": false, "binding": _binding.bind(_identity)}}})


func supported() -> bool:
	return not _identity.is_empty() and is_valid() and _fingerprint(_catalog) == _identity


func definitions() -> Dictionary:
	return _content.duplicate(true)


func snapshot_profile() -> Dictionary:
	return {"schema_version": SCHEMA, "engine_version": ENGINE + "/" + _identity}


func accepts_snapshot(state: Dictionary) -> bool:
	if not supported() or state.catalog_id != CATALOG or state.mode != "competitivo" \
		or state.player_order != ["p1", "p2"] or state.lifecycle != "en_curso" \
		or state.turn.number != 1 or state.turn.active_id != "p1" or state.turn.phase != "libre":
		return false
	var source: Dictionary = _source(state)
	if source.is_empty():
		return false
	var closes: Dictionary = state.authority.completed_sequences
	if closes.size() > 1:
		return false
	for close: Dictionary in closes.values():
		if close.program_id != PROGRAM or close.occurrence_id != OCCURRENCE \
			or close.owner_id != "p1" or close.turn_number != 1:
			return false
	var used: bool = state.resolution != null or not closes.is_empty()
	if state.resolution != null and (not closes.is_empty() or state.resolution.program_id != PROGRAM):
		return false
	if used:
		return _eligible(state, source.instance_id) and _marks_valid(source, _owner(state).turn_resources.mision)
	return source.state.ability_uses.is_empty() and source.state.flags.is_empty()


func start(state: Dictionary, actor: String, payload: Dictionary) -> Variant:
	if not exact_keys(payload, ["instance_id"]) or not valid_id(payload.instance_id):
		return "formato_invalido"
	if not supported() or not accepts_snapshot(state):
		return "estado_invalido"
	if actor != "p1" or not _eligible(state, payload.instance_id) \
		or state.resolution != null or not state.authority.completed_sequences.is_empty():
		return "accion_ilegal"
	var mission: int = _owner(state).turn_resources.mision
	if mission == MAX_INT:
		return "estado_invalido"
	var deck: Dictionary = _zone(state, "mazo", "p1")
	return {"program_id": PROGRAM, "source_id": payload.instance_id, "recipients": [actor],
		"context": {"owner_id": actor, "turn_number": 1, "entry_phase": "libre",
			"occurrence_id": OCCURRENCE, "deck_binding": _fingerprint(deck.cards),
			"top_id": "none" if deck.cards.is_empty() else deck.cards.back(), "mission_before": mission}}


static func _binding(state: Dictionary, resolution: Dictionary, identity: String) -> bool:
	var context: Dictionary = resolution.context
	if identity.is_empty() or state.version_motor != ENGINE + "/" + identity \
		or not _eligible(state, resolution.source_id) or context.occurrence_id != OCCURRENCE \
		or context.owner_id != "p1" or context.turn_number != 1 or context.entry_phase != "libre" \
		or context.mission_before < 0 or context.mission_before == MAX_INT:
		return false
	var source: Dictionary = state.instances[resolution.source_id]
	var cursor: int = resolution.get("cursor", 0)
	var mission: int = _owner(state).turn_resources.mision
	if cursor == 0:
		if mission != context.mission_before or not source.state.ability_uses.is_empty() or not source.state.flags.is_empty():
			return false
	elif mission != context.mission_before + 1 or not _marks_valid(source, mission):
		return false
	var deck: Dictionary = _zone(state, "mazo", "p1")
	var top: String = context.top_id
	var matches: bool = context.deck_binding == _fingerprint(deck.cards) \
		and (top == "none" if deck.cards.is_empty() else top == deck.cards.back())
	if cursor > 1 and not matches:
		var eliminated: Dictionary = _zone(state, "eliminadas", null)
		var reconstructed: Array = deck.cards.duplicate()
		reconstructed.append(top)
		matches = top in eliminated.cards and context.deck_binding == _fingerprint(reconstructed)
	return matches


static func _gain(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var source: Dictionary = _source(state)
	var player: Dictionary = _owner(state)
	if not selected.is_empty() or source.is_empty() or not source.state.ability_uses.is_empty() \
		or player.turn_resources.mision != context.mission_before or context.mission_before == MAX_INT:
		return false
	player.turn_resources.mision += 1
	source.state.ability_uses = {MARK: 1, MISSION_MARK: player.turn_resources.mision}
	return true


static func _offer(state: Dictionary, context: Dictionary, _params: Dictionary) -> Dictionary:
	var deck: Dictionary = _zone(state, "mazo", context.owner_id)
	if deck.is_empty() or context.deck_binding != _fingerprint(deck.cards):
		return {}
	if deck.cards.is_empty():
		return {"kind": "eleccion", "recipients": [context.owner_id], "options": [], "min": 0, "max": 0}
	if state.instances[deck.cards.back()].owner_id != context.owner_id:
		return {}
	return {"kind": "eleccion", "recipients": [context.owner_id], "options": ["conservar", "eliminar"], "min": 1, "max": 1}


static func _auto_empty(state: Dictionary, context: Dictionary, _params: Dictionary) -> bool:
	return _zone(state, "mazo", context.owner_id).cards.is_empty()


static func _confirm(state: Dictionary, context: Dictionary, params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var offer: Dictionary = _offer(state, context, params)
	if selected.is_empty() and offer.get("options") == []:
		return true
	if offer.is_empty() or selected.size() != 1 or selected[0] not in offer.options:
		return false
	if selected[0] == "conservar":
		return true
	var deck: Dictionary = _zone(state, "mazo", context.owner_id)
	var eliminated: Dictionary = _zone(state, "eliminadas", null)
	if deck.is_empty() or eliminated.is_empty() or deck.cards.is_empty() or eliminated.cards.size() >= 10000:
		return false
	var id: String = deck.cards.back()
	if state.instances[id].owner_id != context.owner_id:
		return false
	deck.cards.pop_back()
	eliminated.cards.append(id)
	return true


static func _eligible(state: Dictionary, id: Variant) -> bool:
	var source: Dictionary = _source(state)
	return not source.is_empty() and source.instance_id == id and source.owner_id == "p1" \
		and id in _zone(state, "juego", "p1").cards and _owner(state).burned.get("laton", 0) > 0


static func _source(state: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for instance: Dictionary in state.instances.values():
		if instance.definition_id == CARD:
			if not result.is_empty():
				return {}
			result = instance
	return result


static func _marks_valid(source: Dictionary, mission: int) -> bool:
	return source.state.ability_uses == {MARK: 1, MISSION_MARK: mission} and source.state.flags.is_empty()


static func _zone(state: Dictionary, kind: String, holder: Variant) -> Dictionary:
	for zone: Dictionary in state.zones.values():
		if zone.kind == kind and zone.holder_id == holder:
			return zone
	return {}


static func _owner(state: Dictionary) -> Dictionary:
	for player: Dictionary in state.players:
		if player.player_id == "p1":
			return player
	return {}


static func _scope(_state: Dictionary, _context: Dictionary) -> Array:
	return ["p1"]


static func _empty_params(params: Dictionary) -> bool:
	return params.is_empty()


static func _fingerprint(value: Variant) -> String:
	return "binding_" + JSON.stringify(value).sha256_text()


static func _supported_catalog(catalog: Dictionary) -> bool:
	if catalog.version_esquema != 5 or catalog.id_catalogo != CATALOG or catalog.idioma != "es" \
		or catalog.fuentes.size() != 1 or catalog.cartas.size() != 1:
		return false
	var source: Dictionary = catalog.fuentes[0]
	var card: Dictionary = catalog.cartas[0]
	if source.id != SOURCE or source.tipo != "carta_fisica" or source.sha256 != SOURCE_SHA \
		or card.id != CARD or card.nombre != "Informador" or card.tipo != "aliado" or card.cantidad != 1 \
		or card.coste_compra != 3 or card.metales != ["laton"] or not Descriptor._same_descriptor(card.rasgos, {"escudos": 2}) \
		or card.vinculos != [] or card.revision.estado != "borrador" or not card.revision.idioma_verificado \
		or card.fuentes.size() != 1 or card.fuentes[0].id != SOURCE:
		return false
	return Descriptor._same_descriptor(card.habilidades, [{"id": "laton_mision_cima", "momento": "metal_quemado",
		"condicion": {"op": "metales_quemados", "metales": ["laton"]}, "limite_por_turno": 1,
		"efectos": [
			{"op": "ganar", "recurso": "mision", "cantidad": 1, "objetivo": "propio"},
			{"op": "decidir_cima_propia", "objetivo": "propio", "origen": "mazo", "posicion": "cima", "opciones": ["conservar", "eliminar"], "destino_eliminar": "eliminadas", "visibilidad": "privada", "reciclar": false}
		]}])
