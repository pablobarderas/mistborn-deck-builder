extends RefCounted
## Ensayo en memoria: 73 fixtures E2 y nueve cartas cotejadas, solo en memoria.
const Base = preload("res://tests/integrated_lanzamonedas_fixtures.gd")
const CARD: String = "mercado_06_f04_izquierda"

static func catalog() -> Dictionary:
	var result: Dictionary = Base.catalog()
	result.id_catalogo = "e3_informador_integrado_fixture"
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/informador.json"))
	if not document is Dictionary:
		return {}
	if not result.fuentes.any(func(source: Dictionary) -> bool: return source.id == document.fuentes[0].id):
		result.fuentes.append(document.fuentes[0].duplicate(true))
	var card: Dictionary = document.cartas[0].duplicate(true)
	card.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	result.cartas.append(card)
	return result

static func manifest() -> Dictionary:
	var result: Dictionary = Base.manifest()
	var replaced: int = 0
	for index: int in result.market_cards.size():
		if result.market_cards[index] == "e2_mision" and replaced < 1:
			result.market_cards[index] = CARD
			replaced += 1
	return result

static func seats(count: int) -> Array:
	return Base.seats(count)
