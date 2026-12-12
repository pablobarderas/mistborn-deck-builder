extends SceneTree

const Validator = preload("res://scripts/catalog/catalog_validator.gd")
var checks: int = 0
var failures: int = 0
var base: Dictionary


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(20.0).timeout.connect(func() -> void:
		push_error("P06: tiempo máximo de prueba excedido.")
		quit(1))
	base = JSON.parse_string(FileAccess.get_file_as_string("res://data/cartas.json"))
	var validator: RefCounted = Validator.new()
	var good: Dictionary = validator.validate(base)
	_expect(good["ok"], "Catálogo migrado válido.")
	_expect(good["cards"].size() == 2 and good["verified"].is_empty(), "Dos muestras, cero cartas verificadas.")
	_expect(good["counts"] == {"muestra": 2, "borrador": 0, "verificada": 0}, "Conteo de estados.")
	_expect(good["warnings"].size() == 4, "Aviso de imagen y revisión por muestra.")
	var cases: Array[Dictionary] = [
		{"path": ["version_esquema"], "value": 6, "field": "version_esquema"},
		{"path": ["version_esquema"], "value": "1", "field": "version_esquema"},
		{"path": ["idioma"], "value": "en", "field": "idioma"},
		{"path": ["cartas"], "value": [], "field": "cartas"},
		{"path": ["cartas", 0, "id"], "value": "Con espacio", "field": ".id"},
		{"path": ["cartas", 1, "id"], "value": "moneda_de_cobre", "field": "duplicado"},
		{"path": ["cartas", 0, "cantidad"], "value": 0, "field": "cantidad"},
		{"path": ["cartas", 0, "cantidad"], "value": 1.5, "field": "cantidad"},
		{"path": ["cartas", 0, "coste_compra"], "value": -1, "field": "coste_compra"},
		{"path": ["cartas", 0, "coste_compra"], "value": true, "field": "coste_compra"},
		{"path": ["cartas", 0, "resumen", "ataque"], "value": "3", "field": "ataque"},
		{"path": ["cartas", 0, "tipo"], "value": "desconocido", "field": ".tipo"},
		{"path": ["cartas", 0, "metales"], "value": ["cobre", "cobre"], "field": "metales"},
		{"path": ["cartas", 0, "metales"], "value": ["plata"], "field": "metales"},
		{"path": ["cartas", 0, "ruta_imagen"], "value": "res://assets/cartas/vieja.png", "field": "ruta_imagen"},
		{"path": ["cartas", 0, "ruta_imagen"], "value": "res://assets/images/../secreto.png", "field": "ruta_imagen"},
		{"path": ["cartas", 0, "ruta_imagen"], "value": "res://assets/images/ejecutable.gd", "field": "ruta_imagen"},
		{"path": ["cartas", 0, "fuentes", 0, "id"], "value": "NO-EXISTE", "field": "fuentes.id"},
		{"path": ["fuentes", 0, "ruta"], "value": "res://no_existe.pdf", "field": ".ruta"},
		{"path": ["fuentes", 0, "url"], "value": "http://example.org", "field": ".url"},
		{"path": ["fuentes", 0, "url"], "value": {}, "field": ".url"},
		{"path": ["fuentes", 0, "tipo"], "value": {}, "field": ".tipo"},
		{"path": ["cartas", 0, "metales"], "value": [{}], "field": "metales"},
		{"path": ["cartas", 0, "revision", "estado"], "value": {}, "field": "estado"},
		{"path": ["cartas", 0, "rasgos"], "value": {"posiciones_limpieza": [{}]}, "field": "posiciones_limpieza"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "elegir", "min": {}, "max": 1, "opciones": [[{"op": "sin_efecto"}]]}], "field": "elección"},
		{"path": ["cartas", 0, "vinculos"], "value": ["ausente"], "field": "vinculos"},
		{"path": ["cartas", 0, "vinculos"], "value": ["moneda_de_cobre"], "field": "vinculos"},
		{"path": ["cartas", 0, "rasgos"], "value": {"escudos": -1}, "field": "escudos"},
		{"path": ["cartas", 0, "rasgos"], "value": {"posiciones_limpieza": [1, 7]}, "field": "posiciones_limpieza"},
		{"path": ["cartas", 0, "rasgos"], "value": {"posiciones_limpieza": [1, 1]}, "field": "posiciones_limpieza"},
		{"path": ["cartas", 0, "habilidades", 0, "momento"], "value": "inexistente", "field": "momento"},
		{"path": ["cartas", 0, "habilidades", 0, "limite_por_turno"], "value": 0, "field": "limite_por_turno"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [], "field": "efectos"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "ejecutar_script", "ruta": "malicioso.gd"}], "field": ".op"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "ganar", "recurso": "recursos", "cantidad": -1, "objetivo": "propio"}], "field": "cantidad"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "ganar", "recurso": "salud", "cantidad": 1, "objetivo": "propio"}], "field": "recurso"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "robar", "cantidad": 1, "objetivo": "inventado"}], "field": "objetivo"},
		{"path": ["cartas", 0, "habilidades", 0, "efectos"], "value": [{"op": "elegir", "min": 2, "max": 1, "opciones": [[{"op": "pendiente", "nota": "falta"}]]}], "field": "elección"},
		{"path": ["cartas", 0, "habilidades", 0, "condicion"], "value": {"op": "metales_quemados", "metales": []}, "field": "metales"},
		{"path": ["cartas", 0, "habilidades", 0, "condicion"], "value": {"op": "todas", "condiciones": []}, "field": "condiciones"},
		{"path": ["cartas", 0, "revision", "estado"], "value": "lista", "field": "estado"},
		{"path": ["cartas", 0, "revision", "idioma_verificado"], "value": "true", "field": "idioma_verificado"},
		{"path": ["cartas", 0, "revision", "estado"], "value": "verificada", "field": "revision"}
	]
	for test_case: Dictionary in cases:
		var document: Dictionary = base.duplicate(true)
		_replace_field(document, test_case["path"], test_case["value"])
		_assert_rejected(validator.validate(document), test_case["field"])
	var unknown: Dictionary = base.duplicate(true)
	unknown["cartas"][0]["coste_comrpa"] = 3
	_assert_rejected(validator.validate(unknown), "coste_comrpa")
	_assert_rejected(validator.validate([]), "objeto")
	_assert_rejected(validator.validate({}), "version_esquema")
	var deep: Dictionary = {"op": "siempre"}
	for index: int in 10:
		deep = {"op": "todas", "condiciones": [deep]}
	var nested: Dictionary = base.duplicate(true)
	nested["cartas"][0]["habilidades"][0]["condicion"] = deep
	_assert_rejected(validator.validate(nested), "profundidad")
	# Recorrer tipos inesperados en campos de carta sin excepciones del validador.
	for field: String in base["cartas"][0]:
		if field in ["cantidad", "coste_compra", "ruta_imagen"]:
			continue
		var malformed: Dictionary = base.duplicate(true)
		malformed["cartas"][0][field] = null
		_assert_rejected(validator.validate(malformed), field)
	await _positive_cases(validator)
	_mission_point_cases(validator)
	_metal_link_cases(validator)
	_initial_content_cases(validator)
	_esconderse_reaction_model_cases(validator)
	_atium_action_cases(validator)
	_permanent_defender_cases(validator)
	_infiltrarse_structured_model_cases(validator)
	_asesinar_structured_model_cases(validator)
	_lanzamonedas_structured_model_cases(validator)
	_informador_structured_model_cases(validator)
	var database: Node = root.get_node("Database")
	_expect(database.is_loaded and database.get_verified_definitions().is_empty(), "Autoload filtra muestras.")
	var definition: Dictionary = database.get_definition("kelsier")
	definition["revision"]["estado"] = "verificada"
	definition["nombre"] = "MODIFICADO"
	_expect(database.get_definition("kelsier")["nombre"] == "Kelsier", "Copia profunda impide mutar definición.")
	var exposed: Dictionary = database.cartas
	exposed.clear()
	_expect(database.cartas.size() == 2, "Vista heredada también devuelve copia.")
	var invalid_path: String = "res://tmp/test-fixtures/catalog_invalid.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tmp/test-fixtures"))
	var file: FileAccess = FileAccess.open(invalid_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(unknown))
	file.close()
	print("FALLO ESPERADO: esquema inválido del catálogo.")
	_expect(not database.load_cards(invalid_path), "Cargador rechaza error estructural.")
	_expect(database.cartas.is_empty() and database.counts.is_empty() and database.catalog_warnings.is_empty(), "Rechazo atómico limpia estado y avisos.")
	_expect("coste_comrpa" in database.last_error and invalid_path in database.last_error, "Diagnóstico de archivo/campo.")
	_expect(database.load_cards(), "Recuperación con catálogo válido.")
	var large_path: String = "res://tmp/test-fixtures/catalog_too_large.json"
	file = FileAccess.open(large_path, FileAccess.WRITE)
	file.store_string(" ".repeat(4194305))
	file.close()
	print("FALLO ESPERADO: catálogo por encima del límite técnico.")
	_expect(not database.load_cards(large_path), "Límite de bytes comprobado antes del parseo.")
	_expect("4 MiB" in database.last_error, "Diagnóstico de límite técnico.")
	_expect(database.load_cards(), "Recuperación tras archivo demasiado grande.")
	if failures == 0:
		print("P06_CATALOG_OK: ", checks, " comprobaciones de contrato; ningún efecto ejecutado.")
	quit(0 if failures == 0 else 1)


func _mission_point_cases(validator: RefCounted) -> void:
	# Descriptor ficticio: valida forma, nunca admite la carta Perseguir al producto.
	var document: Dictionary = base.duplicate(true)
	document["version_esquema"] = 3
	var card: Dictionary = document["cartas"][0]
	card["tipo"] = "accion"
	card["habilidades"][0]["momento"] = "al_jugar"
	var point: Dictionary = {"op": "ganar", "recurso": "mision", "cantidad": 2, "objetivo": "propio"}
	card["habilidades"][0]["efectos"] = [point, {"op": "ganar", "recurso": "recursos", "cantidad": 2, "objetivo": "propio"}]
	_expect(validator.validate(document)["ok"], "v3 reserva puntos y recursos en orden sin ejecutar efectos.")
	var savant: Dictionary = document.duplicate(true)
	savant["cartas"][0]["habilidades"][0]["momento"] = "metal_quemado"
	_expect(validator.validate(savant)["ok"], "v3 admite reserva por ruta de metal separada.")
	var nested: Dictionary = document.duplicate(true)
	nested["cartas"][0]["habilidades"][0]["efectos"] = [{"op": "elegir", "min": 1, "max": 1, "opciones": [[point]]}]
	_expect(validator.validate(nested)["ok"], "v3 conserva contexto en efectos anidados.")
	for version: int in [1, 2]:
		var legacy: Dictionary = document.duplicate(true)
		legacy["version_esquema"] = version
		_assert_rejected(validator.validate(legacy), ".recurso")
	for invalid_type: String in ["aliado", "funding"]:
		var wrong_type: Dictionary = document.duplicate(true)
		wrong_type["cartas"][0]["tipo"] = invalid_type
		_assert_rejected(validator.validate(wrong_type), ".recurso")
	var mission_type: Dictionary = document.duplicate(true)
	mission_type["cartas"][0]["tipo"] = "mision"
	_assert_rejected(validator.validate(mission_type), ".habilidades")
	for invalid_moment: String in ["al_comprar", "al_entrenar", "reaccion", "continuo"]:
		var wrong_moment: Dictionary = document.duplicate(true)
		wrong_moment["cartas"][0]["habilidades"][0]["momento"] = invalid_moment
		_assert_rejected(validator.validate(wrong_moment), ".recurso")
	for invalid_point: Dictionary in [
		{"op": "ganar", "recurso": "mision", "cantidad": 0, "objetivo": "propio"},
		{"op": "ganar", "recurso": "mision", "cantidad": 2, "objetivo": "rival"},
		{"op": "ganar", "recurso": "mision", "cantidad": 2, "objetivo": "propio", "pista": "mision"},
	]:
		var malformed: Dictionary = document.duplicate(true)
		malformed["cartas"][0]["habilidades"][0]["efectos"] = [invalid_point]
		_assert_rejected(validator.validate(malformed), "efectos")
	for version: int in [1, 2, 3]:
		for wrong_resource: Variant in [{}, [], 2, false]:
			var malformed_resource: Dictionary = document.duplicate(true)
			malformed_resource["version_esquema"] = version
			malformed_resource["cartas"][0]["habilidades"][0]["efectos"] = [{"op": "ganar", "recurso": wrong_resource, "cantidad": 1, "objetivo": "propio"}]
			_assert_rejected(validator.validate(malformed_resource), ".recurso")
	for wrong_target: Variant in [{}, [], 2, false]:
		var malformed_target: Dictionary = document.duplicate(true)
		malformed_target["cartas"][0]["habilidades"][0]["efectos"] = [{"op": "ganar", "recurso": "mision", "cantidad": 1, "objetivo": wrong_target}]
		_assert_rejected(validator.validate(malformed_target), ".objetivo")
	var no_physical: Dictionary = document.duplicate(true)
	no_physical["fuentes"][0]["tipo"] = "reglamento"
	no_physical["cartas"][0]["revision"] = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_assert_rejected(validator.validate(no_physical), ".fuentes")
	_expect(validator.validate(base)["ok"], "Recarga de v1 tras rechazos v3.")


func _positive_cases(validator: RefCounted) -> void:
	var draft: Dictionary = base.duplicate(true)
	draft["cartas"][0]["revision"]["estado"] = "borrador"
	draft["cartas"][0]["tipo"] = "sin_clasificar"
	draft["cartas"][0]["cantidad"] = null
	draft["cartas"][0]["resumen"] = {"recurso": null, "ataque": null}
	draft["cartas"][0]["ruta_imagen"] = "res://assets/images/pendiente.png"
	var report: Dictionary = validator.validate(draft)
	_expect(report["ok"] and report["verified"].is_empty(), "Borrador con dudas y cantidades pendientes admitido solo como trabajo.")
	_expect(report["warnings"].size() == 4, "Imagen ausente avisa sin invalidar borrador.")
	# Fixture estructural de test: no es una transcripción oficial.
	var reviewed: Dictionary = base.duplicate(true)
	reviewed["fuentes"][0]["tipo"] = "reglamento"
	reviewed["fuentes"][0]["ruta"] = "res://docs/referencias/fuentes/MistbornRulebook_V1.pdf"
	var card: Dictionary = reviewed["cartas"][0]
	card["tipo"] = "accion"
	card["revision"] = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	card["vinculos"] = []
	card["habilidades"][0]["momento"] = "al_jugar"
	card["habilidades"][0]["condicion"] = {"op": "metales_quemados", "metales": ["cobre"]}
	card["habilidades"][0]["efectos"] = [
		{"op": "ganar", "recurso": "recursos", "cantidad": 1, "objetivo": "propio"},
		{"op": "elegir", "min": 0, "max": 1, "opciones": [
			[{"op": "robar", "cantidad": 1, "objetivo": "propio"}],
			[{"op": "curar", "cantidad": 1, "objetivo": "propio"}]
		]}
	]
	card["ruta_imagen"] = "res://assets/images/mist_background.svg"
	report = validator.validate(reviewed)
	_expect(report["ok"] and report["verified"].size() == 1, "Fixture de declaración revisada pasa requisitos estructurales.")
	_expect(report["verified"]["moneda_de_cobre"]["habilidades"][0]["efectos"][0]["op"] == "ganar", "Se conserva orden de efectos.")
	var invalid_review: Dictionary = reviewed.duplicate(true)
	invalid_review["cartas"][0]["vinculos"] = ["kelsier"]
	_assert_rejected(validator.validate(invalid_review), "vinculos")
	invalid_review = reviewed.duplicate(true)
	invalid_review["cartas"][0]["cantidad"] = null
	_assert_rejected(validator.validate(invalid_review), "cantidad")
	invalid_review = reviewed.duplicate(true)
	invalid_review["cartas"][0]["habilidades"][0]["efectos"].append({"op": "pendiente", "nota": "falta contraste"})
	_assert_rejected(validator.validate(invalid_review), "revision")
	invalid_review = reviewed.duplicate(true)
	invalid_review["cartas"][0]["tipo"] = "adversario"
	_assert_rejected(validator.validate(invalid_review), "escudos")
	var tracks: Dictionary = reviewed.duplicate(true)
	tracks["cartas"][0]["tipo"] = "dominacion"
	tracks["cartas"][0]["coste_compra"] = null
	tracks["cartas"][0]["habilidades"] = []
	tracks["cartas"][0]["rasgos"] = {"recorridos": [
		{"id": "cara_a", "casillas": [{"id": "uno", "efectos": [{"op": "sin_efecto"}]}]},
		{"id": "cara_b", "casillas": [{"id": "dos", "efectos": [{"op": "pendiente", "nota": "falta"}]}]}
	]}
	_assert_rejected(validator.validate(tracks), "revision")
	tracks["cartas"][0]["rasgos"]["recorridos"][1]["casillas"][0]["efectos"] = [{"op": "sin_efecto"}]
	_expect(validator.validate(tracks)["ok"], "Recorridos de dos caras y casilla sin efecto representables.")
	var linked_samples: Dictionary = base.duplicate(true)
	linked_samples["cartas"][0]["vinculos"] = ["kelsier"]
	_expect(validator.validate(linked_samples)["ok"], "Referencias válidas entre definiciones de trabajo.")
	for effects: Array in [
		[{"op": "danar", "cantidad": 2, "objetivo": "rival"}],
		[{"op": "avanzar", "pista": "entrenamiento", "cantidad": 1, "objetivo": "propio"}],
		[{"op": "mover_carta", "origen": "mano", "destino": "descarte", "cantidad": 1, "objetivo": "propio"}],
		[{"op": "refrescar_metal", "metal": "cobre", "cantidad": 1, "objetivo": "propio"}]
	]:
		var family: Dictionary = reviewed.duplicate(true)
		family["cartas"][0]["habilidades"][0]["efectos"] = effects
		_expect(validator.validate(family)["ok"], "Familia estructurada admitida sin ejecutar.")
	var packed: PackedScene = load("res://scenes/CardPreview.tscn") as PackedScene
	var view: Control = packed.instantiate() as Control
	root.add_child(view)
	view.set_card(card)
	_expect(view.get_node("Content/Kind").text == "DEFINICIÓN REVISADA", "Vista distingue revisión de muestra.")
	_expect(view.get_node("Content/ImageNote").text == "Ilustración del catálogo", "Ilustración existente se muestra.")
	view.set_card(base["cartas"][0])
	_expect(view.get_node("Content/Kind").text == "CONTENIDO DE PRUEBA", "Vista recupera etiqueta de muestra.")
	_expect(view.get_node("Content/ImageNote").text == "Ilustración pendiente", "Ausencia de arte conserva sustituto.")
	view.queue_free()
	await process_frame


func _metal_link_cases(validator: RefCounted) -> void:
	for operation: String in ["metal_asignado", "esta_carta_como_metal"]:
		var document: Dictionary = base.duplicate(true)
		document.version_esquema = 4
		var card: Dictionary = document.cartas[0]
		card.tipo = "accion"
		card.metales = ["cobre", "bronce"]
		var ability: Dictionary = card.habilidades[0]
		ability.momento = "al_jugar" if operation == "metal_asignado" else "metal_quemado"
		ability.condicion = {"op": operation, "metales": ["bronce"]}
		ability.efectos = [{"op": "ganar", "recurso": "mision", "cantidad": 1, "objetivo": "propio"}]
		_expect(validator.validate(document).ok, "v4 admite vínculo explícito y reserva mision: " + operation)
		for version: int in [1, 2, 3]:
			var old: Dictionary = document.duplicate(true)
			old.version_esquema = version
			_assert_rejected(validator.validate(old), "condicion")
		for metals: Array in [[], ["bronce", "bronce"], ["atium"], [false], ["plata"]]:
			var invalid: Dictionary = document.duplicate(true)
			invalid.cartas[0].habilidades[0].condicion.metales = metals
			_assert_rejected(validator.validate(invalid), "metales")
		var unprinted: Dictionary = document.duplicate(true)
		unprinted.cartas[0].habilidades[0].condicion.metales = ["acero"]
		if operation == "esta_carta_como_metal":
			_assert_rejected(validator.validate(unprinted), "metales")
		else:
			_expect(validator.validate(unprinted).ok, "metal asignado describe el requisito de la primaria")
		var extra: Dictionary = document.duplicate(true)
		extra.cartas[0].habilidades[0].condicion.instancia = "cliente"
		_assert_rejected(validator.validate(extra), "instancia")
		for moment: String in ["metal_quemado" if operation == "metal_asignado" else "al_jugar", "inicio_turno"]:
			var invalid: Dictionary = document.duplicate(true)
			invalid.cartas[0].habilidades[0].momento = moment
			_assert_rejected(validator.validate(invalid), "condicion")
		var wrong_type: Dictionary = document.duplicate(true)
		wrong_type.cartas[0].tipo = "aliado"
		_assert_rejected(validator.validate(wrong_type), "condicion")


func _initial_content_cases(validator: RefCounted) -> void:
	# Fixtures de gramática: no transcriben cartas ni ejecutan sus capacidades.
	var point: Dictionary = {"op": "ganar", "recurso": "mision", "cantidad": 2, "objetivo": "propio"}
	for card_type: String in ["entrenamiento", "personaje"]:
		var moment: String = "al_jugar" if card_type == "entrenamiento" else "metal_quemado"
		var document: Dictionary = _initial_content_fixture(card_type, moment)
		document.cartas[0].habilidades[0].efectos = [point]
		var snapshot: Dictionary = document.duplicate(true)
		var report: Dictionary = validator.validate(document)
		_expect(report.ok and report.verified.is_empty(), "v5 admite misión propia estructural en " + card_type)
		_expect(document == snapshot, "Validación v5 conserva el descriptor sin ejecutar efectos.")
		for version: int in [1, 2, 3, 4]:
			var legacy: Dictionary = document.duplicate(true)
			legacy.version_esquema = version
			_assert_rejected(validator.validate(legacy), ".recurso")
		for wrong_moment: String in Validator.MOMENTS:
			if wrong_moment == moment:
				continue
			var wrong: Dictionary = document.duplicate(true)
			wrong.cartas[0].habilidades[0].momento = wrong_moment
			_assert_rejected(validator.validate(wrong), ".recurso")
		for target: Variant in ["jugador", "oponente", "oponentes", "rival", "adversario", "aliado", {}, [], false, 1]:
			var wrong: Dictionary = document.duplicate(true)
			wrong.cartas[0].habilidades[0].efectos[0].objetivo = target
			_assert_rejected(validator.validate(wrong), ".efectos")
		var nested: Dictionary = document.duplicate(true)
		nested.cartas[0].habilidades[0].efectos = [{"op": "elegir", "min": 0, "max": 1, "opciones": [[point]]}]
		_expect(validator.validate(nested).ok, "v5 mantiene permiso de misión en elección anidada: " + card_type)
		nested.cartas[0].habilidades[0].momento = "al_comprar"
		_assert_rejected(validator.validate(nested), ".recurso")
	for card_type: String in Validator.TYPES:
		if card_type in ["accion", "entrenamiento", "personaje"]:
			continue
		for moment: String in ["al_jugar", "metal_quemado"]:
			var wrong: Dictionary = _initial_content_fixture(card_type, moment)
			wrong.cartas[0].habilidades[0].efectos = [point]
			_assert_rejected(validator.validate(wrong), ".habilidades" if card_type == "mision" else ".recurso")
	_initial_training_link_cases(validator, point)
	_initial_atium_condition_cases(validator)
	_expect(validator.validate(base).ok, "v1 sigue cargando después de los casos v5.")


func _initial_content_fixture(card_type: String, moment: String) -> Dictionary:
	var document: Dictionary = base.duplicate(true)
	document.version_esquema = 5
	var card: Dictionary = document.cartas[0]
	card.tipo = card_type
	card.metales = ["cobre", "bronce"]
	card.habilidades[0].momento = moment
	card.habilidades[0].condicion = {"op": "siempre"}
	card.habilidades[0].efectos = [{"op": "sin_efecto"}]
	return document


func _initial_training_link_cases(validator: RefCounted, point: Dictionary) -> void:
	var document: Dictionary = _initial_content_fixture("entrenamiento", "al_jugar")
	document.cartas[0].habilidades[0].condicion = {"op": "metal_asignado", "metales": ["bronce"]}
	document.cartas[0].habilidades[0].efectos = [point]
	_expect(validator.validate(document).ok, "v5 Training vincula su primaria a un metal de su pareja y reserva misión.")
	for metal: String in ["cobre", "bronce"]:
		var own: Dictionary = document.duplicate(true)
		own.cartas[0].habilidades[0].condicion.metales = [metal]
		_expect(validator.validate(own).ok, "Training admite cualquiera de sus metales: " + metal)
	for version: int in [1, 2, 3, 4]:
		var legacy: Dictionary = document.duplicate(true)
		legacy.version_esquema = version
		legacy.cartas[0].habilidades[0].efectos = [{"op": "sin_efecto"}]
		_assert_rejected(validator.validate(legacy), ".condicion")
	for metals: Variant in [[], ["cobre", "cobre"], ["acero"], ["cobre", "acero"], ["atium"], ["plata"], [false], null, {}]:
		var wrong: Dictionary = document.duplicate(true)
		wrong.cartas[0].habilidades[0].condicion.metales = metals
		_assert_rejected(validator.validate(wrong), ".condicion.metales")
	for metals: Array in [[], ["bronce"], ["cobre", "bronce", "acero"], ["cobre", "atium"], ["cobre", "cobre"]]:
		var wrong: Dictionary = document.duplicate(true)
		wrong.cartas[0].metales = metals
		_assert_rejected(validator.validate(wrong), ".metales")
	for moment: String in Validator.MOMENTS:
		if moment == "al_jugar":
			continue
		var wrong: Dictionary = document.duplicate(true)
		wrong.cartas[0].habilidades[0].momento = moment
		_assert_rejected(validator.validate(wrong), ".condicion")
	var wrong_operation: Dictionary = document.duplicate(true)
	wrong_operation.cartas[0].habilidades[0].momento = "metal_quemado"
	wrong_operation.cartas[0].habilidades[0].condicion.op = "esta_carta_como_metal"
	_assert_rejected(validator.validate(wrong_operation), ".condicion")
	for card_type: String in Validator.TYPES:
		if card_type in ["accion", "entrenamiento"]:
			continue
		var wrong: Dictionary = document.duplicate(true)
		wrong.cartas[0].tipo = card_type
		_assert_rejected(validator.validate(wrong), ".habilidades" if card_type == "mision" else ".condicion")
	var nested: Dictionary = document.duplicate(true)
	nested.cartas[0].habilidades[0].condicion = {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["cobre"]}]}
	_expect(validator.validate(nested).ok, "Training conserva vínculo propio en condiciones anidadas.")
	nested.cartas[0].habilidades[0].condicion.condiciones[0].metales = ["acero"]
	_assert_rejected(validator.validate(nested), ".condiciones.metales")
	# v4 permitía a una acción requerir un metal distinto de su ampolla; v5 lo conserva.
	var action: Dictionary = document.duplicate(true)
	action.cartas[0].tipo = "accion"
	action.cartas[0].habilidades[0].condicion.metales = ["acero"]
	_expect(validator.validate(action).ok, "v5 conserva semántica de metal_asignado de acción v4.")


func _initial_atium_condition_cases(validator: RefCounted) -> void:
	var document: Dictionary = _initial_content_fixture("personaje", "metal_quemado")
	document.cartas[0].habilidades[0].condicion = {"op": "metales_quemados", "metales": ["atium"]}
	_expect(validator.validate(document).ok, "v5 permite Atium en disparador de personaje.")
	var all_metals: Dictionary = document.duplicate(true)
	all_metals.cartas[0].habilidades[0].condicion.metales = Validator.METALS + ["atium"]
	_expect(validator.validate(all_metals).ok, "Condición de personaje admite ocho metales ordinarios más Atium.")
	for version: int in [1, 2, 3, 4]:
		var legacy: Dictionary = document.duplicate(true)
		legacy.version_esquema = version
		_assert_rejected(validator.validate(legacy), ".condicion.metales")
	for card_type: String in Validator.TYPES:
		for moment: String in Validator.MOMENTS:
			if card_type == "personaje" and moment == "metal_quemado":
				continue
			var wrong: Dictionary = document.duplicate(true)
			wrong.cartas[0].tipo = card_type
			wrong.cartas[0].habilidades[0].momento = moment
			_assert_rejected(validator.validate(wrong), ".habilidades" if card_type == "mision" else ".condicion.metales")
	for metals: Variant in [[], ["atium", "atium"], ["plata"], [false], null, {}]:
		var wrong: Dictionary = document.duplicate(true)
		wrong.cartas[0].habilidades[0].condicion.metales = metals
		_assert_rejected(validator.validate(wrong), ".condicion")
	for card_type: String in ["personaje", "accion", "entrenamiento"]:
		var printed_atium: Dictionary = document.duplicate(true)
		printed_atium.cartas[0].tipo = card_type
		printed_atium.cartas[0].metales = ["atium"]
		_assert_rejected(validator.validate(printed_atium), ".metales")
	var refresh_atium: Dictionary = document.duplicate(true)
	refresh_atium.cartas[0].habilidades[0].efectos = [{"op": "refrescar_metal", "metal": "atium", "cantidad": 1, "objetivo": "propio"}]
	_assert_rejected(validator.validate(refresh_atium), ".efectos[0].metal")
	var nested: Dictionary = document.duplicate(true)
	nested.cartas[0].habilidades[0].condicion = {"op": "alguna", "condiciones": [{"op": "metales_quemados", "metales": ["atium"]}]}
	_expect(validator.validate(nested).ok, "Atium conserva contexto de personaje en condiciones anidadas.")
	nested.cartas[0].tipo = "entrenamiento"
	_assert_rejected(validator.validate(nested), ".condiciones.metales")


func _esconderse_reaction_model_cases(validator: RefCounted) -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/esconderse.json"))
	_expect(document is Dictionary, "Descriptor Esconderse es JSON válido.")
	if not document is Dictionary:
		return
	var card: Dictionary = document.cartas[0]
	_expect(card.revision.estado == "borrador" and card.habilidades.size() == 3, "Esconderse conserva borrador con tres rutas.")
	_expect(validator.validate(document).ok, "Primaria, reacción y Savant estructurados válidos.")
	var reviewed: Dictionary = document.duplicate(true)
	reviewed.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	var report: Dictionary = validator.validate(reviewed)
	_expect(report.ok and report.verified.has(card.id), "Copia verificada de ensayo sin pendientes estructurales.")
	for change: Dictionary in [
		{"field": "condicion", "value": {"op": "derrota_aliado_pendiente", "nota": "extra"}, "error": ".condicion"},
		{"field": "condicion", "value": {"op": "siempre"}, "error": ".efectos"},
		{"field": "efectos", "value": [{"op": "evitar_derrota", "objetivo": "jugador"}], "error": ".objetivo"},
		{"field": "efectos", "value": [{"op": "evitar_derrota", "objetivo": "aliado", "cantidad": 1}], "error": ".efectos"},
		{"field": "efectos", "value": [{"op": "evitar_derrota", "objetivo": "aliado"}, {"op": "curar", "cantidad": 1, "objetivo": "propio"}], "error": ".efectos"},
	]:
		var malformed: Dictionary = document.duplicate(true)
		malformed.cartas[0].habilidades[1][change.field] = change.value
		_assert_rejected(validator.validate(malformed), change.error)
	for moment: String in ["al_jugar", "al_comprar", "metal_quemado"]:
		var wrong_moment: Dictionary = document.duplicate(true)
		wrong_moment.cartas[0].habilidades[1].momento = moment
		_assert_rejected(validator.validate(wrong_moment), ".condicion.op")
	for card_type: String in ["aliado", "entrenamiento"]:
		var wrong_type: Dictionary = document.duplicate(true)
		wrong_type.cartas[0].tipo = card_type
		_assert_rejected(validator.validate(wrong_type), ".condicion.op")
	var legacy: Dictionary = document.duplicate(true)
	legacy.version_esquema = 4
	_assert_rejected(validator.validate(legacy), ".condicion.op")



func _atium_action_cases(validator: RefCounted) -> void:
	var doc: Dictionary
	for sample: Array in [
		["equilibrio", "mercado_01_f03_izquierda", 4, 4],
		["conservar", "mercado_02_f03_derecha", 5, 2],
		["ruina", "mercado_08_f03_derecha", 1, 7],
	]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % sample[0]))
		if not parsed is Dictionary:
			_expect(false, "Documento de Atium ilegible.")
			return
		doc = parsed
		var report: Dictionary = validator.validate(doc)
		_expect(report.ok and report.verified.is_empty() and report.cards.size() == 1, "Acción v5: " + sample[0])
		if not report.ok:
			push_error(str(report.errors))
			return
		var card: Dictionary = doc.cartas[0]
		_expect(doc.version_esquema == 5 and card.id == sample[1] and card.cantidad == 1
				and card.coste_compra == 8 and card.tipo == "accion" and card.revision.estado == "borrador"
				and card.metales == ["atium"] and not validator._has_pending(card), "Identidad de " + sample[0])
		var primary: Dictionary = card.habilidades[0]
		_expect(card.habilidades.size() == 1 and primary.momento == "al_jugar"
				and primary.condicion == {"op": "metal_asignado", "metales": ["atium"]}
				and primary.limite_por_turno == null, "Una asignación de Atium sin Savant")
		_expect(primary.efectos.size() == 2 and primary.efectos[0].cantidad == sample[2]
				and primary.efectos[0].recurso == "mision" and primary.efectos[1].cantidad == sample[3]
				and primary.efectos[1].recurso == "ataque", "Ganancias cotejadas de " + sample[0])
		var copy: Dictionary = doc.duplicate(true)
		copy.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
		_expect(validator.validate(copy).ok, "Promoción solo en memoria: " + sample[0])

	var link := {"op": "metal_asignado", "metales": ["atium"]}
	for change: Array in [
		[["version_esquema"], 4, ".metales"],
		[["cartas", 0, "tipo"], "aliado", ".metales"],
		[["cartas", 0, "metales"], ["zinc", "atium"], ".metales"],
		[["cartas", 0, "metales"], ["atium", "atium"], ".metales"],
		[["cartas", 0, "metales"], ["bronce"], ".condicion.metales"],
		[["cartas", 0, "habilidades"], [], ".habilidades"],
		[["cartas", 0, "habilidades"], [null], ".habilidades"],
		[["cartas", 0, "habilidades", 0, "momento"], "metal_quemado", ".habilidades"],
		[["cartas", 0, "habilidades", 0, "limite_por_turno"], 1, ".habilidades"],
		[["cartas", 0, "habilidades", 0, "condicion"], {"op": "todas", "condiciones": [link]}, ".habilidades"],
		[["cartas", 0, "habilidades", 0, "condicion", "metales"], ["atium", "bronce"], ".metales"],
		[["cartas", 0, "habilidades", 0, "condicion", "metales"], ["atium", "atium"], ".metales"],
		[["cartas", 0, "habilidades", 0, "condicion", "op"], "esta_carta_como_metal", ".habilidades"],
		[["cartas", 0, "habilidades", 0, "condicion", "op"], "metales_quemados", ".habilidades"],
		[["cartas", 0, "habilidades", 0, "efectos"], [null, null], ".habilidades"],
		[["cartas", 0, "habilidades", 0, "efectos", 0, "cantidad"], 0, ".cantidad"],
		[["cartas", 0, "habilidades", 0, "efectos", 0, "objetivo"], "rival", ".habilidades"],
		[["cartas", 0, "habilidades", 0, "efectos", 1, "extra"], 1, ".extra"],
	]:
		var invalid: Dictionary = doc.duplicate(true)
		_replace_field(invalid, change[0], change[1])
		_assert_rejected(validator.validate(invalid), change[2])
	var reversed: Dictionary = doc.duplicate(true)
	reversed.cartas[0].habilidades[0].efectos.reverse()
	_assert_rejected(validator.validate(reversed), ".habilidades")


func _permanent_defender_cases(validator: RefCounted) -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/mataneblinos.json"))
	if not doc is Dictionary:
		_expect(false, "Mataneblinos requiere JSON válido.")
		return
	var report: Dictionary = validator.validate(doc)
	_expect(report.ok and report.verified.is_empty() and report.cards.size() == 1, "Mataneblinos en borrador.")
	if not report.ok:
		push_error(str(report.errors))
		return
	var card: Dictionary = doc.cartas[0]
	_expect(card.id == "mercado_08_f02_derecha" and card.tipo == "aliado" and card.cantidad == 2
			and card.coste_compra == 4 and card.rasgos.escudos == 3 and card.metales.is_empty()
			and card.revision.estado == "borrador", "Identidad, copias, coste y Defensa del lote 8.")
	_expect(card.habilidades.size() == 1 and card.habilidades[0].efectos == [{"op": "defensor_permanente"}]
			and not validator._has_pending(card), "Defensor continuo sin operación pendiente.")
	var promoted: Dictionary = doc.duplicate(true)
	promoted.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_expect(validator.validate(promoted).ok, "Promoción solo en memoria sin requerir quema.")
	var combined: Dictionary = doc.duplicate(true)
	var second: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json"))
	combined.cartas[0].habilidades.append(second.cartas[0].habilidades[0])
	combined.cartas[0].metales = ["zinc"]
	_expect(validator.validate(combined).ok, "Defensor puede coexistir con una habilidad separada.")
	var duplicate: Dictionary = doc.duplicate(true)
	var copied: Dictionary = card.habilidades[0].duplicate(true)
	copied.id = "otro_id"
	duplicate.cartas[0].habilidades.append(copied)
	_assert_rejected(validator.validate(duplicate), ".efectos")
	var effect := {"op": "defensor_permanente"}
	for change: Array in [
		[["version_esquema"], 4], [["cartas", 0, "tipo"], "accion"],
		[["cartas", 0, "rasgos"], {}], [["cartas", 0, "rasgos", "escudos"], 0],
		[["cartas", 0, "rasgos", "escudos"], true], [["cartas", 0, "rasgos", "escudos"], 1.5],
		[["cartas", 0, "habilidades", 0, "momento"], "al_jugar"],
		[["cartas", 0, "habilidades", 0, "condicion"], {"op": "metales_quemados", "metales": ["zinc"]}],
		[["cartas", 0, "habilidades", 0, "limite_por_turno"], 1],
		[["cartas", 0, "habilidades", 0, "efectos"], [effect, {"op": "sin_efecto"}]],
		[["cartas", 0, "habilidades", 0, "efectos"], [{"op": "defensor_permanente", "cantidad": 1}]],
		[["cartas", 0, "habilidades", 0, "efectos"], [{"op": "elegir", "min": 1, "max": 1, "opciones": [[effect]]}]],
	]:
		var broken: Dictionary = doc.duplicate(true)
		_replace_field(broken, change[0], change[1])
		_assert_rejected(validator.validate(broken), ".efectos")


func _infiltrarse_structured_model_cases(validator: RefCounted) -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/infiltrarse.json"))
	_expect(document is Dictionary, "Infiltrarse JSON válido.")
	if not document is Dictionary:
		return
	var card: Dictionary = document.cartas[0]
	_expect(document.version_esquema == 5 and card.id == "mercado_08_f04_izquierda" and card.cantidad == 1 and card.revision.estado == "borrador", "Infiltrarse conserva identidad, copia y borrador en v5.")
	_expect(validator.validate(document).ok and not validator._has_pending(card), "Dos escalones estructurados válidos sin pendientes.")
	_expect(card.habilidades[0].condicion == {"op": "metal_asignado", "metales": ["bronce"]} and card.habilidades[1].condicion == {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "principal_bronce"}]}, "La adicional exige otro bronce tras la primaria local.")
	_expect(card.habilidades[0].efectos[0].recurso == "ataque" and card.habilidades[0].efectos[0].cantidad == 2 and card.habilidades[0].efectos[1].recurso == "recursos" and card.habilidades[0].efectos[1].cantidad == 2 and card.habilidades[1].efectos[0].recurso == "ataque" and card.habilidades[1].efectos[0].cantidad == 1 and card.habilidades[1].efectos[1].recurso == "mision" and card.habilidades[1].efectos[1].cantidad == 2, "Ganancias y orden de ambas habilidades cotejados.")
	var promoted: Dictionary = document.duplicate(true)
	promoted.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_expect(validator.validate(promoted).ok, "Promoción solo en memoria respeta la estructura del modelo.")
	var renamed: Dictionary = document.duplicate(true)
	renamed.cartas[0].habilidades[0].id = "primaria_local"
	renamed.cartas[0].habilidades[1].condicion.condiciones[1].habilidad_id = "primaria_local"
	_expect(validator.validate(renamed).ok, "Referencia local válida sin fijar nombre global.")
	var invalid: Array[Dictionary] = [
		{"condition": {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "adicional_bronce"}]}, "error": "habilidad_id"},
		{"condition": {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "ausente"}]}, "error": "habilidad_id"},
		{"condition": {"op": "alguna", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "principal_bronce"}]}, "error": ".condicion"},
		{"condition": {"op": "todas", "condiciones": [{"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}]}, {"op": "primaria_aplicada", "habilidad_id": "principal_bronce"}]}, "error": ".condicion"},
		{"condition": {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "principal_bronce", "otra": true}]}, "error": ".otra"},
	]
	for test_case: Dictionary in invalid:
		var malformed: Dictionary = document.duplicate(true)
		malformed.cartas[0].habilidades[1].condicion = test_case.condition
		_assert_rejected(validator.validate(malformed), test_case.error)
	for moment: String in ["reaccion", "metal_quemado", "al_comprar"]:
		var malformed: Dictionary = document.duplicate(true)
		malformed.cartas[0].habilidades[1].momento = moment
		_assert_rejected(validator.validate(malformed), ".condicion")
	var wrong_type: Dictionary = document.duplicate(true)
	wrong_type.cartas[0].tipo = "aliado"
	_assert_rejected(validator.validate(wrong_type), ".condicion")
	var legacy: Dictionary = document.duplicate(true)
	legacy.version_esquema = 4
	_assert_rejected(validator.validate(legacy), ".condicion")
	var reversed: Dictionary = document.duplicate(true)
	reversed.cartas[0].habilidades.reverse()
	_assert_rejected(validator.validate(reversed), "habilidad_id")


func _asesinar_structured_model_cases(validator: RefCounted) -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/asesinar.json"))
	_expect(document is Dictionary, "Asesinar JSON válido.")
	if not document is Dictionary:
		return
	var card: Dictionary = document.cartas[0]
	_expect(card.revision.estado == "borrador" and card.cantidad == 1 and card.habilidades.size() == 2, "Asesinar conserva borrador, copia única y dos habilidades.")
	_expect(validator.validate(document).ok, "Primaria, Empujar y adicional estructurados válidos.")
	_expect(not validator._has_pending(card), "Asesinar no conserva operaciones descriptivas pendientes.")
	var gain: Dictionary = card.habilidades[0].efectos[0]
	_expect(gain.op == "ganar" and gain.recurso == "ataque" and gain.cantidad == 3 and gain.objetivo == "propio" and card.habilidades[0].efectos[1].op == "empujar", "La primaria concede tres antes de ofrecer Empujar.")
	var promoted: Dictionary = document.duplicate(true)
	promoted.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_expect(validator.validate(promoted).ok, "La copia en memoria admite revisión estructural sin pendientes.")
	var renamed: Dictionary = document.duplicate(true)
	renamed.cartas[0].habilidades[0].id = "otra_primaria"
	renamed.cartas[0].habilidades[1].condicion.condiciones[1].habilidad_id = "otra_primaria"
	_expect(validator.validate(renamed).ok, "Dependencia usa un ID local válido y no un nombre incrustado.")
	var cases: Array[Dictionary] = [
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": "ausente", "field": "habilidad_id"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": "adicional_acero", "field": "habilidad_id"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": "ID inválido", "field": "habilidad_id"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": {}, "field": "habilidad_id"},
		{"path": ["habilidades", 1, "condicion", "op"], "value": "alguna", "field": ".condicion"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 0], "value": {"op": "siempre"}, "field": ".condicion"},
		{"path": ["habilidades", 1, "condicion"], "value": {"op": "metal_asignado", "metales": ["acero"]}, "field": ".efectos"},
		{"path": ["habilidades", 0, "efectos", 1, "cantidad"], "value": 2, "field": ".cantidad"},
		{"path": ["habilidades", 0, "efectos", 1, "cantidad"], "value": true, "field": ".cantidad"},
		{"path": ["habilidades", 0, "efectos", 1, "opcional"], "value": false, "field": ".opcional"},
		{"path": ["habilidades", 0, "efectos", 1, "reponer"], "value": false, "field": ".reponer"},
		{"path": ["habilidades", 0, "efectos", 1, "origen"], "value": "mano", "field": ".origen"},
		{"path": ["habilidades", 0, "efectos", 1, "destino"], "value": "descarte", "field": ".destino"},
		{"path": ["habilidades", 1, "efectos", 0, "cantidad"], "value": 2, "field": ".cantidad"},
		{"path": ["habilidades", 1, "efectos", 0, "objetivo"], "value": "jugador", "field": ".objetivo"},
		{"path": ["habilidades", 1, "efectos", 0, "origen"], "value": "mano", "field": ".origen"},
		{"path": ["habilidades", 1, "efectos", 0, "destino"], "value": "eliminadas", "field": ".destino"},
		{"path": ["habilidades", 1, "efectos", 0, "respetar_defensor"], "value": false, "field": ".respetar_defensor"},
		{"path": ["habilidades", 1, "efectos", 0, "admite_reaccion"], "value": false, "field": ".admite_reaccion"},
		{"path": ["habilidades", 1, "efectos", 0, "gasta_combate"], "value": true, "field": ".gasta_combate"},
		{"path": ["habilidades", 1, "efectos", 0, "gasta_combate"], "value": 0, "field": ".gasta_combate"},
	]
	for test_case: Dictionary in cases:
		var malformed: Dictionary = document.duplicate(true)
		var path: Array = ["cartas", 0]
		path.append_array(test_case.path)
		_replace_field(malformed, path, test_case.value)
		_assert_rejected(validator.validate(malformed), test_case.field)
	for index: int in [0, 1]:
		for moment: String in ["reaccion", "al_comprar", "metal_quemado"]:
			var wrong_context: Dictionary = document.duplicate(true)
			wrong_context.cartas[0].habilidades[index].momento = moment
			_assert_rejected(validator.validate(wrong_context), ".efectos")
		var extra: Dictionary = document.duplicate(true)
		extra.cartas[0].habilidades[index].efectos[-1].nota = "texto no ejecutable"
		_assert_rejected(validator.validate(extra), ".efectos")
		var nested: Dictionary = document.duplicate(true)
		var effect: Dictionary = nested.cartas[0].habilidades[index].efectos[-1].duplicate(true)
		nested.cartas[0].habilidades[index].efectos = [{"op": "elegir", "min": 1, "max": 1, "opciones": [[effect]]}]
		_assert_rejected(validator.validate(nested), ".op")
	for kind: String in ["aliado", "entrenamiento", "personaje"]:
		var wrong_kind: Dictionary = document.duplicate(true)
		wrong_kind.cartas[0].tipo = kind
		_assert_rejected(validator.validate(wrong_kind), ".efectos")
	var legacy: Dictionary = document.duplicate(true)
	legacy.version_esquema = 4
	_assert_rejected(validator.validate(legacy), ".efectos")
	var future: Dictionary = document.duplicate(true)
	future.cartas[0].habilidades.append({"id": "futura", "momento": "al_jugar", "condicion": {"op": "metal_asignado", "metales": ["acero"]}, "limite_por_turno": null, "efectos": [{"op": "ganar", "recurso": "ataque", "cantidad": 1, "objetivo": "propio"}]})
	future.cartas[0].habilidades[1].condicion.condiciones[1].habilidad_id = "futura"
	_assert_rejected(validator.validate(future), "habilidad_id")
	var reversed: Dictionary = document.duplicate(true)
	reversed.cartas[0].habilidades.reverse()
	_assert_rejected(validator.validate(reversed), "habilidad_id")

func _informador_structured_model_cases(validator: RefCounted) -> void:
	# INF: misión previa y elección de cima propia; valida estructura, no ejecuta la ventana.
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/informador.json"))
	var card: Dictionary = document.cartas[0]
	_expect(validator.validate(document).ok and not validator._has_pending(card), "Informador estructurado sin operaciones pendientes.")
	_expect(card.revision.estado == "borrador" and card.cantidad == 1, "Informador conserva borrador y copia única.")
	var promoted: Dictionary = document.duplicate(true)
	promoted.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_expect(validator.validate(promoted).ok, "La revisión en memoria comprueba solo la estructura de Informador.")
	var renamed: Dictionary = document.duplicate(true)
	renamed.cartas[0].id = "otro_aliado"
	renamed.cartas[0].habilidades[0].id = "otra_habilidad"
	_expect(validator.validate(renamed).ok, "La gramática no incrusta IDs del diseño o de su habilidad.")
	var cases: Array[Dictionary] = [
		{"path": ["habilidades", 0, "condicion"], "value": {"op": "siempre"}},
		{"path": ["habilidades", 0, "condicion"], "value": {"op": "todas", "condiciones": [card.habilidades[0].condicion]}},
		{"path": ["habilidades", 0, "condicion", "metales"], "value": ["cobre"]},
		{"path": ["habilidades", 0, "condicion", "metales"], "value": ["laton", "cobre"]},
		{"path": ["habilidades", 0, "limite_por_turno"], "value": null},
		{"path": ["habilidades", 0, "limite_por_turno"], "value": true},
		{"path": ["habilidades", 0, "limite_por_turno"], "value": 2},
		{"path": ["habilidades", 0, "efectos", 0, "cantidad"], "value": 2},
		{"path": ["habilidades", 0, "efectos", 0, "cantidad"], "value": true},
		{"path": ["habilidades", 0, "efectos", 0, "recurso"], "value": "ataque"},
		{"path": ["habilidades", 0, "efectos", 0, "objetivo"], "value": "jugador"},
		{"path": ["habilidades", 0, "efectos", 1, "objetivo"], "value": "oponente"},
		{"path": ["habilidades", 0, "efectos", 1, "origen"], "value": "descarte"},
		{"path": ["habilidades", 0, "efectos", 1, "posicion"], "value": "fondo"},
		{"path": ["habilidades", 0, "efectos", 1, "destino_eliminar"], "value": "descarte"},
		{"path": ["habilidades", 0, "efectos", 1, "visibilidad"], "value": "publica"},
		{"path": ["habilidades", 0, "efectos", 1, "reciclar"], "value": true},
		{"path": ["habilidades", 0, "efectos", 1, "reciclar"], "value": 0},
		{"path": ["habilidades", 0, "efectos", 1, "opciones"], "value": ["eliminar", "conservar"]},
		{"path": ["habilidades", 0, "efectos", 1, "opciones"], "value": ["conservar"]},
		{"path": ["habilidades", 0, "efectos", 1, "opciones"], "value": []},
		{"path": ["habilidades", 0, "efectos", 1, "opciones"], "value": {"conservar": true}},
	]
	for test_case: Dictionary in cases:
		var altered: Dictionary = document.duplicate(true)
		var path: Array = ["cartas", 0]
		path.append_array(test_case.path)
		_replace_field(altered, path, test_case.value)
		_assert_rejected(validator.validate(altered), "habilidades")
	for condition: Variant in [null, true, [], "laton"]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].habilidades[0].condicion = condition
		_assert_rejected(validator.validate(altered), "condicion")
	for field: String in card.habilidades[0].efectos[0]:
		for malformed: Variant in [null, true, [], {}]:
			var altered: Dictionary = document.duplicate(true)
			altered.cartas[0].habilidades[0].efectos[0][field] = malformed
			_assert_rejected(validator.validate(altered), "efectos")
	for field: String in card.habilidades[0].efectos[1]:
		var missing: Dictionary = document.duplicate(true)
		missing.cartas[0].habilidades[0].efectos[1].erase(field)
		_assert_rejected(validator.validate(missing), "efectos")
		var malformed: Dictionary = document.duplicate(true)
		malformed.cartas[0].habilidades[0].efectos[1][field] = null
		_assert_rejected(validator.validate(malformed), "efectos")
	for index: int in 2:
		var extra: Dictionary = document.duplicate(true)
		extra.cartas[0].habilidades[0].efectos[index].nota = "texto no ejecutable"
		_assert_rejected(validator.validate(extra), "efectos")
		var single: Dictionary = document.duplicate(true)
		single.cartas[0].habilidades[0].efectos.remove_at(index)
		_assert_rejected(validator.validate(single), "efectos")
	var reversed: Dictionary = document.duplicate(true)
	reversed.cartas[0].habilidades[0].efectos.reverse()
	_assert_rejected(validator.validate(reversed), "efectos")
	var appended: Dictionary = document.duplicate(true)
	appended.cartas[0].habilidades[0].efectos.append({"op": "sin_efecto"})
	_assert_rejected(validator.validate(appended), "efectos")
	var nested: Dictionary = document.duplicate(true)
	nested.cartas[0].habilidades[0].efectos = [{"op": "elegir", "min": 1, "max": 1, "opciones": [card.habilidades[0].efectos]}]
	_assert_rejected(validator.validate(nested), "efectos")
	for kind: String in ["accion", "entrenamiento", "personaje", "muestra"]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].tipo = kind
		_assert_rejected(validator.validate(altered), "habilidades")
	for moment: String in ["al_jugar", "al_comprar", "reaccion", "continuo"]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].habilidades[0].momento = moment
		_assert_rejected(validator.validate(altered), "habilidades")
	for version: int in [1, 2, 3, 4]:
		var legacy: Dictionary = document.duplicate(true)
		legacy.version_esquema = version
		_assert_rejected(validator.validate(legacy), "habilidades")


func _lanzamonedas_structured_model_cases(validator: RefCounted) -> void:
	# LAN-01 / REG-024/037/038/051: observación sin pago, orden local y derrota protegida.
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lanzamonedas.json"))
	_expect(validator.validate(document).ok and not validator._has_pending(document.cartas[0]), "Lanzamonedas estructurada sin pendientes.")
	_expect(document.cartas[0].revision.estado == "borrador" and document.cartas[0].cantidad == 1, "Lanzamonedas conserva borrador y copia única.")
	var promoted: Dictionary = document.duplicate(true)
	promoted.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	_expect(validator.validate(promoted).ok, "Promover en memoria solo comprueba estructura sin pendientes.")
	var renamed: Dictionary = document.duplicate(true)
	renamed.cartas[0].habilidades[0].id = "otra_primaria"
	renamed.cartas[0].habilidades[1].condicion.condiciones[1].habilidad_id = "otra_primaria"
	_expect(validator.validate(renamed).ok, "Referencia local sin ID incrustado.")
	var cases: Array[Dictionary] = [
		{"path": ["habilidades", 1, "condicion", "condiciones", 0, "cantidad"], "value": 1},
		{"path": ["habilidades", 1, "condicion", "condiciones", 0, "cantidad"], "value": true},
		{"path": ["habilidades", 1, "condicion", "condiciones", 0, "metal"], "value": "peltre"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 0], "value": {"op": "metal_asignado", "metales": ["acero"]}},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1], "value": {"op": "siempre"}},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": "ausente"},
		{"path": ["habilidades", 1, "condicion", "condiciones", 1, "habilidad_id"], "value": "secundaria_acero"},
		{"path": ["habilidades", 1, "condicion", "op"], "value": "alguna"},
		{"path": ["habilidades", 0, "condicion", "metales"], "value": ["peltre"]},
		{"path": ["habilidades", 0, "limite_por_turno"], "value": null},
		{"path": ["habilidades", 1, "limite_por_turno"], "value": 2},
		{"path": ["habilidades", 1, "efectos", 0, "cantidad"], "value": 2},
		{"path": ["habilidades", 1, "efectos", 0, "objetivo"], "value": "propio"},
		{"path": ["habilidades", 1, "efectos", 0, "origen"], "value": "mano"},
		{"path": ["habilidades", 1, "efectos", 0, "destino"], "value": "eliminadas"},
		{"path": ["habilidades", 1, "efectos", 0, "respetar_defensor"], "value": false},
		{"path": ["habilidades", 1, "efectos", 0, "admite_reaccion"], "value": false},
		{"path": ["habilidades", 1, "efectos", 0, "gasta_combate"], "value": true},
		{"path": ["habilidades", 1, "efectos", 0, "nota"], "value": "no ejecutar texto"},
	]
	for test_case: Dictionary in cases:
		var altered: Dictionary = document.duplicate(true)
		var path: Array = ["cartas", 0]
		path.append_array(test_case.path)
		_replace_field(altered, path, test_case.value)
		_assert_rejected(validator.validate(altered), "habilidades")
	for malformed: Variant in [null, true, [], {}, "dos", 0, 3, 2.5]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].habilidades[1].condicion.condiciones[0].cantidad = malformed
		_assert_rejected(validator.validate(altered), "cantidad")
	var extra_condition: Dictionary = document.duplicate(true)
	extra_condition.cartas[0].habilidades[1].condicion.condiciones[0].nota = "texto"
	_assert_rejected(validator.validate(extra_condition), "condicion")
	var extra_effect: Dictionary = document.duplicate(true)
	extra_effect.cartas[0].habilidades[1].efectos.append({"op": "sin_efecto"})
	_assert_rejected(validator.validate(extra_effect), "efectos")
	for kind: String in ["accion", "entrenamiento", "personaje"]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].tipo = kind
		_assert_rejected(validator.validate(altered), "habilidades")
	for moment: String in ["al_jugar", "reaccion", "al_comprar"]:
		var altered: Dictionary = document.duplicate(true)
		altered.cartas[0].habilidades[1].momento = moment
		_assert_rejected(validator.validate(altered), "habilidades")
	var legacy: Dictionary = document.duplicate(true)
	legacy.version_esquema = 4
	_assert_rejected(validator.validate(legacy), "habilidades")
	var reversed: Dictionary = document.duplicate(true)
	reversed.cartas[0].habilidades.reverse()
	_assert_rejected(validator.validate(reversed), "habilidad_id")
	var nested: Dictionary = document.duplicate(true)
	nested.cartas[0].habilidades[1].condicion.condiciones[0] = {"op": "todas", "condiciones": [nested.cartas[0].habilidades[1].condicion.condiciones[0]]}
	_assert_rejected(validator.validate(nested), "condicion")
	var nested_effect: Dictionary = document.duplicate(true)
	nested_effect.cartas[0].habilidades[1].efectos = [{"op": "elegir", "min": 1, "max": 1, "opciones": [nested_effect.cartas[0].habilidades[1].efectos]}]
	_assert_rejected(validator.validate(nested_effect), "efectos")
	var future: Dictionary = document.duplicate(true)
	future.cartas[0].habilidades.append(future.cartas[0].habilidades[0].duplicate(true))
	future.cartas[0].habilidades[2].id = "futura"
	future.cartas[0].habilidades[1].condicion.condiciones[1].habilidad_id = "futura"
	_assert_rejected(validator.validate(future), "habilidad_id")


func _replace_field(document: Dictionary, path: Array, value: Variant) -> void:
	var parent: Variant = document
	for index: int in path.size() - 1:
		parent = parent[path[index]]
	parent[path[-1]] = value


func _assert_rejected(report: Dictionary, field: String) -> void:
	_expect(not report["ok"], "Debe rechazar: " + field)
	_expect(report["cards"].is_empty() and report["verified"].is_empty(), "Sin catálogo parcial: " + field)
	_expect(field in "\n".join(report["errors"]), "Campo diagnosticado: " + field)


func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("COMPROBACIÓN FALLIDA: " + message)
