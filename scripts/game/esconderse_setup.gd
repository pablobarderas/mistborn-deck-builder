extends RefCounted
## Fixture de ensayo; el orden de instancias no define prioridad reglamentaria.
const Base = preload("res://scripts/game/soldado_setup.gd")
const CARD: String = "mercado_03_f02_izquierda"

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions(true)
	result[CARD] = {"id": CARD, "tipo": "accion"}
	result.fixture_market = {"id": "fixture_market", "tipo": "accion"}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, scenario: String, location: String, identity: String) -> Dictionary:
	if scenario not in ["normal", "defensores", "sin_combate"] or location not in ["mano", "descarte"]:
		return {}
	var s: Dictionary = Base.create(match_id, count, "p2", target, false, "normal", identity, scenario == "defensores")
	if s.is_empty() or owner not in s.player_order:
		return {}
	if scenario == "sin_combate":
		s.players[0].turn_resources.ataque = 0
	Base.add_card(s, "esconderse", CARD, owner, location)
	for id: String in ["mercado_a", "mercado_b"]:
		s.instances[id] = {"instance_id": id, "definition_id": "fixture_market", "owner_id": null, "state": {"ability_uses": {}, "flags": {}}}
		s.zones.mercado.cards.append(id)
	return s
