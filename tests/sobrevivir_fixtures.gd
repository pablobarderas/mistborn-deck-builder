extends RefCounted
## Sólo Sobrevivir/misiones son reales. El combustible y demás componentes son
## fixtures ficticios; la revisión verificada de Sobrevivir existe sólo en memoria.

const F = preload("res://tests/integrated_missions_fixtures.gd")
const Play = preload("res://scripts/game/sobrevivir_play.gd")
const Rules = preload("res://scripts/game/sobrevivir_rules.gd")
const E32_PATH: String = "res://evidencia_local/src_005/actual/mercado.1.png"


static func draft(_prefer_e32: bool = false) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/sobrevivir.json"))


static func catalog(prefer_e32: bool = false) -> Dictionary:
	var document: Dictionary = F.Missions.catalog()
	var card: Dictionary = draft(prefer_e32)
	document.version_esquema = 4
	document.id_catalogo = "sobrevivir_isolated_fixture"
	document.fuentes.append_array(card.fuentes)
	card.cartas[0].revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	document.cartas.append(card.cartas[0])
	# v4 exige fuente física en TODAS las acciones verificadas. Esta fuente es
	# deliberadamente un fixture, nunca acreditación del contenido del juego.
	for source: Dictionary in document.fuentes:
		if source.id == "FIXTURE":
			source.tipo = "carta_fisica"
			source.sha256 = FileAccess.get_sha256(source.ruta)
	for definition: Dictionary in document.cartas:
		if definition.id == "test_action":
			definition.metales = ["peltre"]
	return document


static func inerts(document: Dictionary) -> Dictionary:
	var result: Dictionary = F.Missions.descriptors(document, false)
	result.erase("mercado_01_f01_izquierda")
	return result


static func engine(document: Dictionary = {}) -> Play:
	if document.is_empty():
		document = catalog(true)
	return Play.new(document, inerts(document), F.Missions.training_profile(document), F.Missions.descriptors(document, true))


static func snapshot(count: int = 2, numbers: Array = [1, 5, 8], prefer_e32: bool = false) -> Dictionary:
	var state: Dictionary = F.snapshot(numbers, count)
	state.turn.number = 1
	state.players[0].health = 30
	state.catalog_id = Play.identity_for(catalog(prefer_e32))
	state.instances.c1.definition_id = "mercado_01_f01_izquierda"
	state.zones.p1_mazo.cards.erase("c2")
	state.zones.p1_mano.cards.append("c2")
	for player: Dictionary in state.players:
		player.turn_resources = {"recursos": 0, "ataque": 0, "mision": 0}
		player.burned = {}
		for token: Dictionary in player.metals:
			token.used_this_turn = false
		player.burn_limit = 1
		player.metals.append({"token_id": "peltre_" + player.player_id, "metal": "peltre", "exhausted": false, "used_this_turn": false})
	return state


static func payload(route: String = "primaria", apply_effect: bool = true, source: String = "peltre_p1", metal: Variant = "peltre") -> Dictionary:
	return {"instance_id": "c1", "ruta": route, "aplicar": apply_effect, "metal": metal,
		"origen": {} if route == "metal" or not apply_effect else {"tipo": "carta" if source in ["c2", "c3"] else "ficha", "id": source}}


static func intent(state: Dictionary, payload_value: Dictionary, id: String = "sobrevivir") -> Dictionary:
	return F.intent(state, id, "jugar_sobrevivir", payload_value)
