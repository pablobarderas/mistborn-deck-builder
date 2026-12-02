extends "res://scripts/game/integrated_hide_play.gd"
## Autoridad local de ensayo: Asesinar junto a Defensores, Sobrevivir y Esconderse.
const ASE_CARD: String = "mercado_02_f03_izquierda"
const ASE_PROFILE: String = "e3_integrated_asesinar_v1_snapshot8"
const ASE_HASH: String = "b32f5dab9e09d41767a7d84d7f361ccae4f7198fba12a9083453ddb85b8a4aaa"
const ASE_PROGRAM: String = "integrated_asesinar_reaction_v1"
const ASE_PRIMARY: String = "asesinar_primary_turn"
const ASE_ADD: String = "asesinar_add_turn"

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_handlers["jugar_asesinar"] = _play_asesinar
	_handlers["activar_asesinar"] = _additional_asesinar
	_selectors["activar_asesinar"] = _select_asesinar
	_starters["activar_asesinar"] = _start_asesinar

static func _asesinar_text() -> String:
	return FileAccess.get_file_as_string("res://data/asesinar.json").replace("\r\n", "\n")

func _expected_identity() -> String:
	return ASE_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _asesinar_text().sha256_text()]).sha256_text()

func _closed_content() -> bool:
	return _asesinar_text().sha256_text() == ASE_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 17
	counts[ASE_CARD] = 1
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != ASE_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_asesinar_text())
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

func _play_card(candidate: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if candidate.instances.get(payload.get("instance_id"), {}).get("definition_id") == ASE_CARD:
		return "accion_ilegal"
	return super._play_card(candidate, owner, payload, rng)

func _owned_asesinar(state: Dictionary, owner: String, id: Variant, kind: String) -> bool:
	return id is String and state.turn.phase == "libre" and state.instances.get(id, {}).get("owner_id") == owner \
		and state.instances[id].definition_id == ASE_CARD and id in zone(state, kind, owner).cards

func _play_asesinar(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen", "market_id"]) or not payload.aplicar is bool or not payload.origen is Dictionary:
		return "formato_invalido"
	if not _owned_asesinar(state, owner, payload.instance_id, "mano"):
		return "accion_ilegal"
	if payload.aplicar:
		if payload.origen.get("id") == payload.instance_id:
			return "accion_ilegal"
		var error: String = _burn(state, owner, "acero", payload.origen)
		if not error.is_empty():
			return error
		if not _gain(Funding._funding_player(state, owner), 0, 3, 0, 0):
			return "estado_invalido"
		error = _push(state, payload.market_id, rng)
		if not error.is_empty():
			return error
		state.instances[payload.instance_id].state.ability_uses[ASE_PRIMARY] = state.turn.number
	elif not payload.origen.is_empty() or payload.market_id != null:
		return "formato_invalido"
	_move(state, owner, payload.instance_id)
	return ""

func _refill_asesinar(state: Dictionary, rng: RandomNumberGenerator) -> String:
	var deck: Dictionary = zone(state, "mazo_mercado", null)
	if deck.cards.is_empty():
		var eliminated: Dictionary = zone(state, "eliminadas", null)
		if eliminated.cards.is_empty():
			return "accion_ilegal"
		deck.cards.assign(eliminated.cards)
		eliminated.cards.clear()
		for id: String in deck.cards:
			state.instances[id].owner_id = null
			state.instances[id].state = {"ability_uses": {}, "flags": {}}
		Cycle.new(_content, _identity)._shuffle(deck.cards, rng)
	zone(state, "mercado", null).cards.append(deck.cards.pop_back())
	return ""

func _push(state: Dictionary, id: Variant, rng: RandomNumberGenerator) -> String:
	if id == null:
		return ""
	if not Registry.valid_id(id):
		return "formato_invalido"
	if id not in zone(state, "mercado", null).cards:
		return "accion_ilegal"
	zone(state, "mercado", null).cards.erase(id)
	zone(state, "eliminadas", null).cards.append(id)
	return _refill_asesinar(state, rng)

func _buy(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("instance_id"), {}).get("definition_id") != ASE_CARD or payload.get("nivel_ii") != true:
		return super._buy(state, owner, payload, rng)
	if not Registry.exact_keys(payload, ["instance_id", "nivel_ii", "market_id"]) or not payload.nivel_ii is bool:
		return "formato_invalido"
	var id: String = payload.instance_id
	var player: Dictionary = Funding._funding_player(state, owner)
	if state.turn.phase != "libre" or id not in zone(state, "mercado", null).cards or player.turn_resources.recursos < 3 \
		or Training.unlocked_level(player.training) < 2 or player.ability_uses.has("e2_nivel_2"):
		return "accion_ilegal"
	player.turn_resources.recursos -= 3
	zone(state, "mercado", null).cards.erase(id)
	state.instances[id].owner_id = owner
	if not _gain(player, 0, 3, 0, 0):
		return "estado_invalido"
	var error: String = _push(state, payload.market_id, rng)
	if not error.is_empty():
		return error
	player.ability_uses["e2_nivel_2"] = state.revision + 1
	zone(state, "eliminadas", null).cards.append(id)
	return _refill_asesinar(state, rng)

func _additional_asesinar(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "origen", "ally_id"]) or not payload.origen is Dictionary or not Registry.valid_id(payload.ally_id):
		return "formato_invalido"
	if not _owned_asesinar(state, owner, payload.instance_id, "juego") or payload.origen.get("id") == payload.instance_id:
		return "accion_ilegal"
	var card: Dictionary = state.instances[payload.instance_id]
	if card.state.ability_uses.get(ASE_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(ASE_ADD, 0) == state.turn.number:
		return "accion_ilegal"
	var ally: Dictionary = state.instances.get(payload.ally_id, {})
	if ally.get("owner_id") is not String or ally.get("definition_id") not in ALLIES or ally.owner_id == owner \
		or Funding._funding_player(state, ally.owner_id).eliminated or payload.ally_id not in zone(state, "juego", ally.owner_id).cards:
		return "accion_ilegal"
	if not DefenderCombat.protectors(state, ally.owner_id).is_empty() and not DefenderCombat.is_defender(ally.definition_id):
		return "accion_ilegal"
	var error: String = _burn(state, owner, "acero", payload.origen)
	if not error.is_empty():
		return error
	card.state.ability_uses[ASE_ADD] = state.turn.number
	DefenderCombat.defeat(state, payload.ally_id)
	return ""

func _select_asesinar(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var error: String = _additional_asesinar(state.duplicate(true), owner, payload, RandomNumberGenerator.new())
	if not error.is_empty():
		return error
	var reactors: Array[String] = _eligible_reactors(state, owner)
	if reactors.size() > 1:
		return "accion_ilegal"
	return Route.SEQUENCE if reactors.size() == 1 else Route.DIRECT

func _start_asesinar(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var route: Variant = _select_asesinar(state, owner, payload)
	if route != Route.SEQUENCE:
		return route if route is String else "accion_ilegal"
	return {"program_id": ASE_PROGRAM, "source_id": payload.instance_id, "recipients": [_eligible_reactors(state, owner)[0]],
		"context": {"owner_id": owner, "turn_number": state.turn.number, "entry_phase": "libre", "occurrence_id": "asesinar_" + str(state.authority.next_id),
			"card_id": payload.instance_id, "ally_id": payload.ally_id, "reactor_id": _eligible_reactors(state, owner)[0], "origin_type": payload.origen.tipo, "origin_id": payload.origen.id,
			"attack_before": Funding._funding_player(state, owner).turn_resources.ataque}}

func _sequence_registration() -> Dictionary:
	var registration: Dictionary = super._sequence_registration()
	registration.operations["asesinar_pay"] = {"params": {}, "validate_params": _empty_params, "execute": _reserve_asesinar}
	registration.programs[ASE_PROGRAM] = {"steps": [{"step_id": "pay", "operation": "asesinar_pay", "params": {}},
		{"step_id": "react", "operation": "hide_react", "params": {}}],
		"context": {"owner_id": "player_id", "turn_number": "int", "entry_phase": "id", "occurrence_id": "id", "ally_id": "instance_id",
			"card_id": "instance_id", "reactor_id": "player_id", "origin_type": "id", "origin_id": "id", "attack_before": "int"},
		"scope": _scope_reaction, "binding": _binding_asesinar, "allow_null_source": false}
	return registration

func _sequence_program_allowed(id: String) -> bool:
	return id == ASE_PROGRAM or super._sequence_program_allowed(id)

static func _reserve_asesinar(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty():
		return false
	var player: Dictionary = Funding._funding_player(state, context.owner_id)
	var burned: String = "acero"
	if context.origin_type == "carta":
		var fuel: Dictionary = state.instances.get(context.origin_id, {})
		if fuel.get("definition_id") not in ["kelsier_acero", "marsh_hierro", "shan_acero", "vin_hierro"] \
			or fuel.get("owner_id") != context.owner_id or context.origin_id not in state.zones[context.owner_id + "_mano"].cards:
			return false
		state.zones[context.owner_id + "_mano"].cards.erase(context.origin_id)
		state.zones[context.owner_id + "_juego"].cards.append(context.origin_id)
		fuel.state.ability_uses[MARK] = state.revision + 1
		fuel.state.flags["e2_metal_acero"] = true
	elif context.origin_type in ["ficha", "fulgurar"]:
		var token: Dictionary = {}
		var used: int = 0
		for item: Dictionary in player.metals:
			if item.used_this_turn and not player.ability_uses.has("e2_flare_" + item.token_id):
				used += 1
			if item.token_id == context.origin_id:
				token = item
		if token.is_empty() or token.metal not in ["acero", "atium"] or token.exhausted or token.used_this_turn:
			return false
		if context.origin_type == "fulgurar":
			if token.metal == "atium":
				return false
			token.exhausted = true
			player.ability_uses["e2_flare_" + token.token_id] = state.revision + 1
		elif used >= player.burn_limit:
			return false
		token.used_this_turn = true
		burned = token.metal
	else:
		return false
	if player.burned.get("acero", 0) == Registry.MAX_INT or player.burned.get(burned, 0) == Registry.MAX_INT:
		return false
	player.burned[burned] = player.burned.get(burned, 0) + 1
	if burned == "atium":
		player.burned["acero"] = player.burned.get("acero", 0) + 1
	state.instances[context.card_id].state.ability_uses[ASE_ADD] = state.turn.number
	return true

static func _binding_asesinar(state: Dictionary, resolution: Dictionary) -> bool:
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
	if ally.get("owner_id") is not String or ally.get("definition_id") not in ALLIES or ally.owner_id == c.owner_id:
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	if (cursor < 2 and not in_game) or (cursor == 2 and not in_game and c.ally_id not in state.zones[ally.owner_id + "_descarte"].cards):
		return false
	return cursor == 2 or _eligible_reactors(state, c.owner_id) == [c.reactor_id]

func _dispatch(candidate: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	match kind:
		"jugar_asesinar": return _play_asesinar(candidate, owner, payload, rng)
		"activar_asesinar": return _additional_asesinar(candidate, owner, payload, rng)
	return super._dispatch(candidate, owner, kind, payload, rng)
