extends RefCounted
## Valida estructura y revisión declarada; no ejecuta texto ni efectos.

const MISSION_VERSION: int = 2
const MISSION_POINTS_VERSION: int = 3
const METAL_LINK_VERSION: int = 4
const INITIAL_CONTENT_VERSION: int = 5
const MAX_DEPTH: int = 8
const MAX_NUMBER: int = 1000000
const TYPES: Array[String] = ["muestra", "sin_clasificar", "funding", "entrenamiento", "accion", "aliado", "personaje", "mision", "edicto", "adversario", "rival", "dominacion", "pista_entrenamiento"]
const METALS: Array[String] = ["peltre", "estano", "bronce", "cobre", "zinc", "laton", "hierro", "acero"]
const TARGETS: Array[String] = ["propio", "jugador", "oponente", "oponentes", "rival", "adversario", "aliado"]
const ZONES: Array[String] = ["mano", "mazo", "descarte", "juego", "mercado", "eliminadas"]
const MOMENTS: Array[String] = ["pendiente", "al_jugar", "al_comprar", "metal_quemado", "al_entrenar", "al_progresar", "reaccion", "continuo", "resolver_rival"]

var _errors: PackedStringArray = []
var _warnings: PackedStringArray = []
var _sources: Dictionary = {}


func validate(document: Variant) -> Dictionary:
	_errors.clear()
	_warnings.clear()
	_sources.clear()
	var cards: Dictionary = {}
	var verified: Dictionary = {}
	var counts: Dictionary = {"muestra": 0, "borrador": 0, "verificada": 0}
	if not _shape(document, ["version_esquema", "id_catalogo", "idioma", "fuentes", "cartas"], [], "$catalogo"):
		return _result(cards, verified, counts)
	if not _integer(document["version_esquema"], 1, INITIAL_CONTENT_VERSION):
		_error("version_esquema", "versión no admitida; se requiere 1, 2, 3, 4 o 5")
		return _result(cards, verified, counts)
	var mission_version: bool = document["version_esquema"] >= MISSION_VERSION
	var mission_points_version: bool = document["version_esquema"] >= MISSION_POINTS_VERSION
	var metal_link_version: bool = document["version_esquema"] >= METAL_LINK_VERSION
	var initial_content_version: bool = document["version_esquema"] >= INITIAL_CONTENT_VERSION
	_identifier(document["id_catalogo"], "id_catalogo")
	_enum(document["idioma"], ["es"], "idioma")
	if _array(document["fuentes"], "fuentes", 1, 256):
		for index: int in document["fuentes"].size():
			_validate_source(document["fuentes"][index], "fuentes[%d]" % index, mission_version)
	if _array(document["cartas"], "cartas", 1, 512):
		for index: int in document["cartas"].size():
			var entry: Variant = document["cartas"][index]
			var before: int = _errors.size()
			_validate_card(entry, "cartas[%d]" % index, mission_version, mission_points_version, metal_link_version, initial_content_version)
			if before != _errors.size():
				continue
			var id: String = entry["id"]
			if cards.has(id):
				_error("cartas[%d].id" % index, "id duplicado '%s'" % id)
				continue
			cards[id] = entry.duplicate(true)
			var state: String = entry["revision"]["estado"]
			counts[state] += 1
			if state == "verificada":
				verified[id] = entry.duplicate(true)
			else:
				_warnings.append("Carta %s: estado %s; excluida del catálogo verificado." % [id, state])
	for id: String in cards:
		for linked: String in cards[id]["vinculos"]:
			if linked == id or not cards.has(linked):
				_error("carta[%s].vinculos" % id, "referencia inexistente o a sí misma '%s'" % linked)
			elif cards[id]["revision"]["estado"] == "verificada" and cards[linked]["revision"]["estado"] != "verificada":
				_error("carta[%s].vinculos" % id, "carta verificada depende de una definición sin verificar")
	return _result(cards, verified, counts)


func _result(cards: Dictionary, verified: Dictionary, counts: Dictionary) -> Dictionary:
	return {"ok": _errors.is_empty(), "errors": _errors.duplicate(), "warnings": _warnings.duplicate(), "cards": cards if _errors.is_empty() else {}, "verified": verified if _errors.is_empty() else {}, "counts": counts if _errors.is_empty() else {}}


func _validate_source(value: Variant, at: String, mission_version: bool) -> void:
	var source_type: Variant = value.get("tipo") if value is Dictionary else null
	var physical_v2: bool = mission_version and source_type is String and source_type == "carta_fisica"
	var fields: Array = ["id", "tipo", "descripcion", "ruta", "url"]
	if physical_v2:
		fields.append("sha256")
	if not _shape(value, fields, [], at):
		return
	if not _text(value["id"], at + ".id", 64):
		return
	var id: String = value["id"]
	if _sources.has(id):
		_error(at + ".id", "fuente duplicada '%s'" % id)
	if not _enum(value["tipo"], ["muestra", "reglamento", "errata", "carta_fisica", "editorial"], at + ".tipo"):
		return
	_text(value["descripcion"], at + ".descripcion", 2000)
	if value["ruta"] != null:
		if _safe_path(value["ruta"], at + ".ruta", "res://"):
			if not FileAccess.file_exists(value["ruta"]):
				_error(at + ".ruta", "archivo fuente ausente")
			elif physical_v2:
				_validate_source_hash(value, at)
	if value["url"] != null:
		if not _text(value["url"], at + ".url", 2048) or not String(value["url"]).begins_with("https://"):
			_error(at + ".url", "se requiere una URL https")
	if value["tipo"] != "muestra" and value["ruta"] == null and value["url"] == null:
		_error(at, "fuente real sin archivo ni URL")
	if value["tipo"] == "carta_fisica" and value["ruta"] == null:
		_error(at + ".ruta", "una carta física necesita su foto/escaneo local")
	_sources[id] = value


func _validate_source_hash(source: Dictionary, at: String) -> void:
	var digest: Variant = source["sha256"]
	var format: RegEx = RegEx.create_from_string("^[0-9a-f]{64}$")
	if not digest is String or digest.length() != 64 or format.search(digest) == null:
		_error(at + ".sha256", "se requieren 64 dígitos hexadecimales en minúscula")
		return
	if FileAccess.get_sha256(source["ruta"]) != digest:
		_error(at + ".sha256", "huella distinta o archivo fuente ilegible")


func _validate_card(value: Variant, at: String, mission_version: bool, mission_points_version: bool, metal_link_version: bool, initial_content_version: bool) -> void:
	if not _shape(value, ["id", "nombre", "tipo", "cantidad", "coste_compra", "texto_original", "resumen", "metales", "ruta_imagen", "fuentes", "revision", "vinculos", "rasgos", "habilidades"], [], at):
		return
	_identifier(value["id"], at + ".id")
	at += "(%s)" % str(value["id"])
	_text(value["nombre"], at + ".nombre", 160)
	if not _enum(value["tipo"], TYPES, at + ".tipo"):
		return
	var mission_v2: bool = mission_version and value["tipo"] == "mision"
	if value["cantidad"] != null:
		_number(value["cantidad"], at + ".cantidad", 1)
	if value["coste_compra"] != null:
		_number(value["coste_compra"], at + ".coste_compra")
	_text(value["texto_original"], at + ".texto_original", 16000)
	if _shape(value["resumen"], ["recurso", "ataque"], [], at + ".resumen"):
		for key: String in ["recurso", "ataque"]:
			if value["resumen"][key] != null:
				_number(value["resumen"][key], at + ".resumen." + key)
	if _string_list(value["metales"], at + ".metales", 8):
		if initial_content_version and value.tipo == "accion" and value.metales == ["atium"]:
			if not _atium_resource_primary(value.habilidades):
				_error(at + ".habilidades", "la Acción de Atium requiere primaria asignada de misión y combate propios")
		else:
			for metal: String in value["metales"]:
				_enum(metal, METALS, at + ".metales")
	_validate_image(value["ruta_imagen"], at + ".ruta_imagen")
	_string_list(value["vinculos"], at + ".vinculos", 128)
	var has_real_source: bool = false
	var has_physical_source: bool = false
	if _array(value["fuentes"], at + ".fuentes", 1, 64):
		for ref: Variant in value["fuentes"]:
			if _shape(ref, ["id", "localizador"], [], at + ".fuentes"):
				_text(ref["localizador"], at + ".fuentes.localizador", 2000)
				if not ref["id"] is String or not _sources.has(ref["id"]):
					_error(at + ".fuentes.id", "fuente no declarada")
				elif _sources[ref["id"]]["tipo"] != "muestra":
					has_real_source = true
					if _sources[ref["id"]]["tipo"] == "carta_fisica":
						has_physical_source = true
	if mission_v2:
		_validate_mission_traits(value["rasgos"], at + ".rasgos")
	else:
		_validate_traits(value["rasgos"], at + ".rasgos")
	if _array(value["habilidades"], at + ".habilidades", 0, 0 if mission_v2 else 32):
		var ability_ids: Dictionary = {}
		var has_defender := false
		for index: int in value["habilidades"].size():
			var ability: Variant = value["habilidades"][index]
			var ability_at: String = at + ".habilidades[%d]" % index
			if not _shape(ability, ["id", "momento", "condicion", "limite_por_turno", "efectos"], [], ability_at):
				continue
			if _identifier(ability["id"], ability_at + ".id"):
				if ability_ids.has(ability["id"]):
					_error(ability_at + ".id", "habilidad duplicada")
				ability_ids[ability["id"]] = true
			_enum(ability["momento"], MOMENTS, ability_at + ".momento")
			if ability["limite_por_turno"] != null:
				_number(ability["limite_por_turno"], ability_at + ".limite_por_turno", 1)
			_condition(ability["condicion"], ability_at + ".condicion", 0, metal_link_version, initial_content_version, value["tipo"], ability["momento"], value["metales"])
			# Declaración continua cerrada. La gramática recursiva de efectos no la admite.
			if ability.efectos is Array and ability.efectos == [{"op": "defensor_permanente"}]:
				if has_defender or not initial_content_version or value.tipo != "aliado" \
						or not value.rasgos is Dictionary or not _integer(value.rasgos.get("escudos"), 1) \
						or ability.momento != "continuo" or ability.limite_por_turno != null \
						or not ability.condicion is Dictionary or ability.condicion != {"op": "siempre"}:
					_error(ability_at + ".efectos", "Defensor exige Aliado v5 con Defensa positiva y una declaración continua sin límite")
				has_defender = true
				continue
			var may_gain_mission: bool = mission_points_version and value["tipo"] == "accion" and ability["momento"] in ["al_jugar", "metal_quemado"]
			if initial_content_version and ((value["tipo"] == "entrenamiento" and ability["momento"] == "al_jugar") or (value["tipo"] == "personaje" and ability["momento"] == "metal_quemado")):
				may_gain_mission = true
			var prevent_defeat: bool = initial_content_version and value["tipo"] == "accion" and ability["momento"] == "reaccion" \
				and ability["condicion"] is Dictionary and ability["condicion"].get("op") == "derrota_aliado_pendiente"
			var action_play: bool = initial_content_version and value["tipo"] == "accion" and ability["momento"] == "al_jugar"
			var ally_observation: bool = initial_content_version and value["tipo"] == "aliado" and ability["momento"] == "metal_quemado"
			var private_top: bool = _private_top_pair(ability, ally_observation)
			if private_top:
				may_gain_mission = true
			var ally_dependency: bool = _ally_primary_dependency(value["habilidades"], index, ability_at, ally_observation)
			var primary_dependency: bool = false
			if not ally_observation:
				primary_dependency = _primary_dependency(value["habilidades"], index, ability_at + ".condicion", action_play)
			_effects(ability["efectos"], ability_at + ".efectos", 0, may_gain_mission, prevent_defeat, action_play, primary_dependency, ally_dependency, private_top)
			if prevent_defeat and (not ability["efectos"] is Array or ability["efectos"] != [{"op": "evitar_derrota", "objetivo": "aliado"}]):
				_error(ability_at + ".efectos", "la reacción de derrota exige solo evitar_derrota del aliado pendiente")
	if not _shape(value["revision"], ["estado", "idioma_verificado", "dudas"], [], at + ".revision"):
		return
	var review: Dictionary = value["revision"]
	if not _enum(review["estado"], ["muestra", "borrador", "verificada"], at + ".revision.estado"):
		return
	if not review["idioma_verificado"] is bool:
		_error(at + ".revision.idioma_verificado", "se requiere booleano")
		return
	if not _string_list(review["dudas"], at + ".revision.dudas", 128):
		return
	if review["estado"] == "verificada":
		if mission_v2 and not has_physical_source:
			_error(at + ".fuentes", "una misión v2/v3 verificada requiere una fuente física")
		if mission_points_version and value["tipo"] == "accion" and not has_physical_source:
			_error(at + ".fuentes", "una acción v3 verificada requiere una fuente física")
		if not has_real_source or review["idioma_verificado"] != true or review["dudas"] != [] or _has_pending(value):
			_error(at + ".revision", "verificada exige fuente real, idioma revisado, ninguna duda ni operación/momento pendiente")
		if value["tipo"] in ["muestra", "sin_clasificar"]:
			_error(at + ".tipo", "una muestra o carta sin clasificar no puede declararse verificada")
		_validate_verified_traits(value, at)


func _validate_mission_traits(traits: Variant, at: String) -> void:
	if not _shape(traits, ["recorridos"], [], at):
		return
	at += ".recorridos"
	if not _array(traits["recorridos"], at, 1, 1):
		return
	var track: Variant = traits["recorridos"][0]
	if not _shape(track, ["id", "casillas"], [], at + "[0]"):
		return
	_enum(track["id"], ["principal"], at + "[0].id")
	at += "[0].casillas"
	if not _array(track["casillas"], at, 12, 12):
		return
	for index: int in 12:
		var cell: Variant = track["casillas"][index]
		var cell_at: String = "%s[%d]" % [at, index]
		var summit: bool = index == 11
		var fields: Array = ["id", "efectos", "primero"]
		if summit:
			fields.append("permanente")
		if not _shape(cell, fields, [], cell_at):
			continue
		_enum(cell["id"], ["p%02d" % (index + 1)], cell_at + ".id")
		_mission_effects(cell["efectos"], cell_at + ".efectos")
		_mission_effects(cell["primero"], cell_at + ".primero")
		if not cell["efectos"] is Array or not cell["primero"] is Array:
			continue
		if summit:
			var permanent: Variant = cell["permanente"]
			if permanent != null:
				_mission_permanent(permanent, cell_at + ".permanente")
			if cell["efectos"].is_empty() == (permanent == null):
				_error(cell_at + ".permanente", "la cima requiere un premio normal inmediato o permanente")
		elif cell["efectos"].is_empty() and not cell["primero"].is_empty():
			_error(cell_at + ".primero", "el extra intermedio requiere premio normal")


func _mission_permanent(value: Variant, at: String) -> void:
	if not value is Dictionary or not _enum(value.get("tipo"), ["capacidad_quema", "cada_turno", "mano_nueva"], at + ".tipo"):
		if not value is Dictionary:
			_error(at, "se esperaba un objeto de premio permanente")
		return
	var fields: Array = ["tipo", "cantidad"]
	if value["tipo"] == "cada_turno":
		fields.append("recurso")
	if not _shape(value, fields, [], at):
		return
	_number(value["cantidad"], at + ".cantidad", 1)
	if value["tipo"] == "cada_turno":
		_enum(value["recurso"], ["ataque", "recursos"], at + ".recurso")


func _mission_effects(value: Variant, at: String) -> void:
	if not _array(value, at, 0, 64):
		return
	for index: int in value.size():
		var effect: Variant = value[index]
		var effect_at: String = "%s[%d]" % [at, index]
		if not effect is Dictionary or not effect.get("op") is String:
			_error(effect_at, "efecto debe ser objeto con op textual")
			continue
		match effect["op"]:
			"ganar", "robar", "curar", "avanzar", "pendiente":
				_effects([effect], effect_at, 0)
				if effect["op"] != "pendiente":
					_enum(effect.get("objetivo"), ["propio"], effect_at + ".objetivo")
				if effect["op"] == "ganar":
					_enum(effect.get("recurso"), ["recursos", "ataque", "atium"], effect_at + ".recurso")
				if effect["op"] == "avanzar":
					_enum(effect.get("pista"), ["entrenamiento"], effect_at + ".pista")
			"refrescar_agotados":
				if _shape(effect, ["op", "cantidad"], [], effect_at):
					var quantity: Variant = effect["cantidad"]
					if not (quantity is String and quantity == "todos"):
						_number(quantity, effect_at + ".cantidad", 1)
			"derrotar_aliado_en_juego":
				_shape(effect, ["op"], [], effect_at)
			"eliminar_propias":
				if _shape(effect, ["op", "maximo"], [], effect_at):
					_number(effect["maximo"], effect_at + ".maximo", 1)
			_:
				_error(effect_at + ".op", "operación de misión desconocida")


func _validate_image(value: Variant, at: String) -> void:
	if value == null:
		_warnings.append(at + ": ilustración pendiente; usar sustituto visual.")
		return
	if not _safe_path(value, at, "res://assets/images/"):
		return
	if not String(value).get_extension().to_lower() in ["png", "jpg", "jpeg", "webp", "svg"]:
		_error(at, "extensión visual no admitida")
	elif not ResourceLoader.exists(value, "Texture2D"):
		_warnings.append(at + ": recurso ausente; usar sustituto visual.")


func _validate_traits(value: Variant, at: String) -> void:
	if not _shape(value, [], ["salud", "escudos", "posiciones_limpieza", "recorridos"], at):
		return
	for key: String in ["salud", "escudos"]:
		if value.has(key):
			_number(value[key], at + "." + key)
	if value.has("posiciones_limpieza") and _array(value["posiciones_limpieza"], at + ".posiciones_limpieza", 0, 6):
		var seen: Dictionary = {}
		for position: Variant in value["posiciones_limpieza"]:
			if not _integer(position, 1, 6) or seen.has(position):
				_error(at + ".posiciones_limpieza", "posiciones únicas entre 1 y 6")
			seen[position] = true
	if value.has("recorridos") and _array(value["recorridos"], at + ".recorridos", 0, 8):
		var tracks: Dictionary = {}
		for track: Variant in value["recorridos"]:
			if not _shape(track, ["id", "casillas"], [], at + ".recorridos"):
				continue
			if _identifier(track["id"], at + ".recorridos.id"):
				if tracks.has(track["id"]):
					_error(at, "recorrido duplicado")
				tracks[track["id"]] = true
			if _array(track["casillas"], at + ".casillas", 1, 64):
				var cells: Dictionary = {}
				for cell: Variant in track["casillas"]:
					if not _shape(cell, ["id", "efectos"], [], at + ".casillas"):
						continue
					if _identifier(cell["id"], at + ".casillas.id"):
						if cells.has(cell["id"]):
							_error(at, "casilla duplicada")
						cells[cell["id"]] = true
					_effects(cell["efectos"], at + ".casillas.efectos", 0)


func _validate_verified_traits(card: Dictionary, at: String) -> void:
	if card["cantidad"] == null:
		_error(at + ".cantidad", "carta verificada sin cantidad confirmada")
	if card["tipo"] in ["accion", "aliado"] and card["coste_compra"] == null:
		_error(at + ".coste_compra", "carta de mercado verificada sin coste confirmado")
	if not card["rasgos"] is Dictionary or not card["habilidades"] is Array:
		return
	var traits: Dictionary = card["rasgos"]
	var tracks: Variant = traits.get("recorridos", [])
	if card["habilidades"].is_empty() and (not tracks is Array or tracks.is_empty()):
		_error(at, "carta verificada sin habilidades ni recorridos")
	if card["tipo"] == "adversario" and not traits.has("escudos"):
		_error(at + ".rasgos.escudos", "adversario verificado sin escudos")
	if card["tipo"] == "rival" and not traits.has("salud"):
		_error(at + ".rasgos.salud", "rival verificado sin salud")
	if card["tipo"] in ["mision", "dominacion", "pista_entrenamiento"]:
		if not tracks is Array or tracks.is_empty() or (card["tipo"] == "dominacion" and tracks.size() != 2):
			_error(at + ".rasgos.recorridos", "recorrido requerido; Dominación requiere dos caras")
	if card["tipo"] in ["personaje", "mision", "edicto", "adversario", "rival", "dominacion", "pista_entrenamiento"] and card["coste_compra"] != null:
		_error(at + ".coste_compra", "este tipo no usa coste de compra")


func _contains_observation(value: Variant, depth: int) -> bool:
	if depth > MAX_DEPTH or not value is Dictionary:
		return false
	if value.get("op") == "metal_observado":
		return true
	if value.get("condiciones") is Array:
		for child: Variant in value.condiciones:
			if _contains_observation(child, depth + 1):
				return true
	return false


func _ally_primary_dependency(abilities: Array, current: int, at: String, ally_observation: bool) -> bool:
	var ability: Dictionary = abilities[current]
	var condition: Variant = ability.get("condicion")
	var references: Array = []
	_collect_primary_references(condition, references, 0)
	if not ally_observation:
		return false
	if references.is_empty():
		if _contains_observation(condition, 0):
			_error(at + ".condicion", "observar dos aceros requiere primaria aplicada")
		return false
	if not condition is Dictionary or condition.get("op") != "todas" or not condition.get("condiciones") is Array or condition.condiciones.size() != 2 or references.size() != 1:
		_error(at + ".condicion", "Aliado requiere conjunción directa de dos aceros observados y primaria aplicada")
		return false
	var observed: int = 0
	var direct: int = 0
	for child: Variant in condition.condiciones:
		if child is Dictionary and child.size() == 3 and child.get("op") == "metal_observado" and child.get("metal") == "acero" and _integer(child.get("cantidad"), 2, 2):
			observed += 1
		elif child is Dictionary and child.get("op") == "primaria_aplicada":
			direct += 1
	if observed != 1 or direct != 1 or ability.get("limite_por_turno") != 1:
		_error(at + ".condicion", "Aliado observa dos aceros sin pago propio, tras primaria y una vez por turno")
		return false
	var dependency: Dictionary = references[0]
	for index: int in current:
		var prior: Variant = abilities[index]
		if prior is Dictionary and prior.get("id") == dependency.get("habilidad_id") and prior.get("momento") == "metal_quemado" and prior.get("condicion") == {"op": "metales_quemados", "metales": ["acero"]} and prior.get("limite_por_turno") == 1:
			if not ability.get("efectos") is Array or ability.efectos.size() != 1 or not ability.efectos[0] is Dictionary or ability.efectos[0].get("op") != "derrotar_aliado":
				_error(at + ".efectos", "la secundaria del Aliado requiere solo una derrota directa")
				return false
			return true
	_error(at + ".condicion.habilidad_id", "la primaria debe observar acero antes en el mismo Aliado, una vez por turno")
	return false


func _primary_dependency(abilities: Array, current: int, at: String, action_play: bool) -> bool:
	var condition: Variant = abilities[current].get("condicion")
	var references: Array = []
	_collect_primary_references(condition, references, 0)
	if references.is_empty():
		return false
	if not action_play or not condition is Dictionary or condition.get("op") != "todas" or not condition.get("condiciones") is Array or condition.condiciones.size() != 2 or references.size() != 1:
		_error(at, "dependencia requiere acción v5 al_jugar y conjunción de una primaria aplicada y un nuevo metal asignado")
		return false
	var dependency: Dictionary = references[0]
	var assigned: int = 0
	var direct: int = 0
	for child: Variant in condition.condiciones:
		if child is Dictionary and child.get("op") == "metal_asignado":
			assigned += 1
		elif child is Dictionary and child.get("op") == "primaria_aplicada":
			direct += 1
	if assigned != 1 or direct != 1 or not dependency.get("habilidad_id") is String:
		_error(at, "la dependencia y el nuevo metal deben ser condiciones directas")
		return false
	for index: int in current:
		var prior: Variant = abilities[index]
		if prior is Dictionary and prior.get("id") == dependency.habilidad_id and prior.get("momento") == "al_jugar" and prior.get("condicion") is Dictionary and prior.condicion.get("op") == "metal_asignado":
			return true
	_error(at + ".habilidad_id", "la primaria referida debe existir antes en la misma carta y exigir un metal asignado")
	return false


func _collect_primary_references(value: Variant, references: Array, depth: int) -> void:
	if depth > MAX_DEPTH or not value is Dictionary:
		return
	if value.get("op") == "primaria_aplicada":
		references.append(value)
	if value.get("condiciones") is Array:
		for child: Variant in value.condiciones:
			_collect_primary_references(child, references, depth + 1)


func _condition(value: Variant, at: String, depth: int, metal_link_version: bool, initial_content_version: bool, card_type: Variant, moment: Variant, card_metals: Variant) -> void:
	if depth > MAX_DEPTH:
		_error(at, "profundidad máxima excedida")
		return
	if not value is Dictionary or not value.get("op") is String:
		_error(at, "condición debe ser objeto con op textual")
		return
	match value["op"]:
		"siempre":
			_shape(value, ["op"], [], at)
		"pendiente":
			if _shape(value, ["op", "nota"], [], at):
				_text(value["nota"], at + ".nota", 2000)
		"primaria_aplicada":
			if not initial_content_version or not ((card_type == "accion" and moment == "al_jugar") or (card_type == "aliado" and moment == "metal_quemado")) or depth != 1:
				_error(at + ".op", "primaria_aplicada requiere conjunción directa de Acción al jugar o Aliado al observar en v5")
			if _shape(value, ["op", "habilidad_id"], [], at):
				_identifier(value["habilidad_id"], at + ".habilidad_id")
		"derrota_aliado_pendiente":
			if not initial_content_version or card_type != "accion" or moment != "reaccion" or depth != 0:
				_error(at + ".op", "derrota pendiente requiere acción v5 de reacción directa")
			_shape(value, ["op"], [], at)
		"metal_observado":
			if not initial_content_version or card_type != "aliado" or moment != "metal_quemado" or depth != 1:
				_error(at + ".op", "metal observado requiere conjunción directa de Aliado v5 metal_quemado")
			if _shape(value, ["op", "metal", "cantidad"], [], at):
				_enum(value.metal, ["acero"], at + ".metal")
				if not _integer(value.cantidad, 2, 2):
					_error(at + ".cantidad", "el umbral observado requiere dos aceros")
		"metales_quemados":
			var may_use_atium: bool = initial_content_version and card_type == "personaje" and moment == "metal_quemado"
			var allowed_metals: Array[String] = METALS.duplicate()
			if may_use_atium:
				allowed_metals.append("atium")
			if _shape(value, ["op", "metales"], [], at) and _string_list(value["metales"], at + ".metales", allowed_metals.size()):
				if value["metales"].is_empty():
					_error(at, "condición sin metales")
				for metal: String in value["metales"]:
					_enum(metal, allowed_metals, at + ".metales")
		"metal_asignado", "esta_carta_como_metal":
			var training_link: bool = initial_content_version and card_type == "entrenamiento" and value["op"] == "metal_asignado" and moment == "al_jugar"
			var action_link: bool = metal_link_version and card_type == "accion" and moment == ("al_jugar" if value["op"] == "metal_asignado" else "metal_quemado")
			if not action_link and not training_link:
				_error(at + ".op", "vínculo de metal requiere acción v4 o entrenamiento v5 y momento correspondiente")
			if training_link and (not card_metals is Array or card_metals.size() != 2):
				_error(at + ".metales", "entrenamiento requiere una pareja de metales propios")
			if _shape(value, ["op", "metales"], [], at) and _string_list(value["metales"], at + ".metales", 8):
				if value["metales"].is_empty():
					_error(at + ".metales", "vínculo sin metales")
				if initial_content_version and action_link and depth == 0 and value.op == "metal_asignado" \
						and card_metals is Array and card_metals == ["atium"] and value.metales == ["atium"]:
					return
				for metal: Variant in value["metales"]:
					if _enum(metal, METALS, at + ".metales") and (value["op"] == "esta_carta_como_metal" or training_link) and (not card_metals is Array or not metal in card_metals):
						_error(at + ".metales", "el metal aportado debe figurar en la propia carta")
		"todas", "alguna":
			if _shape(value, ["op", "condiciones"], [], at) and _array(value["condiciones"], at + ".condiciones", 1, 16):
				for child: Variant in value["condiciones"]:
					_condition(child, at + ".condiciones", depth + 1, metal_link_version, initial_content_version, card_type, moment, card_metals)
		_:
			_error(at + ".op", "condición desconocida")


# El validador general comprueba campos obligatorios, tipos, IDs y cantidades.
func _atium_resource_primary(abilities: Variant) -> bool:
	if not abilities is Array or abilities.size() != 1 or not abilities[0] is Dictionary:
		return false
	var ability: Dictionary = abilities[0]
	if ability.get("momento") != "al_jugar" or ability.get("limite_por_turno") != null \
			or not ability.get("condicion") is Dictionary \
			or ability.condicion != {"op": "metal_asignado", "metales": ["atium"]}:
		return false
	var effects: Variant = ability.get("efectos")
	if not effects is Array or effects.size() != 2:
		return false
	for i: int in 2:
		var effect: Variant = effects[i]
		if not effect is Dictionary or effect.get("op") != "ganar" or effect.get("objetivo") != "propio" \
				or effect.get("recurso") != ("mision" if i == 0 else "ataque"):
			return false
	return true


func _private_top_pair(ability: Dictionary, ally_observation: bool) -> bool:
	if not ally_observation or not ability.get("condicion") is Dictionary or ability.condicion != {"op": "metales_quemados", "metales": ["laton"]} \
		or not _integer(ability.get("limite_por_turno"), 1, 1):
		return false
	var effects: Variant = ability.get("efectos")
	if not effects is Array or effects.size() != 2 or not effects[0] is Dictionary or not effects[1] is Dictionary:
		return false
	var gain: Dictionary = effects[0]
	return gain.size() == 4 and gain.get("op") is String and gain.op == "ganar" \
		and gain.get("recurso") is String and gain.recurso == "mision" \
		and gain.get("objetivo") is String and gain.objetivo == "propio" \
		and _integer(gain.get("cantidad"), 1, 1) and effects[1].get("op") is String and effects[1].op == "decidir_cima_propia"


func _effects(value: Variant, at: String, depth: int, may_gain_mission: bool = false, prevent_defeat: bool = false, action_play: bool = false, primary_dependency: bool = false, ally_dependency: bool = false, private_top: bool = false) -> void:
	if depth > MAX_DEPTH:
		_error(at, "profundidad máxima excedida")
		return
	if not _array(value, at, 1, 64):
		return
	for index: int in value.size():
		var effect: Variant = value[index]
		var effect_at: String = at + "[%d]" % index
		if not effect is Dictionary or not effect.get("op") is String:
			_error(effect_at, "efecto debe ser objeto con op textual")
			continue
		match effect["op"]:
			"decidir_cima_propia":
				if not private_top or depth != 0:
					_error(effect_at + ".op", "la cima privada requiere Aliado v5, latón observado, límite uno y misión propia previa")
				if _shape(effect, ["op", "objetivo", "origen", "posicion", "opciones", "destino_eliminar", "visibilidad", "reciclar"], [], effect_at):
					_enum(effect.objetivo, ["propio"], effect_at + ".objetivo")
					_enum(effect.origen, ["mazo"], effect_at + ".origen")
					_enum(effect.posicion, ["cima"], effect_at + ".posicion")
					_enum(effect.destino_eliminar, ["eliminadas"], effect_at + ".destino_eliminar")
					_enum(effect.visibilidad, ["privada"], effect_at + ".visibilidad")
					if not effect.opciones is Array or effect.opciones != ["conservar", "eliminar"]:
						_error(effect_at + ".opciones", "se requieren conservar y eliminar en ese orden")
					if not effect.reciclar is bool or effect.reciclar:
						_error(effect_at + ".reciclar", "la consulta no recicla el descarte")
			"sin_efecto":
				_shape(effect, ["op"], [], effect_at)
			"empujar":
				if not action_play or depth != 0:
					_error(effect_at + ".op", "empujar requiere efecto raíz de acción v5 al_jugar")
				if _shape(effect, ["op", "cantidad", "opcional", "origen", "destino", "reponer"], [], effect_at):
					if not _integer(effect.cantidad, 1, 1):
						_error(effect_at + ".cantidad", "este contrato admite Empujar 1")
					_enum(effect.origen, ["mercado"], effect_at + ".origen")
					_enum(effect.destino, ["eliminadas"], effect_at + ".destino")
					for key: String in ["opcional", "reponer"]:
						if not effect[key] is bool or not effect[key]:
							_error(effect_at + "." + key, "se requiere true")
			"derrotar_aliado":
				if not ((action_play and primary_dependency) or ally_dependency) or depth != 0:
					_error(effect_at + ".op", "derrotar_aliado requiere efecto raíz v5 con primaria aplicada y pago de Acción u observación de Aliado")
				if _shape(effect, ["op", "cantidad", "objetivo", "origen", "destino", "respetar_defensor", "admite_reaccion", "gasta_combate"], [], effect_at):
					if not _integer(effect.cantidad, 1, 1):
						_error(effect_at + ".cantidad", "la derrota directa selecciona un aliado")
					_enum(effect.objetivo, ["oponente"], effect_at + ".objetivo")
					_enum(effect.origen, ["juego"], effect_at + ".origen")
					_enum(effect.destino, ["descarte"], effect_at + ".destino")
					for key: String in ["respetar_defensor", "admite_reaccion", "gasta_combate"]:
						if not effect[key] is bool or effect[key] != (key != "gasta_combate"):
							_error(effect_at + "." + key, "valor incompatible con derrota directa protegida y reactiva")
			"evitar_derrota":
				if not prevent_defeat or depth != 0:
					_error(effect_at + ".op", "evitar_derrota requiere reacción a derrota pendiente de aliado")
				if _shape(effect, ["op", "objetivo"], [], effect_at):
					_enum(effect["objetivo"], ["aliado"], effect_at + ".objetivo")
			"pendiente":
				if _shape(effect, ["op", "nota"], [], effect_at):
					_text(effect["nota"], effect_at + ".nota", 2000)
			"ganar", "robar", "curar", "danar", "avanzar", "mover_carta", "refrescar_metal":
				var required: Array = ["op", "cantidad", "objetivo"]
				match effect["op"]:
					"ganar": required.append("recurso")
					"avanzar": required.append("pista")
					"mover_carta": required.append_array(["origen", "destino"])
					"refrescar_metal": required.append("metal")
				if not _shape(effect, required, [], effect_at):
					continue
				_number(effect["cantidad"], effect_at + ".cantidad", 1)
				_enum(effect["objetivo"], TARGETS, effect_at + ".objetivo")
				if effect.has("recurso"):
					if effect["op"] == "ganar" and effect["recurso"] is String and effect["recurso"] == "mision":
						if not may_gain_mission or not effect["objetivo"] is String or effect["objetivo"] != "propio":
							_error(effect_at + ".recurso", "ganar misión requiere tipo y momento admitidos por la versión y objetivo propio")
					else:
						_enum(effect["recurso"], ["recursos", "ataque", "atium", "boxings"], effect_at + ".recurso")
				if effect.has("pista"):
					_enum(effect["pista"], ["entrenamiento", "mision", "dominacion"], effect_at + ".pista")
				if effect.has("metal"):
					_enum(effect["metal"], METALS, effect_at + ".metal")
				if effect.has("origen"):
					_enum(effect["origen"], ZONES, effect_at + ".origen")
					_enum(effect["destino"], ZONES, effect_at + ".destino")
			"elegir":
				if not _shape(effect, ["op", "min", "max", "opciones"], [], effect_at):
					continue
				if _array(effect["opciones"], effect_at + ".opciones", 1, 16):
					if not _integer(effect["min"], 0, effect["opciones"].size()) or not _integer(effect["max"], 1, effect["opciones"].size()) or effect["min"] > effect["max"]:
						_error(effect_at, "límites de elección inválidos")
					for option: Variant in effect["opciones"]:
						_effects(option, effect_at + ".opciones", depth + 1, may_gain_mission, prevent_defeat, action_play, primary_dependency, ally_dependency, private_top)
			_:
				_error(effect_at + ".op", "operación desconocida; declarar pendiente si falta modelarla")


func _has_pending(value: Variant, depth: int = 0) -> bool:
	if depth > MAX_DEPTH + 16:
		return true
	if value is Dictionary:
		var operation: Variant = value.get("op")
		var moment: Variant = value.get("momento")
		if (operation is String and operation == "pendiente") or (moment is String and moment == "pendiente"):
			return true
		for child: Variant in value.values():
			if _has_pending(child, depth + 1):
				return true
	elif value is Array:
		for child: Variant in value:
			if _has_pending(child, depth + 1):
				return true
	return false


func _shape(value: Variant, required: Array, optional: Array, at: String) -> bool:
	if not value is Dictionary:
		_error(at, "se esperaba un objeto; el array legado necesita migración explícita")
		return false
	var valid: bool = true
	for key: String in required:
		if not value.has(key):
			_error(at + "." + key, "campo obligatorio ausente")
			valid = false
	for key: Variant in value:
		if not key in required and not key in optional:
			_error(at + "." + str(key), "campo desconocido")
			valid = false
	return valid


func _array(value: Variant, at: String, minimum: int, maximum: int) -> bool:
	if not value is Array or value.size() < minimum or value.size() > maximum:
		_error(at, "se requiere array con %d–%d elementos" % [minimum, maximum])
		return false
	return true


func _string_list(value: Variant, at: String, maximum: int) -> bool:
	if not _array(value, at, 0, maximum):
		return false
	var seen: Dictionary = {}
	var valid: bool = true
	for item: Variant in value:
		if not _text(item, at, 2000):
			valid = false
		elif seen.has(item):
			_error(at, "valor duplicado")
			valid = false
		else:
			seen[item] = true
	return valid


func _text(value: Variant, at: String, maximum: int) -> bool:
	if not value is String or value.is_empty() or value != value.strip_edges() or value.length() > maximum:
		_error(at, "texto no vacío, sin espacios exteriores, máximo %d caracteres" % maximum)
		return false
	return true


func _identifier(value: Variant, at: String) -> bool:
	if not _text(value, at, 80):
		return false
	var expression: RegEx = RegEx.new()
	expression.compile("^[a-z][a-z0-9_]*$")
	if expression.search(value) == null:
		_error(at, "identificador debe usar minúsculas ASCII, cifras y guion bajo")
		return false
	return true


func _enum(value: Variant, values: Array, at: String) -> bool:
	if not value is String or not value in values:
		_error(at, "valor fuera de enumeración")
		return false
	return true


func _integer(value: Variant, minimum: int = 0, maximum: int = MAX_NUMBER) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(float(value)) and value >= minimum and value <= maximum


func _number(value: Variant, at: String, minimum: int = 0) -> void:
	if not _integer(value, minimum):
		_error(at, "se requiere entero entre %d y %d" % [minimum, MAX_NUMBER])


func _safe_path(value: Variant, at: String, prefix: String) -> bool:
	if not _text(value, at, 512):
		return false
	if not value.begins_with(prefix) or ".." in value or "\\" in value or value.trim_prefix("res://").contains(":"):
		_error(at, "ruta debe permanecer dentro de %s" % prefix)
		return false
	return true


func _error(at: String, message: String) -> void:
	_errors.append(at + ": " + message + ".")
