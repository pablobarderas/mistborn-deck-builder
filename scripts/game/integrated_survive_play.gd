extends "res://scripts/game/integrated_combat_play.gd"
## Perfil local cerrado: Sobrevivir y Defensores en la misma autoridad.
const CARD: String = "mercado_01_f01_izquierda"
const SURVIVE_PROFILE: String = "e3_integrated_survive_v1_snapshot8"
const SURVIVE_DESCRIPTOR_HASH: String = "f7db06ef2043b13302ff0ddf5c2e92bc217b9f65a22a47d7a10c68b3b1fa2579"
const PRIMARY_MARK: String = "sobrevivir_primaria_turno"
const ADD_MARK: String = "sobrevivir_adicional_turno"

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["jugar_sobrevivir"] = _play_survive
	_handlers["activar_sobrevivir"] = _additional

func _expected_identity() -> String:
	return SURVIVE_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _catalog, _manifest, _survive_descriptor_digest()]).sha256_text()

static func _survive_descriptor_digest() -> String:
	return FileAccess.get_file_as_string("res://data/sobrevivir.json").replace("\r\n", "\n").sha256_text()

func _closed_content() -> bool:
	return _survive_descriptor_digest() == SURVIVE_DESCRIPTOR_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_monedas = 19
	counts.e2_equilibrio = 19
	counts[CARD] = 2
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sobrevivir.json"))
	if not document is Dictionary or not Catalog.new().validate(document).ok:
		return false
	var expected: Dictionary = document.cartas[0].duplicate(true)
	expected.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	if not Funding._same_descriptor(definition, expected):
		return false
	for source: Dictionary in _catalog.fuentes:
		if source.id == document.fuentes[0].id:
			return Funding._same_descriptor(source, document.fuentes[0])
	return false

func _play_card(candidate: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	var id: Variant = payload.get("instance_id")
	if id is String and candidate.instances.get(id, {}).get("definition_id") == CARD:
		return "accion_ilegal"
	return super._play_card(candidate, owner, payload, rng)

func _owned_survive(candidate: Dictionary, owner: String, payload: Dictionary, zone_kind: String) -> Dictionary:
	if candidate.turn.phase != "libre" or not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen"] if zone_kind == "mano" else ["instance_id", "origen"]) or not Registry.valid_id(payload.instance_id) or not payload.origen is Dictionary:
		return {}
	var card: Dictionary = candidate.instances.get(payload.instance_id, {})
	if card.get("owner_id") != owner or card.get("definition_id") != CARD or payload.instance_id not in zone(candidate, zone_kind, owner).cards:
		return {}
	return card

func _play_survive(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	var card: Dictionary = _owned_survive(candidate, owner, payload, "mano")
	if card.is_empty() or not payload.aplicar is bool:
		return "accion_ilegal"
	if payload.aplicar:
		if payload.origen.get("id") == payload.instance_id:
			return "accion_ilegal"
		var error: String = _burn(candidate, owner, "peltre", payload.origen)
		if not error.is_empty():
			return error
		if not _gain(Funding._funding_player(candidate, owner), 0, 0, 0, 3):
			return "estado_invalido"
		card.state.ability_uses[PRIMARY_MARK] = candidate.turn.number
	elif not payload.origen.is_empty():
		return "formato_invalido"
	_move(candidate, owner, payload.instance_id)
	return ""

func _additional(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	var card: Dictionary = _owned_survive(candidate, owner, payload, "juego")
	if card.is_empty() or card.state.ability_uses.get(PRIMARY_MARK, 0) != candidate.turn.number or card.state.ability_uses.get(ADD_MARK, 0) == candidate.turn.number or payload.origen.get("id") == payload.instance_id:
		return "accion_ilegal"
	var error: String = _burn(candidate, owner, "peltre", payload.origen)
	if not error.is_empty():
		return error
	if not _gain(Funding._funding_player(candidate, owner), 0, 0, 0, 4):
		return "estado_invalido"
	card.state.ability_uses[ADD_MARK] = candidate.turn.number
	return ""

func _purchase_primary(candidate: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == CARD:
		return "" if _gain(Funding._funding_player(candidate, owner), 0, 0, 0, 3) else "estado_invalido"
	return super._purchase_primary(candidate, owner, definition)

func _dispatch(candidate: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"jugar_sobrevivir": return _play_survive(candidate, owner, payload, rng)
		"activar_sobrevivir": return _additional(candidate, owner, payload, rng)
	return super._dispatch(candidate, owner, kind, payload, rng)
