extends SceneTree

const Validator = preload("res://scripts/catalog/catalog_validator.gd")
const SOURCE_HASH := "a33a249dee3271fbd88c2426e7eea72053990ccf8658c33fa448e84c17b5ee1d"
var failures: int = 0


func _initialize() -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json"))
	if not document is Dictionary:
		push_error("No se pudo leer el borrador de Rebelde.")
		quit(1)
		return
	var validator: RefCounted = Validator.new()
	var result: Dictionary = validator.validate(document)
	if not result.ok:
		push_error("Rebelde: " + str(result.errors))
		quit(1)
		return
	_expect(result.verified.is_empty() and result.cards.size() == 1, "Solo un borrador")
	_expect(document.version_esquema == 5 and document.fuentes.size() == 1
			and document.fuentes[0].sha256 == SOURCE_HASH, "Fuente de la hoja 8")
	var card: Dictionary = document.cartas[0]
	_expect(card.id == "mercado_08_f03_izquierda" and card.nombre == "Rebelde"
			and card.tipo == "aliado" and card.cantidad == 1 and card.coste_compra == 3,
			"Identidad y coste de Rebelde")
	_expect(card.revision.estado == "borrador" and card.ruta_imagen == null
			and not validator._has_pending(card), "Sin promoción ni operaciones pendientes")
	_expect(_matches_reading(card), "Defensa y habilidad cotejadas")
	if not _matches_reading(card):
		quit(1)
		return
	var invalid: Dictionary = document.duplicate(true)
	invalid.cartas[0].habilidades[0].limite_por_turno = 0
	var rejected: Dictionary = validator.validate(invalid)
	_expect(not rejected.ok and rejected.cards.is_empty() and rejected.verified.is_empty(),
			"Límite inválido sin catálogo parcial")
	var wrong: Dictionary = document.duplicate(true)
	wrong.cartas[0].habilidades[0].efectos[0].cantidad = 3
	_expect(validator.validate(wrong).ok and not _matches_reading(wrong.cartas[0]),
			"Una ganancia válida para el esquema puede diferir del cotejo")
	wrong = document.duplicate(true)
	wrong.cartas[0].habilidades[0].condicion.metales = ["acero"]
	_expect(not _matches_reading(wrong.cartas[0]), "No observa acero")
	wrong = document.duplicate(true)
	wrong.cartas[0].rasgos.escudos = 3
	_expect(not _matches_reading(wrong.cartas[0]), "No tiene Defensa 3")
	print("Rebelde: %d fallos." % failures)
	quit(1 if failures else 0)


func _matches_reading(card: Dictionary) -> bool:
	return card.rasgos == {"escudos": 2.0} and card.metales == ["zinc"] and card.habilidades == [{
		"id": "zinc_combate",
		"momento": "metal_quemado",
		"condicion": {"op": "metales_quemados", "metales": ["zinc"]},
		"limite_por_turno": 1.0,
		"efectos": [{"op": "ganar", "recurso": "ataque", "cantidad": 2.0, "objetivo": "propio"}]
	}]


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
