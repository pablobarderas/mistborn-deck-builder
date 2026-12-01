extends RefCounted
## Preparación técnica cerrada; no admite snapshots ni contenido de cliente.
const Base = preload("res://scripts/game/soldado_setup.gd")
const CARD: String = "mercado_06_f01_izquierda"
const SCENARIOS: Array[String] = ["normal", "baja_salud", "final", "defensor"]

static func definitions() -> Dictionary:
	var result: Dictionary = Base.definitions()
	result[CARD] = {"id": CARD, "tipo": "accion", "rasgos": {"escudos": 2}}
	return result

static func create(match_id: String, count: int, owner: String, target: Variant, scenario: String, location: String, identity: String) -> Dictionary:
	if scenario not in SCENARIOS or location not in ["mano", "descarte"]:
		return {}
	var initial: Dictionary = Base.create(match_id, count, "p2", target, true, "final" if scenario == "final" else "normal", identity)
	if initial.is_empty() or owner not in initial.player_order:
		return {}
	initial.zones.p2_mano.cards.erase("soldado")
	if scenario == "defensor":
		initial.zones.p2_juego.cards.append("soldado")
	else:
		initial.instances.erase("soldado")
	if scenario == "baja_salud":
		for p: Dictionary in initial.players:
			p.health = 3
	Base.add_card(initial, "nube", CARD, owner, location)
	return initial
