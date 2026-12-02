extends "res://scripts/game/integrated_survive_play.gd"
## Perfil cerrado de ensayo: Esconderse en la misma autoridad E2 + Defensores + Sobrevivir.
const HIDE_CARD: String = "mercado_03_f02_izquierda"
const HIDE_PROFILE: String = "e3_integrated_hide_v1_snapshot8"
const HIDE_DESCRIPTOR_HASH: String = "e53da4bcc63254055aff9338c8e6fad1b8ffd0342f423253533e2f1c85cbbab5"
const HIDE_PROGRAM: String = "integrated_hide_reaction_v1"
var _hide_registry: Registry

func _init(catalog: Dictionary, manifest: Dictionary) -> void:
	super(catalog, manifest)
	_hide_registry = Registry.new(_sequence_registration())
	_state = LocalState.new(_content, _identity, _hide_registry)
	_advance = Training.new(_content, _identity, {"catalog_id": _identity, "track_id": "pista_entrenamiento",
		"definition": _content.get("pista_entrenamiento", {}), "marks": Training.PANEL.duplicate()}, _hide_registry)
	_resolver = Resolver.new(_hide_registry, _content)
	_handlers["jugar_esconderse"] = _play_hide
	_starters["atacar_aliado"] = _start_hide_attack
	_selectors["atacar_aliado"] = _select_hide_route

func _expected_identity() -> String:
	return HIDE_PROFILE + "_" + Funding._canonical_content([super._expected_identity(), _catalog, _manifest, _hide_descriptor_digest()]).sha256_text()

static func _hide_descriptor_text() -> String:
	return FileAccess.get_file_as_string("res://data/esconderse.json").replace("\r\n", "\n")

static func _hide_descriptor_digest() -> String:
	return _hide_descriptor_text().sha256_text()

func _closed_content() -> bool:
	return _hide_descriptor_digest() == HIDE_DESCRIPTOR_HASH and super._closed_content()

func _market_counts() -> Dictionary:
	var counts: Dictionary = super._market_counts()
	counts.e2_mision = 18
	counts[HIDE_CARD] = 2
	return counts

func _market_definition_supported(definition: Dictionary) -> bool:
	if definition.id != HIDE_CARD:
		return super._market_definition_supported(definition)
	var document: Variant = JSON.parse_string(_hide_descriptor_text())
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

func _profile_intact() -> bool:
	if not super._profile_intact() or _hide_registry == null:
		return false
	var expected: Registry = Registry.new(_sequence_registration())
	return _hide_registry.is_valid() and _hide_registry._operations == expected._operations and _hide_registry._programs == expected._programs \
		and _state._registry == _hide_registry and _advance._registry == _hide_registry

func _cleanup_registry() -> Registry:
	return _hide_registry

func _mission_registry() -> Registry:
	return _hide_registry

func _state_error(state: Dictionary) -> String:
	var plain: Dictionary = state.duplicate(true)
	plain.resolution = null
	plain.authority.completed_sequences = {}
	if not super._state_error(plain).is_empty() or not _hide_registry.is_valid() or not _state.validate_candidate(state).ok:
		return "estado_invalido"
	if state.resolution != null and not _sequence_program_allowed(state.resolution.program_id):
		return "estado_invalido"
	for closed: Dictionary in state.authority.completed_sequences.values():
		if not _sequence_program_allowed(closed.program_id):
			return "estado_invalido"
	return ""

func _matches_action_candidate(candidate: Dictionary, current: Dictionary) -> bool:
	var route: Variant = Route.DIRECT
	if _selectors.has(_intent.get("tipo")) and current.resolution == null:
		route = _selectors[_intent.tipo].call(current, _actor, _intent.get("payload", {}))
	if (_intent.get("tipo") != "responder" or current.resolution == null) and route != Route.SEQUENCE:
		return super._matches_action_candidate(candidate, current)
	var expected: Dictionary = current.duplicate(true)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = current.authority.rng_seed
	rng.state = current.authority.rng_state
	var result: Resolver.Result
	if _intent.tipo == "responder":
		result = _resolver.resume(expected, _intent.payload.options, rng)
	else:
		var request: Variant = _starters[_intent.tipo].call(current, _actor, _intent.payload)
		if not request is Dictionary:
			return false
		result = _resolver.begin(expected, _actor, request, rng)
	_expected_rng = rng.state
	return result.status in [Resolver.Result.Status.PAUSED, Resolver.Result.Status.CLOSED] and expected == candidate

func _play_card(candidate: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	var id: Variant = payload.get("instance_id")
	if id is String and candidate.instances.get(id, {}).get("definition_id") == HIDE_CARD:
		return "accion_ilegal"
	return super._play_card(candidate, owner, payload, rng)

func _play_hide(candidate: Dictionary, owner: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if candidate.turn.phase != "libre" or not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen"]) \
		or not Registry.valid_id(payload.instance_id) or not payload.aplicar is bool or not payload.origen is Dictionary:
		return "formato_invalido"
	var card: Dictionary = candidate.instances.get(payload.instance_id, {})
	if card.get("owner_id") != owner or card.get("definition_id") != HIDE_CARD or payload.instance_id not in zone(candidate, "mano", owner).cards:
		return "accion_ilegal"
	if payload.aplicar:
		if payload.origen.get("id") == payload.instance_id:
			return "accion_ilegal"
		var error: String = _burn(candidate, owner, "cobre", payload.origen)
		if not error.is_empty():
			return error
		if not _gain(Funding._funding_player(candidate, owner), 0, 0, 0, 3):
			return "estado_invalido"
	elif not payload.origen.is_empty():
		return "formato_invalido"
	_move(candidate, owner, payload.instance_id)
	return ""

func _burn(candidate: Dictionary, owner: String, metal: String, origin: Dictionary) -> String:
	var fuel: Dictionary = candidate.instances.get(origin.get("id"), {}) if origin.get("tipo") == "carta" else {}
	var savant: bool = fuel.get("definition_id") == HIDE_CARD and metal in ["cobre", "bronce"]
	var error: String = super._burn(candidate, owner, metal, origin)
	if not error.is_empty():
		return error
	if savant and not _gain(Funding._funding_player(candidate, owner), 0, 2, 0, 0):
		return "estado_invalido"
	return ""

func _purchase_primary(candidate: Dictionary, owner: String, definition: Dictionary) -> String:
	if definition.id == HIDE_CARD:
		return "" if _gain(Funding._funding_player(candidate, owner), 0, 0, 0, 3) else "estado_invalido"
	return super._purchase_primary(candidate, owner, definition)

func _combat(candidate: Dictionary, owner: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if payload.get("damage") is int and payload.get("target_order") is Array:
		var reaching_self: int = _damage_reaching_self(candidate, owner, payload.damage, payload.target_order)
		for rival: String in DefenderCombat.alive(candidate):
			if rival == owner:
				continue
			var defender: String = DefenderCombat.protector(candidate, rival)
			if not defender.is_empty() and reaching_self >= DefenderCombat.defense(candidate.instances[defender].definition_id):
				return "accion_ilegal"
	return super._combat(candidate, owner, payload, rng)

static func _damage_reaching_self(state: Dictionary, actor: String, amount: int, choices: Array) -> int:
	if amount <= 0:
		return -1
	var alive: Array = DefenderCombat.alive(state)
	var holder: String = state.target_id if state.target_id != null else (alive[0] if alive[1] == actor else alive[1])
	var remaining: int = amount
	var index: int = 0
	while remaining > 0 and alive.size() > 1:
		if holder == actor:
			return remaining
		if holder not in alive or not DefenderCombat.protector(state, holder).is_empty():
			return -1
		var health: int = Funding._funding_player(state, holder).health
		if remaining < health:
			return -1
		remaining -= health
		alive.erase(holder)
		if alive.size() <= 2 or index >= choices.size() or choices[index] not in alive:
			return -1
		holder = choices[index]
		index += 1
	return -1

func _dispatch(candidate: Dictionary, owner: String, kind: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if kind == "jugar_esconderse":
		return _play_hide(candidate, owner, payload, rng)
	return super._dispatch(candidate, owner, kind, payload, rng)

func get_view(recipient_id: String) -> Dictionary:
	var view: Dictionary = super.get_view(recipient_id)
	if view.is_empty():
		return view
	var snapshot: Dictionary = get_authority_snapshot()
	if snapshot.resolution != null and _sequence_program_allowed(snapshot.resolution.program_id) \
		and recipient_id not in snapshot.resolution.pending.recipients:
		view.resolution = {"kind": "reaccion", "pending_recipients": []}
	return view

func _select_hide_route(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	if not Registry.exact_keys(payload, ["instance_id"]) or not Registry.valid_id(payload.instance_id):
		return "formato_invalido"
	var legal: Dictionary = state.duplicate(true)
	var error: String = _attack_ally(legal, owner, payload, RandomNumberGenerator.new())
	if not error.is_empty():
		return error
	var reactors: Array[String] = _eligible_reactors(state, owner)
	if reactors.size() > 1:
		return "accion_ilegal"
	return Route.SEQUENCE if reactors.size() == 1 else Route.DIRECT

func _start_hide_attack(state: Dictionary, owner: String, payload: Dictionary) -> Variant:
	var route: Variant = _select_hide_route(state, owner, payload)
	if route != Route.SEQUENCE:
		return route if route is String else "accion_ilegal"
	var id: String = payload.instance_id
	var reactor: String = _eligible_reactors(state, owner)[0]
	return {"program_id": HIDE_PROGRAM, "source_id": id, "recipients": [reactor],
		"context": {"owner_id": owner, "turn_number": state.turn.number, "entry_phase": "combate",
			"occurrence_id": "hide_" + str(state.authority.next_id), "ally_id": id, "reactor_id": reactor,
			"cost": DefenderCombat.defense(state.instances[id].definition_id),
			"attack_before": Funding._funding_player(state, owner).turn_resources.ataque}}

static func _eligible_reactors(state: Dictionary, active: String) -> Array[String]:
	var result: Array[String] = []
	for id: String in state.player_order:
		if id == active or Funding._funding_player(state, id).eliminated:
			continue
		for instance_id: String in state.zones[id + "_mano"].cards:
			if state.instances[instance_id].definition_id == HIDE_CARD:
				result.append(id)
				break
	return result

static func _registration() -> Dictionary:
	var operations: Dictionary = {
		"hide_pay": {"params": {}, "validate_params": _empty_params, "execute": _reserve_attack},
		"hide_react": {"params": {}, "validate_params": _empty_params, "execute": _resolve_reaction,
			"offer": _offer_reaction, "auto_empty": _never_auto}}
	var program: Dictionary = {"steps": [
		{"step_id": "pay", "operation": "hide_pay", "params": {}},
		{"step_id": "react", "operation": "hide_react", "params": {}}],
		"context": {"owner_id": "player_id", "turn_number": "int", "entry_phase": "id", "occurrence_id": "id",
			"ally_id": "instance_id", "reactor_id": "player_id", "cost": "int", "attack_before": "int"},
		"scope": _scope_reaction, "binding": _binding_reaction, "allow_null_source": false}
	return {"operations": operations, "programs": {HIDE_PROGRAM: program}}

static func _empty_params(params: Dictionary) -> bool:
	return params.is_empty()

static func _scope_reaction(_state: Dictionary, context: Dictionary) -> Array:
	return [context.reactor_id]

static func _binding_reaction(state: Dictionary, resolution: Dictionary) -> bool:
	var c: Dictionary = resolution.context
	var cursor: int = resolution.get("cursor", 0)
	if resolution.program_id != HIDE_PROGRAM or resolution.source_id != c.ally_id or c.entry_phase != "combate" \
		or state.turn.phase != "combate" or not state.turn.counters.is_empty() or c.reactor_id == c.owner_id \
		or c.cost < 1 or c.attack_before < c.cost or cursor not in [0, 1, 2]:
		return false
	var ally: Dictionary = state.instances.get(c.ally_id, {})
	if ally.get("owner_id") is not String or ally.get("definition_id") not in ALLIES:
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

static func _reserve_attack(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	if not selected.is_empty():
		return false
	var before: Dictionary = state.duplicate(true)
	var error: String = DefenderCombat.apply(state, context.owner_id, "atacar_aliado", {"instance_id": context.ally_id})
	if not error.is_empty():
		return false
	var owner: String = before.instances[context.ally_id].owner_id
	state.zones[owner + "_juego"].cards = before.zones[owner + "_juego"].cards.duplicate()
	state.zones[owner + "_descarte"].cards = before.zones[owner + "_descarte"].cards.duplicate()
	return Funding._funding_player(state, context.owner_id).turn_resources.ataque == context.attack_before - context.cost

static func _offer_reaction(state: Dictionary, context: Dictionary, _params: Dictionary) -> Dictionary:
	var options: Array = ["pasar"]
	for id: String in state.zones[context.reactor_id + "_mano"].cards:
		if state.instances[id].definition_id == HIDE_CARD:
			options.append(id)
	return {"kind": "reaccion", "recipients": [context.reactor_id], "options": options, "min": 1, "max": 1}

static func _never_auto(_state: Dictionary, _context: Dictionary, _params: Dictionary) -> bool:
	return false

static func _resolve_reaction(state: Dictionary, context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var offer: Dictionary = _offer_reaction(state, context, _params)
	if selected.size() != 1 or selected[0] not in offer.options:
		return false
	if selected[0] == "pasar":
		DefenderCombat.defeat(state, context.ally_id)
		return true
	var id: String = selected[0]
	state.zones[context.reactor_id + "_mano"].cards.erase(id)
	state.zones[context.reactor_id + "_descarte"].cards.append(id)
	return true

func _sequence_registration() -> Dictionary:
	return _registration()

func _sequence_program_allowed(id: String) -> bool:
	return id == HIDE_PROGRAM
