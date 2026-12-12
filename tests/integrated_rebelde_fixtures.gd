extends RefCounted
## 70 fixtures E2 y doce cartas cotejadas; promoción exclusiva del ensayo.
const Base = preload("res://tests/integrated_trifulca_fixtures.gd")
const CARD: String = "mercado_08_f03_izquierda"

static func catalog() -> Dictionary:
	var result: Dictionary = Base.catalog()
	result.id_catalogo = "e3_rebelde_integrado_fixture"
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json"))
	if not document is Dictionary:
		return {}
	# La fuente de Infiltrarse ya identifica la misma hoja 8.
	var card: Dictionary = document.cartas[0].duplicate(true)
	card.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	result.cartas.append(card)
	return result

static func manifest() -> Dictionary:
	var result: Dictionary = Base.manifest()
	result.market_cards[result.market_cards.find("e2_mision")] = CARD
	return result

static func seats(count: int) -> Array:
	return Base.seats(count)
