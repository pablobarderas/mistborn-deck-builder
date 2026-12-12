extends "res://scripts/game/integrated_lanzamonedas_play.gd"
## Ensayo cerrado de Informador; no admite contenido al producto.
const Rebelde = preload("res://scripts/game/rebelde_rules.gd")
const INFO_CARD: String = "mercado_06_f04_izquierda"
const INFO_PROFILE: String = "e3_integrated_informador_v1_snapshot8"
const INFO_HASH: String = "e73ee77ce66ba942ab845913f5a1f180b2077e7684c173c821f0a98d23613e71"
const INFO_PROGRAM: String = "integrated_informador_peek_v1"
const INFO_BUY: String = "integrated_informador_purchase_v1"
const INFO_MARK: String = "integrated_informador_turn"
const INFO_ALLIES: Array[String] = [INFO_CARD, LAN_CARD, "mercado_05_f01_derecha", "mercado_02_f04_derecha"]

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_starters["activar_informador"] = _start_informador
	_selectors["activar_informador"] = _select_informador
	_starters["comprar_carta"] = _start_informador_buy
	_selectors["comprar_carta"] = _select_informador_buy

static func _informador_text() -> String:
	return FileAccess.get_file_as_string("res://data/informador.json").replace("\r\n", "\n")

func _expected_identity() -> String:
	return INFO_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _informador_text().sha256_text()]).sha256_text()

func _closed_content() -> bool:
	return _informador_text().sha256_text() == INFO_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 15
	counts[INFO_CARD] = 1
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != INFO_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_informador_text())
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
	return card if card.get("owner_id") == owner and _known_ally(state, card.get("definition_id")) else {}

func _activate_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if state.instances.get(payload.get("instance_id"), {}).get("definition_id") == INFO_CARD:
		return "accion_ilegal"
	return super._activate_ally(state, owner, payload, rng)

func _select_informador(_state: Dictionary, _owner: String, _payload: Dictionary) -> Variant:
	return Route.SEQUENCE

func _start_informador(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var card: Dictionary = _owned_ally(state, owner, payload)
	if card.get("definition_id") != INFO_CARD or payload.instance_id not in zone(state, "juego", owner).cards:
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	if player.burned.get("laton", 0) < 1 or card.state.ability_uses.get(INFO_MARK, 0) == state.turn.number:
		return "accion_ilegal"
	return _informador_request(state, owner, payload.instance_id, false)

func _select_informador_buy(state: Dictionary, _owner: String, payload: Dictionary) -> Variant:
	if not payload.has("nivel_ii") or not payload.nivel_ii is bool:
		return "formato_invalido"
	return Route.SEQUENCE if state.instances.get(payload.get("instance_id"), {}).get("definition_id") == INFO_CARD and payload.get("nivel_ii") == true else Route.DIRECT

func _start_informador_buy(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	if not Registry.exact_keys(payload, ["instance_id", "nivel_ii"]) or not Registry.valid_id(payload.instance_id) or not payload.nivel_ii is bool or payload.nivel_ii != true:
		return "formato_invalido"
	var player: Dictionary = Funding._funding_player(state, owner)
	if state.turn.phase != "libre" or payload.instance_id not in zone(state, "mercado", null).cards \
		or state.instances[payload.instance_id].definition_id != INFO_CARD or player.turn_resources.recursos < 3 \
		or Training.unlocked_level(player.training) < 2 or player.ability_uses.has("e2_nivel_2"):
		return "accion_ilegal"
	return _informador_request(state, owner, payload.instance_id, true)

func _informador_request(state: Dictionary, owner: String, id: String, purchase: bool) -> Variant:
	var player: Dictionary = Funding._funding_player(state, owner)
	if player.turn_resources.mision == Registry.MAX_INT:
		return "estado_invalido"
	var deck: Dictionary = zone(state, "mazo", owner)
	return {"program_id": INFO_BUY if purchase else INFO_PROGRAM, "source_id": id, "recipients": [owner],
		"context": {"owner_id": owner, "turn_number": state.turn.number, "entry_phase": "libre", "occurrence_id": "informador_" + str(state.authority.next_id),
			"card_id": id, "deck_binding": _deck_digest(deck.cards), "top_id": "none" if deck.cards.is_empty() else deck.cards.back(),
			"mission_before": player.turn_resources.mision, "coins_before": player.turn_resources.recursos}}

func _buy(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	var card: Dictionary = state.instances.get(payload.get("instance_id"), {})
	if not card.is_empty() and _content[card.definition_id].coste_compra == null:
		return "accion_ilegal" # Compra de cartas personales recicladas sin coste fuera del ensayo.
	if card.get("definition_id") == INFO_CARD:
		if not Registry.exact_keys(payload, ["instance_id", "nivel_ii"]) or not Registry.valid_id(payload.instance_id) or not payload.nivel_ii is bool:
			return "formato_invalido"
		if payload.nivel_ii:
			return "accion_ilegal" # Solo el resolutor reanudable ejecuta esta primaria.
	return super._buy(state, owner, payload, rng)

func _sequence_registration() -> Dictionary:
	var registration: Dictionary = super._sequence_registration()
	registration.programs[HIDE_PROGRAM].binding = _binding_info_attack
	registration.operations.hide_pay.execute = _reserve_info_attack
	registration.programs[ASE_PROGRAM].binding = _binding_info_asesinar
	registration.programs[LAN_PROGRAM].binding = _binding_info_lanzamonedas
	registration.operations["info_gain"] = {"params": {}, "validate_params": _empty_params, "execute": _info_gain}
	registration.operations["info_peek"] = {"params": {}, "validate_params": _empty_params, "execute": _info_confirm, "offer": _info_offer, "auto_empty": _info_empty}
	registration.operations["info_pay"] = {"params": {}, "validate_params": _empty_params, "execute": _info_pay}
	registration.operations["info_finish"] = {"params": {}, "validate_params": _empty_params, "execute": _info_finish}
	var steps: Array = [{"step_id": "mission", "operation": "info_gain", "params": {}}, {"step_id": "confirm", "operation": "info_peek", "params": {}}]
	var context: Dictionary = {"owner_id": "player_id", "turn_number": "int", "entry_phase": "id", "occurrence_id": "id", "card_id": "instance_id",
		"deck_binding": "id", "top_id": "id", "mission_before": "int", "coins_before": "int"}
	registration.programs[INFO_PROGRAM] = {"steps": steps, "context": context, "scope": _info_scope, "binding": _info_binding, "allow_null_source": false}
	var purchase: Array = [{"step_id": "pay", "operation": "info_pay", "params": {}}]
	purchase.append_array(steps)
	purchase.append({"step_id": "finish", "operation": "info_finish", "params": {}})
	registration.programs[INFO_BUY] = {"steps": purchase, "context": context, "scope": _info_scope, "binding": _info_binding, "allow_null_source": false}
	return registration

func _sequence_program_allowed(id: String) -> bool:
	return id in [INFO_PROGRAM, INFO_BUY] or super._sequence_program_allowed(id)

static func _deck_digest(cards: Array) -> String:
	return "deck_" + Funding._canonical_content(cards).sha256_text()

static func _info_scope(_state: Dictionary, context: Dictionary) -> Array:
	return [context.owner_id]

static func _info_binding(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	var purchase: bool = resolution.program_id == INFO_BUY
	var offset: int = 1 if purchase else 0
	if resolution.program_id not in [INFO_PROGRAM, INFO_BUY] or resolution.source_id != c.card_id or c.entry_phase != "libre" \
		or cursor < 0 or cursor > (4 if purchase else 2) or c.mission_before < 0 or c.mission_before == Registry.MAX_INT or c.coins_before < 0:
		return false
	var player: Dictionary = Funding._funding_player(state, c.owner_id)
	var card: Dictionary = state.instances.get(c.card_id, {})
	if card.get("definition_id") != INFO_CARD or player.turn_resources.mision != c.mission_before + (1 if cursor > offset else 0):
		return false
	if purchase:
		if c.coins_before < 3 or Training.unlocked_level(player.training) < 2 or player.turn_resources.recursos != c.coins_before - (3 if cursor > 0 else 0):
			return false
		if cursor == 0:
			if card.owner_id != null or c.card_id not in state.zones.mercado.cards or player.ability_uses.has("e2_nivel_2"):
				return false
		elif not player.ability_uses.has("e2_nivel_2") or (cursor < 4 and (card.owner_id != c.owner_id or c.card_id not in state.zones[c.owner_id + "_descarte"].cards)):
			return false
	else:
		if card.owner_id != c.owner_id or c.card_id not in state.zones[c.owner_id + "_juego"].cards or player.burned.get("laton", 0) < 1 \
			or (card.state.ability_uses.get(INFO_MARK, 0) == state.turn.number) != (cursor > 0) or player.turn_resources.recursos != c.coins_before:
			return false
	var deck: Array = state.zones[c.owner_id + "_mazo"].cards
	if c.deck_binding == _deck_digest(deck) and (c.top_id == "none" if deck.is_empty() else c.top_id == deck.back()):
		return true
	if cursor <= offset + 1 or c.top_id == "none":
		return false
	var reconstructed: Array = deck.duplicate()
	reconstructed.append(c.top_id)
	return c.deck_binding == _deck_digest(reconstructed) and (c.top_id in state.zones.eliminadas.cards or (purchase and cursor == 4 and state.instances[c.top_id].owner_id == null))

static func _info_pay(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty(): return false
	var player: Dictionary = Funding._funding_player(state, context.owner_id)
	if player.turn_resources.recursos < 3 or player.ability_uses.has("e2_nivel_2"): return false
	player.turn_resources.recursos -= 3
	player.ability_uses["e2_nivel_2"] = state.revision + 1
	state.zones.mercado.cards.erase(context.card_id)
	state.zones[context.owner_id + "_descarte"].cards.append(context.card_id)
	state.instances[context.card_id].owner_id = context.owner_id
	return true

static func _info_gain(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var player: Dictionary = Funding._funding_player(state, context.owner_id)
	if not selected.is_empty() or player.turn_resources.mision != context.mission_before or context.mission_before == Registry.MAX_INT: return false
	player.turn_resources.mision += 1
	if context.card_id in state.zones[context.owner_id + "_juego"].cards:
		state.instances[context.card_id].state.ability_uses[INFO_MARK] = state.turn.number
	return true

static func _info_offer(state: Dictionary, context: Dictionary, _params: Dictionary) -> Dictionary:
	var deck: Array = state.zones[context.owner_id + "_mazo"].cards
	if _deck_digest(deck) != context.deck_binding: return {}
	if deck.is_empty():
		return {"kind": "eleccion", "recipients": [context.owner_id], "options": [], "min": 0, "max": 0}
	if state.instances[deck.back()].owner_id != context.owner_id: return {}
	return {"kind": "eleccion", "recipients": [context.owner_id], "options": ["conservar", "eliminar"], "min": 1, "max": 1}

static func _info_empty(state: Dictionary, context: Dictionary, _params: Dictionary) -> bool:
	return state.zones[context.owner_id + "_mazo"].cards.is_empty()

static func _info_confirm(state: Dictionary, context: Dictionary, params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var offer: Dictionary = _info_offer(state, context, params)
	if selected.is_empty(): return offer.get("options") == []
	if selected.size() != 1 or selected[0] not in offer.get("options", []): return false
	if selected[0] == "eliminar":
		state.zones.eliminadas.cards.append(state.zones[context.owner_id + "_mazo"].cards.pop_back())
	return true

static func _info_finish(state: Dictionary, context: Dictionary, _params: Dictionary, rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty() or context.card_id not in state.zones[context.owner_id + "_descarte"].cards: return false
	state.zones[context.owner_id + "_descarte"].cards.erase(context.card_id)
	state.zones.eliminadas.cards.append(context.card_id)
	var deck: Dictionary = state.zones.mazo_mercado
	if deck.cards.is_empty():
		deck.cards.assign(state.zones.eliminadas.cards)
		state.zones.eliminadas.cards.clear()
		for id: String in deck.cards:
			state.instances[id].owner_id = null
			state.instances[id].state = {"ability_uses": {}, "flags": {}}
		Cycle.new({}, "")._shuffle(deck.cards, rng)
	state.zones.mercado.cards.append(deck.cards.pop_back())
	return true

func get_view(recipient_id: String) -> Dictionary:
	var view: Dictionary = super.get_view(recipient_id)
	var state: Dictionary = get_authority_snapshot()
	if view.is_empty() or state.resolution == null or state.resolution.program_id not in [INFO_PROGRAM, INFO_BUY]: return view
	if recipient_id != state.resolution.context.owner_id:
		view.resolution = {"kind": "eleccion", "pending_recipients": []}
	elif state.resolution.pending.options == ["conservar", "eliminar"]:
		var id: String = state.zones[recipient_id + "_mazo"].cards.back()
		var card: Dictionary = state.instances[id]
		view.resolution["observed_card"] = {"instance_id": id, "definition_id": card.definition_id, "owner_id": card.owner_id}
	return view


# Los vínculos estáticos de secuencia limitan las nuevas cartas a sus perfiles cerrados.
static func _is_rebelde(state: Dictionary, definition: Variant) -> bool:
	return definition == Rebelde.CARD and (state.catalog_id.begins_with(Rebelde.INTEGRATED_PROFILE + "_")
			or DefenderCombat.supports_mataneblinos(state))


static func _known_ally(state: Dictionary, definition: Variant) -> bool:
	return definition in INFO_ALLIES or _is_rebelde(state, definition) \
			or (definition == DefenderCombat.MAT_CARD and DefenderCombat.supports_mataneblinos(state))


static func _uses_two_defense_route(state: Dictionary, definition: Variant) -> bool:
	return definition == INFO_CARD or _is_rebelde(state, definition)


static func _legal_info_ally(state: Dictionary, owner: String, id: Variant) -> bool:
	if not Registry.valid_id(id):
		return false
	var ally: Dictionary = state.instances.get(id, {})
	return ally.get("owner_id") is String and ally.owner_id != owner and _known_ally(state, ally.get("definition_id")) \
		and not Funding._funding_player(state, ally.owner_id).eliminated and id in state.zones[ally.owner_id + "_juego"].cards \
		and (DefenderCombat.protectors(state, ally.owner_id).is_empty() or DefenderCombat.is_defender(ally.definition_id, state))


func _additional_lanzamonedas(state: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "ally_id"]) or not Registry.valid_id(payload.instance_id) or not Registry.valid_id(payload.ally_id):
		return "formato_invalido"
	var card: Dictionary = _owned_ally(state, owner, {"instance_id": payload.instance_id})
	if card.get("definition_id") != LAN_CARD or payload.instance_id not in zone(state, "juego", owner).cards \
		or Funding._funding_player(state, owner).burned.get("acero", 0) < 2 \
		or card.state.ability_uses.get(LAN_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(LAN_ADD, 0) == state.turn.number \
		or not _legal_info_ally(state, owner, payload.ally_id):
		return "accion_ilegal"
	card.state.ability_uses[LAN_ADD] = state.turn.number
	DefenderCombat.defeat(state, payload.ally_id)
	return ""


func _attack_ally(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	if not _uses_two_defense_route(state, state.instances.get(payload.instance_id, {}).get("definition_id")):
		return super._attack_ally(state, owner, payload, rng)
	if state.turn.phase != "combate" or not state.turn.counters.is_empty() or not _legal_info_ally(state, owner, payload.instance_id):
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	if player.turn_resources.ataque < 2:
		return "accion_ilegal"
	player.turn_resources.ataque -= 2
	DefenderCombat.defeat(state, payload.instance_id)
	return ""


func _additional_asesinar(state: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	var target_type: Variant = state.instances.get(payload.get("ally_id"), {}).get("definition_id")
	if not _uses_two_defense_route(state, target_type) and target_type != DefenderCombat.MAT_CARD:
		return super._additional_asesinar(state, owner, payload, rng)
	if not Registry.exact_keys(payload, ["instance_id", "origen", "ally_id"]) or not payload.origen is Dictionary or not Registry.valid_id(payload.ally_id):
		return "formato_invalido"
	if not _owned_asesinar(state, owner, payload.instance_id, "juego") or payload.origen.get("id") == payload.instance_id:
		return "accion_ilegal"
	var card: Dictionary = state.instances[payload.instance_id]
	if card.state.ability_uses.get(ASE_PRIMARY, 0) != state.turn.number or card.state.ability_uses.get(ASE_ADD, 0) == state.turn.number \
		or not _legal_info_ally(state, owner, payload.ally_id):
		return "accion_ilegal"
	var error: String = _burn(state, owner, "acero", payload.origen)
	if not error.is_empty():
		return error
	card.state.ability_uses[ASE_ADD] = state.turn.number
	DefenderCombat.defeat(state, payload.ally_id)
	return ""


static func _binding_info_lanzamonedas(state: Dictionary, resolution: Dictionary) -> bool:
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
	if ally.get("owner_id") is not String or not _known_ally(state, ally.get("definition_id")) or ally.owner_id == c.owner_id:
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	if (cursor < 2 and not _legal_info_ally(state, c.owner_id, c.ally_id)) or (cursor == 2 and not in_game and c.ally_id not in state.zones[ally.owner_id + "_descarte"].cards):
		return false
	return cursor == 2 or _eligible_reactors(state, c.owner_id) == [c.reactor_id]


static func _binding_info_attack(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	if resolution.program_id != HIDE_PROGRAM or resolution.source_id != c.ally_id or c.entry_phase != "combate" \
		or state.turn.phase != "combate" or not state.turn.counters.is_empty() or c.reactor_id == c.owner_id \
		or c.cost < 1 or c.attack_before < c.cost or cursor not in [0, 1, 2]:
		return false
	var ally: Dictionary = state.instances.get(c.ally_id, {})
	if ally.get("owner_id") is not String or not _known_ally(state, ally.get("definition_id")):
		return false
	var expected_cost: int = _info_defense(ally.definition_id)
	if c.cost != expected_cost or (cursor < 2 and not _legal_info_ally(state, c.owner_id, c.ally_id)):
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


static func _binding_info_asesinar(state: Dictionary, resolution: Dictionary) -> bool:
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
	if ally.get("owner_id") is not String or not _known_ally(state, ally.get("definition_id")) or ally.owner_id == c.owner_id:
		return false
	var in_game: bool = c.ally_id in state.zones[ally.owner_id + "_juego"].cards
	if (cursor < 2 and not _legal_info_ally(state, c.owner_id, c.ally_id)) or (cursor == 2 and not in_game and c.ally_id not in state.zones[ally.owner_id + "_descarte"].cards):
		return false
	return cursor == 2 or _eligible_reactors(state, c.owner_id) == [c.reactor_id]


static func _reserve_info_attack(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty() or not _legal_info_ally(state, context.owner_id, context.ally_id):
		return false
	var definition: String = state.instances[context.ally_id].definition_id
	var cost: int = _info_defense(definition)
	var player: Dictionary = Funding._funding_player(state, context.owner_id)
	if context.cost != cost or player.turn_resources.ataque < cost:
		return false
	player.turn_resources.ataque -= cost
	return true


func _start_hide_attack(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var request: Variant = super._start_hide_attack(state, owner, payload)
	if request is Dictionary and _uses_two_defense_route(state, state.instances.get(payload.instance_id, {}).get("definition_id")):
		request.context.cost = 2
	return request

static func _info_defense(definition: String) -> int:
	if definition in [INFO_CARD, Rebelde.CARD]: return 2
	return 3 if definition == LAN_CARD else DefenderCombat.defense(definition)
