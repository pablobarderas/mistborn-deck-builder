extends RefCounted
## Escenarios cerrados de autoridad; no preparaci?n oficial ni estado de cliente.
const Base = preload("res://scripts/game/soldado_setup.gd")
const CARD: String = "mercado_02_f04_derecha"
const FIXTURE_DEFENDER: String = "fixture_defender_2"

static func definitions() -> Dictionary:
	return {CARD: {"id": CARD, "tipo": "aliado", "rasgos": {"escudos": 3}}, "fixture_ally": {"id": "fixture_ally", "tipo": "aliado", "rasgos": {"escudos": 2}}, "fixture_hidden": {"id": "fixture_hidden", "tipo": "accion"}, FIXTURE_DEFENDER: {"id": FIXTURE_DEFENDER, "tipo": "aliado", "rasgos": {"escudos": 2}}}

static func create(match_id: String, count: int, owner: String, target: Variant, in_hand: bool, scenario: String, multiple: bool, identity: String) -> Dictionary:
	var base_scenario: String = "normal" if scenario in ["limite", "limite_exacto"] else scenario
	var s: Dictionary = Base.create(match_id, count, owner, target, in_hand, base_scenario, identity, multiple)
	if s.is_empty():
		return {}
	var card: Dictionary = s.instances.soldado
	s.instances.erase("soldado")
	card.instance_id = "brazo_peltre"
	card.definition_id = CARD
	s.instances["brazo_peltre"] = card
	var zone: Dictionary = s.zones[owner + ("_mano" if in_hand else "_juego")]
	zone.cards[zone.cards.find("soldado")] = "brazo_peltre"
	if multiple:
		s.instances.defensor_ficticio.definition_id = FIXTURE_DEFENDER
	if scenario in ["limite", "limite_exacto"]:
		s.players[0].turn_resources.ataque = 9223372036854775806
	if scenario == "limite_exacto":
		s.players[0].turn_resources.ataque = 9223372036854775805
	return s
