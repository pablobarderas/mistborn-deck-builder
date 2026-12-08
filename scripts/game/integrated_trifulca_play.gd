extends "res://scripts/game/integrated_infiltrarse_play.gd"
## Ensayo competitivo cerrado; el descriptor se promueve solo en memoria.
const TRI_CARD: String = "mercado_05_f01_izquierda"
const TRI_PROFILE: String = "e3_integrated_trifulca_v1_snapshot9"
const TRI_HASH: String = "26794af49a4ac8244219f3f99c5bf6271572f97e9370dcbd9811283c16dc4313"

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["jugar_trifulca"] = _play_trifulca

static func _trifulca_text() -> String:
	return FileAccess.get_file_as_string("res://data/trifulca.json").replace("\r\n", "\n")

func _expected_identity() -> String:
	return TRI_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _trifulca_text().sha256_text()]).sha256_text()

func _closed_content() -> bool:
	return _trifulca_text().sha256_text() == TRI_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 13
	counts[TRI_CARD] = 1
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != TRI_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_trifulca_text())
	if not document is Dictionary or not Catalog.new().validate(document).ok:
		return false
	var expected: Dictionary = document.cartas[0].duplicate(true)
	expected.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	if not Funding._same_descriptor(definition, expected):
		return false
	# La misma fuente fisica ya esta registrada por Soldado con otra descripcion.
	# Solo se normaliza ese metadato; los demas campos deben coincidir completos.
	var soldier: Variant = JSON.parse_string(_descriptor_text("soldado"))
	if not soldier is Dictionary:
		return false
	var expected_source: Dictionary = document.fuentes[0].duplicate(true)
	expected_source.descripcion = soldier.fuentes[0].descripcion
	if not Funding._same_descriptor(expected_source, soldier.fuentes[0]):
		return false
	for source: Dictionary in _catalog.fuentes:
		if source.id == document.fuentes[0].id:
			return Funding._same_descriptor(source, expected_source)
	return false

func _play_card(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("instance_id"), {}).get("definition_id") == TRI_CARD:
		return "accion_ilegal"
	return super._play_card(state, owner, payload, rng)

func _owned_trifulca(state: Dictionary, owner: String, id: Variant, kind: String) -> bool:
	return Registry.valid_id(id) and state.turn.phase == "libre" and state.instances.get(id, {}).get("owner_id") == owner \
		and state.instances[id].definition_id == TRI_CARD and id in zone(state, kind, owner).cards

func _play_trifulca(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen"]) or not Registry.valid_id(payload.instance_id) \
		or not payload.aplicar is bool or not payload.origen is Dictionary:
		return "formato_invalido"
	if not _owned_trifulca(state, owner, payload.instance_id, "mano"):
		return "accion_ilegal"
	if payload.aplicar:
		if payload.origen.get("id") == payload.instance_id:
			return "accion_ilegal"
		var error: String = _burn(state, owner, "peltre", payload.origen)
		if not error.is_empty():
			return error
		if not _gain(Funding._funding_player(state, owner), 2, 3, 0, 0):
			return "estado_invalido"
	elif not payload.origen.is_empty():
		return "formato_invalido"
	_move(state, owner, payload.instance_id)
	return ""

func _purchase_primary(state: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == TRI_CARD:
		return "" if _gain(Funding._funding_player(state, owner), 2, 3, 0, 0) else "estado_invalido"
	return super._purchase_primary(state, owner, definition)

func _dispatch(state: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"jugar_trifulca": return _play_trifulca(state, owner, payload, rng)
	return super._dispatch(state, owner, kind, payload, rng)

func _burn(state: Dictionary, owner: String, metal: String, origin: Dictionary) -> String:
	var fuel: Dictionary = state.instances.get(origin.get("id"), {})
	var savant: bool = origin.get("tipo") == "carta" and fuel.get("definition_id") == TRI_CARD and metal in ["peltre", "estano"]
	var apply: bool = true
	var source: Dictionary = origin.duplicate(true)
	if origin.has("aplicar_savant"):
		if not Registry.exact_keys(origin, ["tipo", "id", "aplicar_savant"]) or not origin.aplicar_savant is bool:
			return "formato_invalido"
		if not savant:
			return "accion_ilegal"
		apply = origin.aplicar_savant
		source.erase("aplicar_savant")
	var error: String = super._burn(state, owner, metal, source)
	if not error.is_empty():
		return error
	if savant and apply and not _gain(Funding._funding_player(state, owner), 0, 2, 0, 0):
		return "estado_invalido"
	return ""
