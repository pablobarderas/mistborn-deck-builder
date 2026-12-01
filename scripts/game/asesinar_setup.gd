extends RefCounted
## Fixture de autoridad; no prepara el producto ni admite estados de clientes.
const Base = preload("res://scripts/game/esconderse_setup.gd")
const Soldier = preload("res://scripts/game/soldado_setup.gd")
const CARD: String = "mercado_02_f03_izquierda"

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions()
	result[CARD] = {"id": CARD, "tipo": "accion", "metales": ["acero", "hierro"]}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, scenario: String, location: String, identity: String) -> Dictionary:
	if scenario not in ["normal", "defensores", "mercado_agotado", "mercado_reciclado", "refresco_acero", "refresco_hierro"]:
		return {}
	var s: Dictionary = Base.create(match_id, count, owner, target, "defensores" if scenario == "defensores" else "normal", location, identity)
	if s.is_empty():
		return {}
	Soldier.add_card(s, "asesinar", CARD, "p1", "mano")
	var p: Dictionary = s.players[0]
	p.turn_resources.ataque = 0
	p.metals = []
	for i: int in [1, 2]:
		p.metals.append({"token_id": "p1_acero_%d" % i, "metal": "acero", "exhausted": scenario == "refresco_acero" and i == 1, "used_this_turn": false})
	p.metals.append({"token_id": "p1_hierro_1", "metal": "hierro", "exhausted": scenario == "refresco_hierro", "used_this_turn": false})
	if scenario not in ["mercado_agotado", "mercado_reciclado"]:
		s.instances["mercado_repuesto"] = {"instance_id": "mercado_repuesto", "definition_id": "fixture_market", "owner_id": null, "state": {"ability_uses": {}, "flags": {}}}
		s.zones.mazo_mercado.cards.append("mercado_repuesto")
	if scenario == "mercado_reciclado":
		for id: String in ["eliminada_a", "eliminada_b"]:
			s.instances[id] = {"instance_id": id, "definition_id": "fixture_market", "owner_id": "p2", "state": {"ability_uses": {"fixture_use": 1}, "flags": {"fixture_flag": true}}}
			s.zones.eliminadas.cards.append(id)
	return s
