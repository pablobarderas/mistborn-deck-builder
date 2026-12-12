extends "res://scripts/game/integrated_rebelde_play.gd"
## Ensayo competitivo con dos copias de Mataneblinos. La fuente de la hoja 8 ya está en Infiltrarse.
const MAT_CARD := DefenderCombat.MAT_CARD
const MAT_PROFILE := DefenderCombat.MAT_PROFILE
const MAT_HASH := "46372ffad8b963f4f1176de15cc95d010f857541bf063983b23343e4d0a5d0bf"


func _expected_identity() -> String:
	var parts := [super._expected_identity(), _descriptor_text("mataneblinos").sha256_text()]
	return MAT_PROFILE + "_" + Funding._canonical_content(parts).sha256_text()


func _closed_content() -> bool:
	return _descriptor_text("mataneblinos").sha256_text() == MAT_HASH and super._closed_content()


func _market_counts() -> Dictionary:
	var counts := super._market_counts()
	counts.e2_mision = 10
	counts[MAT_CARD] = 2
	return counts


func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != MAT_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_descriptor_text("mataneblinos"))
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


func _activate_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	# La protección es continua. No existe una activación de metal para esta carta.
	if _owned_ally(state, owner, payload).get("definition_id") == MAT_CARD:
		return "accion_ilegal"
	return super._activate_ally(state, owner, payload, rng)


func _buy(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	# DUD-011: no resolver una primaria solo continua fuera de juego.
	if payload.get("nivel_ii") == true and payload.get("instance_id") in zone(state, "mercado", null).cards \
			and state.instances[payload.instance_id].definition_id == MAT_CARD:
		return "accion_ilegal"
	return super._buy(state, owner, payload, rng)


func _attack_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	var id: String = payload.instance_id
	if state.instances.get(id, {}).get("definition_id") != MAT_CARD:
		return super._attack_ally(state, owner, payload, rng)
	if state.turn.phase != "combate" or not state.turn.counters.is_empty() or not _legal_info_ally(state, owner, id):
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	var cost := DefenderCombat.defense(MAT_CARD)
	if player.turn_resources.ataque < cost:
		return "accion_ilegal"
	player.turn_resources.ataque -= cost
	DefenderCombat.defeat(state, id)
	return ""
