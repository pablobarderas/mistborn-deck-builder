extends RefCounted
## Activación ordinaria aislada. El motor aplica el resultado sobre un candidato.
const Registry = preload("res://scripts/game/sequence_registry.gd")
const CARD := "mercado_08_f03_izquierda"
const HASH := "01bfd9ea97f170b755f1e10a466f57d35e49bade8a762594beabd8bbd1a6a31e"
const PROFILE := "rebelde_aislado_v1_" + HASH
const INTEGRATED_PROFILE := "e3_integrated_rebelde_v1_snapshot9"
const MARK := "rebelde_turno"


static func activate(state: Dictionary, actor: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if state.catalog_id != PROFILE:
		return "accion_ilegal"
	return activate_normal(state, actor, payload)


static func activate_normal(state: Dictionary, actor: String, payload: Dictionary) -> String:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	if state.mode != "competitivo" or state.lifecycle != "en_curso" \
			or state.turn.active_id != actor or state.turn.phase != "libre" or state.resolution != null:
		return "accion_ilegal"
	var card: Dictionary = state.instances.get(payload.instance_id, {})
	if card.get("definition_id") != CARD or card.owner_id != actor:
		return "accion_ilegal"
	var in_play := false
	for zone: Dictionary in state.zones.values():
		if zone.holder_id == actor and zone.kind == "juego" and payload.instance_id in zone.cards:
			in_play = true
			break
	if not in_play or card.state.ability_uses.get(MARK, 0) == state.turn.number:
		return "accion_ilegal"
	for player: Dictionary in state.players:
		if player.player_id != actor:
			continue
		var zinc: Variant = player.burned.get("zinc", 0)
		if player.eliminated or not zinc is int or zinc < 1 or player.turn_resources.ataque > Registry.MAX_INT - 2:
			return "accion_ilegal"
		player.turn_resources.ataque += 2
		card.state.ability_uses[MARK] = state.turn.number
		return ""
	return "accion_ilegal"
