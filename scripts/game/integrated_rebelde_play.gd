extends "res://scripts/game/integrated_trifulca_play.gd"
## Ensayo competitivo con una Rebelde. La fuente de la hoja 8 ya está en Infiltrarse.
const REB_CARD := Rebelde.CARD
const REB_MARK := Rebelde.MARK
const REB_PROFILE := Rebelde.INTEGRATED_PROFILE
const REB_HASH := Rebelde.HASH


func _expected_identity() -> String:
	var parts := [super._expected_identity(), _descriptor_text("rebelde").sha256_text()]
	return REB_PROFILE + "_" + Funding._canonical_content(parts).sha256_text()


func _closed_content() -> bool:
	return _descriptor_text("rebelde").sha256_text() == REB_HASH and super._closed_content()


func _market_counts() -> Dictionary:
	var counts := super._market_counts()
	counts.e2_mision = 12
	counts[REB_CARD] = 1
	return counts


func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != REB_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_descriptor_text("rebelde"))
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
	# Rechazo uniforme antes de distinguir el tipo de una instancia ajena.
	var card := _owned_ally(state, owner, payload)
	if card.is_empty():
		return "accion_ilegal"
	if card.definition_id != REB_CARD:
		return super._activate_ally(state, owner, payload, rng)
	if state.catalog_id != _identity:
		return "estado_invalido"
	return Rebelde.activate_normal(state, owner, payload)


func _purchase_primary(state: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == REB_CARD:
		return "" if _gain(Funding._funding_player(state, owner), 0, 2, 0, 0) else "estado_invalido"
	return super._purchase_primary(state, owner, definition)
