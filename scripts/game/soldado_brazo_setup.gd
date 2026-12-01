extends RefCounted
## Dos aliados reales en un escenario cerrado de autoridad; no preparacion oficial.
const Base = preload("res://scripts/game/soldado_setup.gd")
const SOLDADO: String = "mercado_05_f01_derecha"
const BRAZO: String = "mercado_02_f04_derecha"

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions()
	result[BRAZO] = {"id": BRAZO, "tipo": "aliado", "rasgos": {"escudos": 3}}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, in_hand: bool, scenario: String, identity: String) -> Dictionary:
	var base_scenario: String = "normal" if scenario in ["limite", "limite_exacto", "limite_soldado"] else scenario
	var s: Dictionary = Base.create(match_id, count, owner, target, in_hand, base_scenario, identity)
	if s.is_empty():
		return {}
	Base.add_card(s, "brazo_peltre", BRAZO, owner, "mano" if in_hand else "juego")
	if scenario == "limite":
		s.players[0].turn_resources.ataque = 9223372036854775806
	elif scenario == "limite_exacto":
		s.players[0].turn_resources.ataque = 9223372036854775804
	elif scenario == "limite_soldado":
		s.players[0].turn_resources.ataque = 9223372036854775807
	return s
