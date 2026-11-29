extends SceneTree

const Validator = preload("res://scripts/catalog/catalog_validator.gd")
const F = preload("res://tests/trifulca_fixtures.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var document: Variant = F.draft(true)
	_expect(document is Dictionary, "JSON de Trifulca legible.")
	if not document is Dictionary:
		quit(1)
		return
	var validator: RefCounted = Validator.new()
	var result: Dictionary = validator.validate(document)
	if not result.ok: printerr(result)
	_expect(result["ok"] and document.version_esquema == 4, "Definición v4 estructuralmente válida con fuente local.")
	_expect(result["verified"].is_empty(), "Trifulca no aparece entre definiciones verificadas.")
	_expect(result["counts"] == {"muestra": 0, "borrador": 1, "verificada": 0}, "Una carta en borrador.")
	var card: Dictionary = document["cartas"][0]
	_expect(card["id"] == "mercado_05_f01_izquierda" and card["cantidad"] == 1 and card["coste_compra"] == 4, "Identidad, cantidad y coste cotejados.")
	_expect(card["metales"] == ["peltre", "estano"], "Pareja de metales cotejada.")
	_expect(card["habilidades"].size() == 2, "Primaria y Savant separados.")
	_expect(card.habilidades[0].condicion == {"op": "metal_asignado", "metales": ["peltre"]}, "Primaria ligada al peltre asignado.")
	_expect(card.habilidades[1].condicion == {"op": "esta_carta_como_metal", "metales": ["peltre", "estano"]}, "Savant ligado a esta carta como metal.")
	var primary: Array = card["habilidades"][0]["efectos"]
	_expect(primary.size() == 2 and primary[0]["op"] == "ganar" and primary[0]["recurso"] == "ataque" and primary[0]["cantidad"] == 3.0 and primary[1]["op"] == "ganar" and primary[1]["recurso"] == "recursos" and primary[1]["cantidad"] == 2.0, "Primaria conserva orden y cantidades.")
	var savant: Array = card["habilidades"][1]["efectos"]
	_expect(savant.size() == 1 and savant[0]["op"] == "ganar" and savant[0]["recurso"] == "ataque" and savant[0]["cantidad"] == 2.0, "Savant concede dos de combate separados.")
	var missing: Dictionary = document.duplicate(true)
	missing["fuentes"][0]["ruta"] = "res://evidencia_local/src_005/ausente.png"
	_expect(not validator.validate(missing)["ok"], "Fuente ausente rechazada.")
	var tampered: Dictionary = document.duplicate(true)
	tampered["fuentes"][0]["sha256"] = "0".repeat(64)
	_expect(not validator.validate(tampered)["ok"], "Huella alterada rechazada.")
	var old_version: Dictionary = document.duplicate(true)
	old_version["version_esquema"] = 2
	_expect(not validator.validate(old_version)["ok"], "v2 no admite el vinculo explicito de metal asignado.")
	for version: int in [1, 2, 3]:
		for ability_index: int in [0, 1]:
			var old: Dictionary = document.duplicate(true)
			old.version_esquema = version
			old.cartas[0].habilidades = [old.cartas[0].habilidades[ability_index]]
			_expect(not validator.validate(old).ok, "v%d rechaza vínculo v4 de habilidad %d" % [version, ability_index])
	if failures == 0:
		print("P08_TRIFULCA_CATALOG_OK: ", checks, " comprobaciones; ninguna habilidad ejecutada.")
	quit(0 if failures == 0 else 1)


func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("TRIFULCA_CATALOG_FAIL: " + message)
