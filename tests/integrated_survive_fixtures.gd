extends RefCounted
## Ensayo en memoria: conserva 82 copias, dos de Sobrevivir sustituyen fixtures.
const Base = preload("res://tests/integrated_combat_fixtures.gd")
const CARD: String = "mercado_01_f01_izquierda"

static func catalog() -> Dictionary:
	var result: Dictionary = Base.catalog()
	result.id_catalogo = "e3_sobrevivir_integrado_fixture"
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sobrevivir.json"))
	if not source is Dictionary:
		return {}
	result.fuentes.append(source.fuentes[0].duplicate(true))
	var card: Dictionary = source.cartas[0].duplicate(true)
	card.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	result.cartas.append(card)
	return result

static func manifest() -> Dictionary:
	var result: Dictionary = Base.manifest()
	result.market_cards[2] = CARD
	result.market_cards[3] = CARD
	return result

static func seats(count: int) -> Array:
	return Base.seats(count)
