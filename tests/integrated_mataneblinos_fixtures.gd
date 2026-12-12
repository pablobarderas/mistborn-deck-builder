extends RefCounted
## 68 fixtures E2 y catorce cartas cotejadas; promoción exclusiva del ensayo.
const Base = preload("res://tests/integrated_rebelde_fixtures.gd")
const CARD: String = "mercado_08_f02_derecha"

static func catalog() -> Dictionary:
	var result: Dictionary = Base.catalog()
	result.id_catalogo = "e3_mataneblinos_integrado_fixture"
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/mataneblinos.json"))
	if not document is Dictionary:
		return {}
	# La fuente de Infiltrarse ya identifica la misma hoja 8.
	var card: Dictionary = document.cartas[0].duplicate(true)
	card.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	result.cartas.append(card)
	return result

static func manifest() -> Dictionary:
	var result: Dictionary = Base.manifest()
	for copy: int in 2:
		result.market_cards[result.market_cards.find("e2_mision")] = CARD
	return result

static func seats(count: int) -> Array:
	return Base.seats(count)
