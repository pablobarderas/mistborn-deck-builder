extends RefCounted
## Escenarios técnicos deterministas, nunca preparación oficial ni estado de cliente.
const V = preload("res://scripts/game/state_validator.gd")
const FIXTURE_DEFENDER: String = "fixture_defender_3"
const CARD: String = "mercado_05_f01_derecha"
const SCENARIOS: Dictionary = {"normal": [7, 10], "uno": [1, 10], "dos": [2, 10], "tres": [3, 10], "final": [30, 3]}

static func definitions(multiple_defenders: bool = false) -> Dictionary:
	var result: Dictionary = {CARD: {"id": CARD, "tipo": "aliado", "rasgos": {"escudos": 2}}, "fixture_ally": {"id": "fixture_ally", "tipo": "aliado", "rasgos": {"escudos": 2}}, "fixture_hidden": {"id": "fixture_hidden", "tipo": "accion"}}

	if multiple_defenders:
		result[FIXTURE_DEFENDER] = {"id": FIXTURE_DEFENDER, "tipo": "aliado", "rasgos": {"escudos": 3}}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, in_hand: bool, scenario: String, identity: String, multiple_defenders: bool = false) -> Dictionary:
	if count < 2 or count > 4 or not SCENARIOS.has(scenario):
		return {}
	var s: Dictionary = {"version_esquema": V.SCHEMA_VERSION, "version_motor": V.ENGINE_VERSION, "catalog_id": identity, "match_id": match_id, "mode": "competitivo", "revision": 0, "lifecycle": "en_curso", "players": [], "player_order": [], "instances": {}, "zones": {}, "turn": {"number": 1, "active_id": "p1", "phase": "libre", "counters": {}}, "missions": {}, "target_id": target, "rival": null, "resolution": null, "outcome": null, "authority": {"rng_seed": 101, "rng_state": 456, "next_id": 1, "receipts": {}, "completed_sequences": {}, "mission_permanents": {}}}
	for index: int in count:
		var id: String = "p%d" % (index + 1)
		s.player_order.append(id)
		s.players.append({"player_id": id, "name": "Prueba " + id, "eliminated": false, "health": SCENARIOS[scenario][1], "character_id": null, "training_track_id": null, "persistent": {"atium": 0, "boxings": 0}, "turn_resources": {"recursos": 0, "ataque": SCENARIOS[scenario][0], "mision": 0}, "training": 0, "ability_uses": {}, "metals": [{"token_id": id + "_peltre_1", "metal": "peltre", "exhausted": false, "used_this_turn": false}, {"token_id": id + "_peltre_2", "metal": "peltre", "exhausted": false, "used_this_turn": false}], "burned": {}, "burn_limit": 2})
		for kind: String in V.PLAYER_ZONES:
			add_zone(s, id + "_" + kind, kind, id)
		add_card(s, id + "_aliado", "fixture_ally", id, "juego")
		add_card(s, id + "_oculta", "fixture_hidden", id, "mano")
	for kind: String in ["mazo_mercado", "mercado", "eliminadas"]:
		add_zone(s, kind, kind, null)
	if owner not in s.player_order or (target != null and (count < 3 or target not in s.player_order)) or (count >= 3 and target == null):
		return {}
	add_card(s, "soldado", CARD, owner, "mano" if in_hand else "juego")
	if multiple_defenders:
		add_card(s, "defensor_ficticio", FIXTURE_DEFENDER, owner, "juego")
	return s

static func add_zone(s: Dictionary, id: String, kind: String, owner: Variant) -> void:
	s.zones[id] = {"zone_id": id, "kind": kind, "holder_id": owner, "cards": []}

static func add_card(s: Dictionary, id: String, definition: String, owner: String, kind: String) -> void:
	s.instances[id] = {"instance_id": id, "definition_id": definition, "owner_id": owner, "state": {"ability_uses": {}, "flags": {}}}
	s.zones[owner + "_" + kind].cards.append(id)
