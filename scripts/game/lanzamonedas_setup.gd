extends RefCounted
## Fixture cerrado de autoridad; no prepara el producto ni admite estados de clientes.
const Base = preload("res://scripts/game/esconderse_setup.gd")
const Soldier = preload("res://scripts/game/soldado_setup.gd")
const CARD: String = "mercado_01_f02_derecha"

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions()
	result[CARD] = {"id": CARD, "tipo": "aliado", "rasgos": {"escudos": 3}}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, scenario: String, location: String, ally_location: String, identity: String) -> Dictionary:
	if scenario not in ["normal", "defensores"] or ally_location not in ["mano", "juego"]:
		return {}
	var s: Dictionary = Base.create(match_id, count, owner, target, scenario, location, identity)
	if s.is_empty():
		return {}
	Soldier.add_card(s, "lanzamonedas", CARD, "p1", ally_location)
	var p: Dictionary = s.players[0]
	p.turn_resources.ataque = 0
	p.metals = []
	for i: int in [1, 2]:
		p.metals.append({"token_id": "p1_acero_%d" % i, "metal": "acero", "exhausted": false, "used_this_turn": false})
	return s
