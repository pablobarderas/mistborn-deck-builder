extends "res://scripts/game/integrated_asesinar_play.gd"
## Autoridad cerrada de ensayo: Lanzamonedas con Asesinar y las familias anteriores.
const LAN_CARD: String = "mercado_01_f02_derecha"
const LAN_PROFILE: String = "e3_integrated_lanzamonedas_v1_snapshot8"
const LAN_HASH: String = "dbb45c4c89ffb3826b2c452be0c1ac6c2970d99f6766cf2aa2bef4e2926ca36b"
const LAN_PROGRAM: String = "integrated_lanzamonedas_reaction_v1"
const LAN_PRIMARY: String = "lanzamonedas_primary_turn"
const LAN_ADD: String = "lanzamonedas_add_turn"
const LAN_ALLIES: Array[String] = [LAN_CARD, "mercado_05_f01_derecha", "mercado_02_f04_derecha"]

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["activar_lanzamonedas"] = _activate_lanzamonedas
	_handlers["adicional_lanzamonedas"] = _additional_lanzamonedas
	_selectors["adicional_lanzamonedas"] = _select_lanzamonedas
	_starters["adicional_lanzamonedas"] = _start_lanzamonedas

static func _lanzamonedas_text() -> String:
	return FileAccess.get_file_as_string("res://data/lanzamonedas.json").replace("\r\n", "\n")

func _expected_identity() -> String:
	return LAN_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _lanzamonedas_text().sha256_text()]).sha256_text()

func _closed_content() -> bool:
	return _lanzamonedas_text().sha256_text() == LAN_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 16
	counts[LAN_CARD] = 1
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != LAN_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_lanzamonedas_text())
	if not document is Dictionary or not Catalog.new().validate(document).ok:
		return false
	var expected: Dictionary = document.cartas[0].duplicate(true)
	expected.revision = {"estado": "verificada", "idioma_verificado": true, "dudas": []}
	if not Funding._same_descriptor(definition, expected):
		return false
	for source: Dictionary in _catalog.fuentes:
		if source.id == document.fuentes[0].id:
			return Funding._same_descriptor(source, document.fuentes[0])
	return false

func _owned_ally(state: Dictionary, owner: String, payload: Dictionary) -> Dictionary:
	if state.turn.phase != "libre" or not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return {}
	var card: Dictionary = state.instances.get(payload.instance_id, {})
	return card if card.get("owner_id") == owner and card.get("definition_id") in LAN_ALLIES else {}

func _activate_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("instance_id"), {}).get("definition_id") == LAN_CARD:
		return "accion_ilegal"
	return super._activate_ally(state, owner, payload, rng)

func _activate_lanzamonedas(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	var card: Dictionary = _owned_ally(state, owner, payload)
	if card.get("definition_id") != LAN_CARD or payload.instance_id not in zone(state, "juego", owner).cards:
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	if player.burned.get("acero", 0) < 1 or card.state.ability_uses.get(LAN_PRIMARY, 0) == state.turn.number:
		return "accion_ilegal"
	if not _gain(player, 0, 2, 0, 0):
		return "estado_invalido"
	card.state.ability_uses[LAN_PRIMARY] = state.turn.number
	return ""

func _purchase_primary(state: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == LAN_CARD:
		return "" if _gain(Funding._funding_player(state, owner), 0, 2, 0, 0) else "estado_invalido"
	return super._purchase_primary(state, owner, definition)

static func _legal_rival_ally(state: Dictionary, owner: String, id: Variant) -> bool:
	if not Registry.valid_id(id):
		return false
	var ally: Dictionary = state.instances.get(id, {})
	return ally.get("owner_id") is String and ally.owner_id != owner and ally.get("definition_id") in LAN_ALLIES \
		and not Funding._funding_player(state, ally.owner_id).eliminated and id in state.zones[ally.owner_id + "_juego"].cards \
		and (DefenderCombat.protectors(state, ally.owner_id).is_empty() or DefenderCombat.is_defender(ally.definition_id))

func _additional_lanzamonedas(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "ally_id"]) or not Registry.valid_id(payload.instance_id) or not Registry.valid_id(payload.ally_id):
		return "formato_invalido"
	var card: Dictionary = _owned_ally(state, owner, {"instance_id": payload.instance_id})
	if card.get("definition_id") != LAN_CARD or payload.instance_id not in zone(state, "juego", owner).cards \
		or Funding._funding_player(state, owner).burned.get("acero", 0) < 2 \
		or card.state.ability_uses.get(LAN_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(LAN_ADD, 0) == state.turn.number \
		or not _legal_rival_ally(state, owner, payload.ally_id):
		return "accion_ilegal"
	card.state.ability_uses[LAN_ADD] = state.turn.number
	DefenderCombat.defeat(state, payload.ally_id)
	return ""

func _select_lanzamonedas(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var error: String = _additional_lanzamonedas(state.duplicate(true), owner, payload, RandomNumberGenerator.new())
	if not error.is_empty():
		return error
	var reactors: Array[String] = _eligible_reactors(state, owner)
	if reactors.size() > 1:
		return "accion_ilegal"
	return Route.SEQUENCE if reactors.size() == 1 else Route.DIRECT

func _start_lanzamonedas(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var route: Variant = _select_lanzamonedas(state, owner, payload)
	if route != Route.SEQUENCE:
		return route if route is String else "accion_ilegal"
	return {"program_id": LAN_PROGRAM, "source_id": payload.instance_id, "recipients": [_eligible_reactors(state, owner)[0]],
		"context": {"owner_id": owner, "turn_number": state.turn.number, "entry_phase": "libre", "occurrence_id": "lanzamonedas_" + str(state.authority.next_id),
			"card_id": payload.instance_id, "ally_id": payload.ally_id, "reactor_id": _eligible_reactors(state, owner)[0],
			"attack_before": Funding._funding_player(state, owner).turn_resources.ataque}}

func _attack_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	if state.instances.get(payload.instance_id, {}).get("definition_id") != LAN_CARD:
		return super._attack_ally(state, owner, payload, rng)
	if state.turn.phase != "combate" or not state.turn.counters.is_empty() or not _legal_rival_ally(state, owner, payload.instance_id):
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	if player.turn_resources.ataque < 3:
		return "accion_ilegal"
	player.turn_resources.ataque -= 3
	DefenderCombat.defeat(state, payload.instance_id)
	return ""

func _additional_asesinar(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("ally_id"), {}).get("definition_id") != LAN_CARD:
		return super._additional_asesinar(state, owner, payload, rng)
	if not Registry.exact_keys(payload, ["instance_id", "origen", "ally_id"]) or not payload.origen is Dictionary or not Registry.valid_id(payload.ally_id):
		return "formato_invalido"
	if not _owned_asesinar(state, owner, payload.instance_id, "juego") or payload.origen.get("id") == payload.instance_id:
		return "accion_ilegal"
	var card: Dictionary = state.instances[payload.instance_id]
	if card.state.ability_uses.get(ASE_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(ASE_ADD, 0) == state.turn.number \
		or not _legal_rival_ally(state, owner, payload.ally_id):
		return "accion_ilegal"
	var error: String = _burn(state, owner, "acero", payload.origen)
	if not error.is_empty():
		return error
	card.state.ability_uses[ASE_ADD] = state.turn.number
	DefenderCombat.defeat(state, payload.ally_id)
	return ""

func _sequence_registration() -> Dictionary:
	var registration: Dictionary = super._sequence_registration()
	registration.programs[HIDE_PROGRAM].binding = _binding_extended_attack
	registration.operations.hide_pay.execute = _reserve_extended_attack
	registration.programs[ASE_PROGRAM].binding = _binding_extended_asesinar
	registration.operations["lanzamonedas_mark"] = {"params": {}, "validate_params": _empty_params, "execute": _reserve_lanzamonedas}
	registration.programs[LAN_PROGRAM] = {"steps": [{"step_id": "mark", "operation": "lanzamonedas_mark", "params": {}},
		{"step_id": "react", "operation": "hide_react", "params": {}}],
		"context": {"owner_id": "player_id", "turn_number": "int", "entry_phase": "id", "occurrence_id": "id", "ally_id": "instance_id",
			"card_id": "instance_id", "reactor_id": "player_id", "attack_before": "int"},
		"scope": _scope_reaction, "binding": _binding_lanzamonedas, "allow_null_source": false}
	return registration

func _sequence_program_allowed(id: String) -> bool:
	return id == LAN_PROGRAM or super._sequence_program_allowed(id)

static func _reserve_lanzamonedas(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty():
		return false
	state.instances[context.card_id].state.ability_uses[LAN_ADD] = state.turn.number
	return true

static func _binding_lanzamonedas(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	if resolution.program_id != LAN_PROGRAM or resolution.source_id != c.card_id or c.entry_phase != "libre" or state.turn.phase != "libre" \
		or not state.turn.counters.is_empty() or cursor not in [0, 1, 2] or c.reactor_id == c.owner_id or c.attack_before < 0 \
		or Funding._funding_player(state, c.owner_id).turn_resources.ataque != c.attack_before \
		or Funding._funding_player(state, c.owner_id).burned.get("acero", 0) < 2:
		return false
	var card: Dictionary = state.instances.get(resolution.source_id, {})
	if card.get("definition_id") != LAN_CARD or card.owner_id != c.owner_id or resolution.source_id not in state.zones[c.owner_id + "_juego"].cards \
		or card.state.ability_uses.get(LAN_PRIMARY, 0) != state.turn.number or (card.state.ability_uses.get(LAN_ADD, 0) == state.turn.number) != (cursor > 0):
		return false
	var ally: Dictionary = state.instances.get(c.ally_id, {})
	if ally.get("owner_id") is not String or ally.get("definition_id") not in LAN_ALLIES or ally.owner_id == c.owner_id:
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	if (cursor < 2 and not _legal_rival_ally(state, c.owner_id, c.ally_id)) or (cursor == 2 and not in_game and c.ally_id not in state.zones[ally.owner_id + "_descarte"].cards):
		return false
	return cursor == 2 or _eligible_reactors(state, c.owner_id) == [c.reactor_id]

func _dispatch(state: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"activar_lanzamonedas": return _activate_lanzamonedas(state, owner, payload, rng)
		"adicional_lanzamonedas": return _additional_lanzamonedas(state, owner, payload, rng)
	return super._dispatch(state, owner, kind, payload, rng)

static func _binding_extended_attack(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	if resolution.program_id != HIDE_PROGRAM or resolution.source_id != c.ally_id or c.entry_phase != "combate" \
		or state.turn.phase != "combate" or not state.turn.counters.is_empty() or c.reactor_id == c.owner_id \
		or c.cost < 1 or c.attack_before < c.cost or cursor not in [0, 1, 2]:
		return false
	var ally: Dictionary = state.instances.get(c.ally_id, {})
	if ally.get("owner_id") is not String or ally.get("definition_id") not in LAN_ALLIES:
		return false
	var expected_cost: int = 3 if ally.definition_id == LAN_CARD else DefenderCombat.defense(ally.definition_id)
	if c.cost != expected_cost or (cursor < 2 and not _legal_rival_ally(state, c.owner_id, c.ally_id)):
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	var in_discard: bool = c.ally_id in state.zones[ally.owner_id + "_descarte"].cards
	if (cursor < 2 and not in_game) or (cursor == 2 and not (in_game or in_discard)):
		return false
	var reactor: Dictionary = Funding._funding_player(state, c.reactor_id)
	if reactor.is_empty() or reactor.eliminated:
		return false
	if cursor < 2 and (c.reactor_id not in _eligible_reactors(state, c.owner_id) \
		or _eligible_reactors(state, c.owner_id).size() != 1):
		return false
	var attack: int = Funding._funding_player(state, c.owner_id).turn_resources.ataque
	return attack == c.attack_before - (c.cost if cursor > 0 else 0)

static func _binding_extended_asesinar(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	if resolution.program_id != ASE_PROGRAM or resolution.source_id != c.card_id or c.entry_phase != "libre" or state.turn.phase != "libre" or not state.turn.counters.is_empty() \
		or cursor not in [0, 1, 2] or c.reactor_id == c.owner_id or c.attack_before < 0 \
		or Funding._funding_player(state, c.owner_id).turn_resources.ataque != c.attack_before:
		return false
	if state.instances.get(resolution.source_id, {}).get("definition_id") != ASE_CARD or state.instances[resolution.source_id].owner_id != c.owner_id or resolution.source_id not in state.zones[c.owner_id + "_juego"].cards:
		return false
	var card: Dictionary = state.instances[resolution.source_id]
	if card.state.ability_uses.get(ASE_PRIMARY, 0) != state.turn.number or (card.state.ability_uses.get(ASE_ADD, 0) == state.turn.number) != (cursor > 0):
		return false
	var ally: Dictionary = state.instances.get(c.ally_id, {})
	if ally.get("owner_id") is not String or ally.get("definition_id") not in LAN_ALLIES or ally.owner_id == c.owner_id:
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	if (cursor < 2 and not _legal_rival_ally(state, c.owner_id, c.ally_id)) or (cursor == 2 and not in_game and c.ally_id not in state.zones[ally.owner_id + "_descarte"].cards):
		return false
	return cursor == 2 or _eligible_reactors(state, c.owner_id) == [c.reactor_id]

static func _reserve_extended_attack(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty() or not _legal_rival_ally(state, context.owner_id, context.ally_id):
		return false
	var definition: String = state.instances[context.ally_id].definition_id
	var cost: int = 3 if definition == LAN_CARD else DefenderCombat.defense(definition)
	var player: Dictionary = Funding._funding_player(state, context.owner_id)
	if context.cost != cost or player.turn_resources.ataque < cost:
		return false
	player.turn_resources.ataque -= cost
	return true

func _start_hide_attack(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var request: Variant = super._start_hide_attack(state, owner, payload)
	if request is Dictionary and state.instances.get(payload.instance_id, {}).get("definition_id") == LAN_CARD:
		request.context.cost = 3
	return request
