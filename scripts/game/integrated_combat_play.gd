extends "res://scripts/game/local_competitive_play.gd"
## Corte local cerrado E2 + dos Defensores; no admite contenido al producto.

const DefenderCombat = preload("res://scripts/game/soldado_brazo_combat.gd")
const PROFILE: String = "e3_integrated_combat_v1_snapshot8"
const DESCRIPTOR_HASH: String = "51ad622fc6d590e360f833862e30a78cd0c99f40775b4133695034a5a0ea290c"
const ALLIES: Dictionary = {"mercado_05_f01_derecha": ["soldado", 1], "mercado_02_f04_derecha": ["brazo_peltre", 2]}
const ALLY_MARK: String = "integrated_peltre_turn"


func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["jugar_aliado"] = _play_ally
	_handlers["activar_aliado"] = _activate_ally
	_handlers["atacar_aliado"] = _attack_ally


func _expected_identity() -> String:
	return PROFILE + "_" + Funding._canonical_content([_catalog, _manifest, _descriptor_digest()]).sha256_text()


static func _descriptor_text(name: String) -> String:
	return FileAccess.get_file_as_string("res://data/" + name + ".json").replace("\r\n", "\n")


static func _descriptor_digest() -> String:
	return (_descriptor_text("soldado").sha256_text() + _descriptor_text("brazo_peltre").sha256_text()).sha256_text()


func _closed_content() -> bool:
	if _descriptor_digest() != DESCRIPTOR_HASH or not super._closed_content():
		return false
	var counts: Dictionary = {}
	for id: String in _manifest.market_cards:
		counts[id] = counts.get(id, 0) + 1
	var expected: Dictionary = _market_counts()
	for id: String in expected:
		if counts.get(id, 0) != expected[id]:
			return false
	return counts.size() == expected.size()


func _market_counts() -> Dictionary:
	return {"e2_mision": 20, "e2_combate": 20, "e2_monedas": 20, "e2_equilibrio": 20,
		"mercado_05_f01_derecha": 1, "mercado_02_f04_derecha": 1}


func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id not in ALLIES:
		return super._market_definition_supported(definition)
	var descriptor: Variant = JSON.parse_string(_descriptor_text(ALLIES[definition.id][0]))
	if not descriptor is Dictionary or not Catalog.new().validate(descriptor).ok:
		return false
	var expected: Dictionary = descriptor.cartas[0].duplicate(true)
	# La Defensa permanece en rasgos; el ensayo no promociona la operación pendiente.
	expected.habilidades.remove_at(1)
	expected.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	if not Funding._same_descriptor(definition, expected):
		return false
	# Vincular también la fuente declarada; no basta con copiar la ficha.
	for source: Dictionary in _catalog.fuentes:
		if source.id == descriptor.fuentes[0].id:
			return Funding._same_descriptor(source, descriptor.fuentes[0])
	return false


func _play_ally(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	var card: Dictionary = _owned_ally(candidate, owner, payload)
	if card.is_empty() or payload.instance_id not in zone(candidate, "mano", owner).cards:
		return "accion_ilegal"
	_move(candidate, owner, payload.instance_id)
	return ""


func _owned_ally(candidate: Dictionary, owner: String, payload: Dictionary) -> Dictionary:
	if candidate.turn.phase != "libre" or not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return {}
	var card: Dictionary = candidate.instances.get(payload.instance_id, {})
	if card.get("owner_id") != owner or card.get("definition_id") not in ALLIES:
		return {}
	return card


func _activate_ally(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	var card: Dictionary = _owned_ally(candidate, owner, payload)
	if card.is_empty() or payload.instance_id not in zone(candidate, "juego", owner).cards:
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(candidate, owner)
	if player.burned.get("peltre", 0) < 1 or card.state.ability_uses.get(ALLY_MARK, 0) == candidate.turn.number:
		return "accion_ilegal"
	if not _gain(player, 0, ALLIES[card.definition_id][1], 0, 0):
		return "estado_invalido"
	card.state.ability_uses[ALLY_MARK] = candidate.turn.number
	return ""


func _purchase_primary(candidate: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id not in ALLIES:
		return super._purchase_primary(candidate, owner, definition)
	# REG-031: nivel II ejecuta la primaria sin quemar metal, después la base elimina.
	return "" if _gain(Funding._funding_player(candidate, owner), 0, ALLIES[definition.id][1], 0, 0) else "estado_invalido"


func _attack_ally(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	var card: Dictionary = candidate.instances.get(payload.instance_id, {})
	# El mercado comparte estado con juego: sus instancias aún no tienen dueño.
	if card.get("owner_id") is not String or card.get("definition_id") not in ALLIES:
		return "accion_ilegal"
	return DefenderCombat.apply(candidate, owner, "atacar_aliado", payload)


func _combat(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["damage", "target_order", "pass_target_id"]) or payload.pass_target_id != null:
		return "formato_invalido"
	var error: String = DefenderCombat.apply(candidate, owner, "resolver_combate", {"damage": payload.damage, "target_order": payload.target_order})
	if not error.is_empty():
		return error
	if candidate.turn.counters.has("soldado_brazo_atacante"):
		candidate.turn.counters = {"e2_combat_owner": candidate.turn.counters.soldado_brazo_atacante}
	elif candidate.turn.counters.has("soldado_brazo_resuelto"):
		candidate.turn.counters = {"e2_combat_resuelto": 1}
	return ""


func _burn(candidate: Dictionary, owner: String, metal: String, origin: Dictionary) -> String:
	var player: Dictionary = Funding._funding_player(candidate, owner)
	if player.burned.get(metal, 0) == Registry.MAX_INT:
		return "estado_invalido"
	if origin.get("tipo") in ["ficha", "fulgurar"]:
		for token: Dictionary in player.metals:
			if token.token_id == origin.get("id") and token.metal == "atium" and player.burned.get("atium", 0) == Registry.MAX_INT:
				return "estado_invalido"
	return super._burn(candidate, owner, metal, origin)


func _dispatch(candidate: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"jugar_aliado": return _play_ally(candidate, owner, payload, rng)
		"activar_aliado": return _activate_ally(candidate, owner, payload, rng)
		"atacar_aliado": return _attack_ally(candidate, owner, payload, rng)
	return super._dispatch(candidate, owner, kind, payload, rng)
