extends RefCounted
## Preparación cerrada del ensayo combinado, sin prioridad entre varios reactores.
const Base = preload("res://scripts/game/brazo_peltre_setup.gd")
const Cards = preload("res://scripts/game/soldado_setup.gd")
const REACTION: String = "mercado_03_f02_izquierda"

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions()
	result[REACTION] = {"id": REACTION, "tipo": "accion"}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, scenario: String, location: String, multiple: bool, identity: String) -> Dictionary:
	if scenario not in ["normal", "uno", "dos", "tres"] or location not in ["mano", "descarte"]:
		return {}
	var s: Dictionary = Base.create(match_id, count, "p2", target, false, scenario, multiple, identity)
	if s.is_empty() or owner not in s.player_order:
		return {}
	Cards.add_card(s, "esconderse", REACTION, owner, location)
	return s
