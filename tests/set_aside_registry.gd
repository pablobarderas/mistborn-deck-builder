extends "res://scripts/game/sequence_registry.gd"

const Fixtures = preload("res://tests/game_state_fixtures.gd")
const Sequences = preload("res://tests/sequence_fixtures.gd")
const SCHEMA: int = 12
const ENGINE: String = "e3-set-aside-fixture-1/godot-4.7.2"
const CATALOG: String = "e3_set_aside_fixture"
const OWNER: String = "p1"
const KIND: String = "apartadas"
const RESERVE: String = "reserve_fixture_v1"
const RETURN: String = "return_fixture_v1"
const RESERVE_OCCURRENCE: String = "reserve_fixture_1"
const RETURN_OCCURRENCE: String = "return_fixture_3"
var engine_version: String


func _init(fail_program: String = "") -> void:
	engine_version = ENGINE if fail_program.is_empty() else ENGINE + "/" + fail_program
	var reserve_context: Dictionary = BASE_CONTEXT.duplicate()
	reserve_context["hand_binding"] = "id"
	var reserve_steps: Array = [Sequences.step("choose", "reserve_card")]
	var return_steps: Array = [Sequences.step("return_card", "return_card")]
	if fail_program == RESERVE:
		reserve_steps.append(Sequences.step("fail", "fail"))
	elif fail_program == RETURN:
		return_steps.append(Sequences.step("fail", "fail"))
	super({"operations": {
		"reserve_card": {"params": {}, "validate_params": _empty, "offer": Sequences._offer_hand, "execute": _reserve},
		"return_card": {"params": {}, "validate_params": _empty, "execute": _return_card},
		"fail": {"params": {}, "validate_params": _empty, "execute": Sequences._fail}
	}, "programs": {
		RESERVE: {"steps": reserve_steps, "context": reserve_context, "scope": _scope,
			"allow_null_source": true, "binding": _bound_reserve},
		RETURN: {"steps": return_steps, "context": BASE_CONTEXT.duplicate(), "scope": _scope,
			"allow_null_source": true, "binding": _bound_return}
	}})


func snapshot_profile() -> Dictionary:
	return {"schema_version": SCHEMA, "engine_version": engine_version, "extra_player_zones": [KIND]}


func accepts_snapshot(state: Dictionary) -> bool:
	if state.catalog_id != CATALOG or state.mode != "competitivo" or state.player_order != ["p1", "p2"] \
		or state.lifecycle != "en_curso" or not _valid_turn(state.turn):
		return false
	for player: Dictionary in state.players:
		if player.eliminated or player.health <= 0:
			return false
	var owner_slot: Dictionary = state.zones.get("p1_apartadas", {})
	var other_slot: Dictionary = state.zones.get("p2_apartadas", {})
	if owner_slot.get("kind") != KIND or owner_slot.get("holder_id") != OWNER \
		or other_slot.get("kind") != KIND or other_slot.get("holder_id") != "p2" or not other_slot.cards.is_empty():
		return false
	var reserved_revision: int = 0
	var returned_revision: int = 0
	for close: Dictionary in state.authority.completed_sequences.values():
		if close.owner_id != OWNER:
			return false
		if close.program_id == RESERVE and close.turn_number == 1 and close.occurrence_id == RESERVE_OCCURRENCE:
			reserved_revision = close.revision_aplicada
		elif close.program_id == RETURN and close.turn_number == 3 and close.occurrence_id == RETURN_OCCURRENCE:
			returned_revision = close.revision_aplicada
		else:
			return false
	if returned_revision > 0 and (reserved_revision == 0 or returned_revision <= reserved_revision \
		or state.turn.number != 3 or state.turn.phase == "inicio"):
		return false
	var occupied: bool = reserved_revision > 0 and returned_revision == 0
	if owner_slot.cards.size() != int(occupied):
		return false
	if occupied and state.turn.number == 3 and state.turn.phase not in ["inicio", "libre"]:
		return false
	return state.resolution == null or (state.resolution.program_id == RESERVE and reserved_revision == 0)


static func _valid_turn(turn: Dictionary) -> bool:
	if turn.number == 1:
		return turn.active_id == OWNER and turn.phase in ["libre", "combate", "limpieza"]
	if turn.number == 2:
		return turn.active_id == "p2" and turn.phase in ["inicio", "libre", "combate", "limpieza"]
	return turn.number == 3 and turn.active_id == OWNER and turn.phase in ["inicio", "libre", "combate", "limpieza"]


func initial(hand_size: int = 2, alternate: bool = false) -> Dictionary:
	var state: Dictionary = Fixtures.snapshot()
	state.version_esquema = SCHEMA
	state.version_motor = engine_version
	state.catalog_id = CATALOG
	state.lifecycle = "en_curso"
	state.turn = {"number": 1, "active_id": OWNER, "phase": "libre", "counters": {}}
	Fixtures.add_zone(state.zones, "p1_apartadas", KIND, OWNER)
	Fixtures.add_zone(state.zones, "p2_apartadas", KIND, "p2")
	state.zones.p1_mano.cards.clear()
	state.instances.erase("c1")
	var prefix: String = "hidden" if alternate else "card"
	for index: int in hand_size:
		var id: String = "%s_%d" % [prefix, index + 1]
		state.instances[id] = Fixtures.instance(id, "test_action", OWNER)
		state.zones.p1_mano.cards.append(id)
	return state


static func reserve_request(state: Dictionary, actor: String, payload: Dictionary) -> Variant:
	if not payload.is_empty():
		return "formato_invalido"
	if actor != OWNER or not _can_reserve(state):
		return "accion_ilegal"
	var hand: Dictionary = Sequences._zone_for_holder(state, OWNER, "mano")
	var request: Dictionary = _request(RESERVE, RESERVE_OCCURRENCE, 1)
	request.context["hand_binding"] = Sequences._hand_binding(hand.cards)
	return request


static func return_request(state: Dictionary, actor: String, payload: Dictionary) -> Variant:
	if not payload.is_empty():
		return "formato_invalido"
	if actor != OWNER or state.resolution != null or not due(state) \
		or not _has_close(state, RESERVE_OCCURRENCE) or _has_close(state, RETURN_OCCURRENCE):
		return "accion_ilegal"
	return _request(RETURN, RETURN_OCCURRENCE, 3)


static func due(state: Dictionary) -> bool:
	return state.turn.number == 3 and state.turn.active_id == OWNER and state.turn.phase == "libre" \
		and state.zones.get("p1_apartadas", {}).get("cards", []).size() == 1


static func _can_reserve(state: Dictionary) -> bool:
	var slot: Dictionary = Sequences._zone_for_holder(state, OWNER, KIND)
	return state.turn.number == 1 and state.turn.active_id == OWNER and state.turn.phase == "libre" \
		and not slot.is_empty() and slot.cards.is_empty() \
		and not _has_close(state, RESERVE_OCCURRENCE)


static func _has_close(state: Dictionary, occurrence: String) -> bool:
	for close: Dictionary in state.authority.completed_sequences.values():
		if close.occurrence_id == occurrence:
			return true
	return false


static func _request(program: String, occurrence: String, turn: int) -> Dictionary:
	return {"program_id": program, "source_id": null, "recipients": [OWNER],
		"context": {"owner_id": OWNER, "occurrence_id": occurrence, "turn_number": turn, "entry_phase": "libre"}}


static func _bound_reserve(state: Dictionary, resolution: Dictionary) -> bool:
	# El resolutor vuelve a validar el vínculo después de mover la carta.
	var context: Dictionary = resolution.context
	return resolution.source_id == null and context.occurrence_id == RESERVE_OCCURRENCE \
		and context.owner_id == OWNER and context.turn_number == 1 and context.entry_phase == "libre" \
		and not _has_close(state, RESERVE_OCCURRENCE)


static func _bound_return(state: Dictionary, resolution: Dictionary) -> bool:
	return resolution.source_id == null and resolution.context == _request(RETURN, RETURN_OCCURRENCE, 3).context \
		and _has_close(state, RESERVE_OCCURRENCE) and not _has_close(state, RETURN_OCCURRENCE)


static func _scope(_state: Dictionary, _context: Dictionary) -> Array:
	return [OWNER]


static func _empty(params: Dictionary) -> bool:
	return params.is_empty()


static func _reserve(state: Dictionary, context: Dictionary, params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var offer: Variant = Sequences._offer_hand(state, context, params)
	if offer == null or selected.size() != 1:
		return false
	var index: int = offer.options.find(selected[0])
	var slot: Dictionary = Sequences._zone_for_holder(state, OWNER, KIND)
	if index < 0 or not slot.cards.is_empty():
		return false
	var hand: Dictionary = Sequences._zone_for_holder(state, OWNER, "mano")
	slot.cards.append(hand.cards.pop_at(index))
	return true


static func _return_card(state: Dictionary, _context: Dictionary, _params: Dictionary, _rng: RandomNumberGenerator, _selected: Array) -> bool:
	var slot: Dictionary = state.zones.p1_apartadas
	if slot.cards.size() != 1:
		return false
	var hand: Dictionary = Sequences._zone_for_holder(state, OWNER, "mano")
	hand.cards.append(slot.cards.pop_back())
	return true
