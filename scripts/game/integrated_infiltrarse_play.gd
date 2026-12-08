extends "res://scripts/game/integrated_informador_play.gd"
## Ensayo competitivo cerrado; el descriptor se promueve solo en memoria.
const INF_CARD: String = "mercado_08_f04_izquierda"
const INF_PROFILE: String = "e3_integrated_infiltrarse_v1_snapshot8"
const INF_HASH: String = "9afce81f035bf9ab608f985befac70cd733ff5e018df6fb44a2e16e680ad5aa7"
const INF_PRIMARY: String = "integrated_infiltrarse_primary_turn"
const INF_ADD: String = "integrated_infiltrarse_add_turn"

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["jugar_infiltrarse"] = _play_infiltrarse
	_handlers["activar_infiltrarse"] = _additional_infiltrarse

static func _infiltrarse_text() -> String:
	return FileAccess.get_file_as_string("res://data/infiltrarse.json").replace("\r\n", "\n")

func _expected_identity() -> String:
	return INF_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _infiltrarse_text().sha256_text()]).sha256_text()

func _closed_content() -> bool:
	return _infiltrarse_text().sha256_text() == INF_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 14
	counts[INF_CARD] = 1
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != INF_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_infiltrarse_text())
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

func _play_card(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("instance_id"), {}).get("definition_id") == INF_CARD:
		return "accion_ilegal"
	return super._play_card(state, owner, payload, rng)

func _owned_infiltrarse(state: Dictionary, owner: String, id: Variant, kind: String) -> bool:
	return Registry.valid_id(id) and state.turn.phase == "libre" and state.instances.get(id, {}).get("owner_id") == owner \
		and state.instances[id].definition_id == INF_CARD and id in zone(state, kind, owner).cards

func _play_infiltrarse(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen"]) or not Registry.valid_id(payload.instance_id) \
		or not payload.aplicar is bool or not payload.origen is Dictionary:
		return "formato_invalido"
	if not _owned_infiltrarse(state, owner, payload.instance_id, "mano"):
		return "accion_ilegal"
	if payload.aplicar:
		if payload.origen.get("id") == payload.instance_id:
			return "accion_ilegal"
		var error: String = _burn(state, owner, "bronce", payload.origen)
		if not error.is_empty():
			return error
		if not _gain(Funding._funding_player(state, owner), 2, 2, 0, 0):
			return "estado_invalido"
		state.instances[payload.instance_id].state.ability_uses[INF_PRIMARY] = state.turn.number
	elif not payload.origen.is_empty():
		return "formato_invalido"
	_move(state, owner, payload.instance_id)
	return ""

func _additional_infiltrarse(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "origen"]) or not Registry.valid_id(payload.instance_id) or not payload.origen is Dictionary:
		return "formato_invalido"
	if not _owned_infiltrarse(state, owner, payload.instance_id, "juego") or payload.origen.get("id") == payload.instance_id:
		return "accion_ilegal"
	var card: Dictionary = state.instances[payload.instance_id]
	if card.state.ability_uses.get(INF_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(INF_ADD, 0) == state.turn.number:
		return "accion_ilegal"
	# _burn exige una ficha sin usar o una carta aún en mano: la fuente anterior
	# ya consumida no puede satisfacer esta segunda asignación, ni tras refresco.
	var error: String = _burn(state, owner, "bronce", payload.origen)
	if not error.is_empty():
		return error
	if not _gain(Funding._funding_player(state, owner), 0, 1, 2, 0):
		return "estado_invalido"
	card.state.ability_uses[INF_ADD] = state.turn.number
	return ""

func _purchase_primary(state: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == INF_CARD:
		return "" if _gain(Funding._funding_player(state, owner), 2, 2, 0, 0) else "estado_invalido"
	return super._purchase_primary(state, owner, definition)

func _dispatch(state: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"jugar_infiltrarse": return _play_infiltrarse(state, owner, payload, rng)
		"activar_infiltrarse": return _additional_infiltrarse(state, owner, payload, rng)
	return super._dispatch(state, owner, kind, payload, rng)
