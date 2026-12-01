extends RefCounted
## Copia técnica E2 con dos aliados cotejados, promocionados solo en memoria.
const Base = preload("res://tests/local_competitive_fixtures.gd")
const Soldado: String = "mercado_05_f01_derecha"
const Brazo: String = "mercado_02_f04_derecha"
const SOURCES: Array[String] = ["res://data/soldado.json", "res://data/brazo_peltre.json"]

static func catalog() -> Dictionary:
	var result: Dictionary = Base.catalog()
	result.id_catalogo = "e3_combate_integrado_fixture"
	for path: String in SOURCES:
		var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not document is Dictionary:
			return {}
		result.fuentes.append(document.fuentes[0].duplicate(true))
		var card: Dictionary = document.cartas[0].duplicate(true)
		# La Defensa se ejecuta desde rasgos.escudos en este perfil; no se
		# promociona la operación pendiente del descriptor de autoría.
		card.habilidades.remove_at(1)
		card.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
		result.cartas.append(card)
	return result

static func manifest() -> Dictionary:
	var result: Dictionary = Base.manifest()
	result.market_cards[0] = Soldado
	result.market_cards[1] = Brazo
	return result

static func seats(count: int) -> Array:
	return Base.seats(count)
