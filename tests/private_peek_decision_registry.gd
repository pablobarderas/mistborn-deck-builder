extends "res://scripts/game/sequence_registry.gd"

const Fixtures = preload("res://tests/game_state_fixtures.gd")
const Sequences = preload("res://tests/sequence_fixtures.gd")
const SCHEMA: int = 14
const ENGINE: String = "e3-peek-decision-fixture-1/godot-4.7.2"
const CATALOG: String = "e3_peek_decision_fixture"
const PROGRAM: String = "private_peek_decision_fixture_v1"
const OCCURRENCE: String = "private_peek_decision_turn_1"
const ACTION: String = "decidir_cima_ensayo"

var engine_version: String


func _init(fail_after: bool = false) -> void:
	engine_version = ENGINE + ("/fail" if fail_after else "")
	var steps: Array = [Sequences.step("confirm", "peek")]
	if fail_after:
		steps.append(Sequences.step("fail", "fail"))
	var context: Dictionary = BASE_CONTEXT.duplicate()
	context["deck_binding"] = "id"
	context["top_id"] = "id"
	super({"operations": {
		"peek": {"params": {}, "validate_params": _empty_params, "offer": _offer,
			"auto_empty": _auto_empty, "execute": _confirm},
		"fail": {"params": {}, "validate_params": _empty_params, "execute": Sequences._fail}
	}, "programs": {PROGRAM: {"steps": steps, "context": context,
		"scope": _scope, "allow_null_source": true, "binding": _binding}}})


func snapshot_profile() -> Dictionary:
	return {"schema_version": SCHEMA, "engine_version": engine_version}


func accepts_snapshot(state: Dictionary) -> bool:
	if state.catalog_id != CATALOG or state.mode != "competitivo" or state.player_order != ["p1", "p2"] \
		or state.lifecycle != "en_curso" or state.turn.number != 1 or state.turn.active_id != "p1" \
		or state.turn.phase != "libre":
		return false
	var closes: Dictionary = state.authority.completed_sequences
	if closes.size() > 1:
		return false
	for close: Dictionary in closes.values():
		if close.program_id != PROGRAM or close.occurrence_id != OCCURRENCE \
			or close.owner_id != "p1" or close.turn_number != 1:
			return false
	return state.resolution == null or (closes.is_empty() and state.resolution.program_id == PROGRAM)


func initial(deck: Array = ["c2"], alternate: bool = false) -> Dictionary:
	var state: Dictionary = Fixtures.snapshot()
	state.version_esquema = SCHEMA
	state.version_motor = engine_version
	state.catalog_id = CATALOG
	state.lifecycle = "en_curso"
	state.turn = {"number": 1, "active_id": "p1", "phase": "libre", "counters": {}}
	state.zones.p1_mazo.cards.clear()
	state.instances.erase("c2")
	for index: int in deck.size():
		var id: String = str(deck[index])
		state.instances[id] = Fixtures.instance(id, "test_action", "p1")
		state.zones.p1_mazo.cards.append(id)
	if alternate and not deck.is_empty():
		var old_id: String = state.zones.p1_mazo.cards.back()
		var new_id: String = "alternate_top"
		state.instances.erase(old_id)
		state.instances[new_id] = Fixtures.instance(new_id, "test_action", "p1")
		state.zones.p1_mazo.cards[-1] = new_id
	return state


static func start(state: Dictionary, actor: String, payload: Dictionary) -> Variant:
	if not payload.is_empty():
		return "formato_invalido"
	if actor != "p1" or state.turn.number != 1 or state.turn.active_id != actor \
		or state.turn.phase != "libre" or state.resolution != null \
		or not state.authority.completed_sequences.is_empty():
		return "accion_ilegal"
	var deck: Dictionary = Sequences._zone_for_holder(state, actor, "mazo")
	if deck.is_empty():
		return "estado_invalido"
	return {"program_id": PROGRAM, "source_id": null, "recipients": [actor],
		"context": {"owner_id": actor, "turn_number": 1, "entry_phase": "libre",
			"occurrence_id": OCCURRENCE, "deck_binding": _fingerprint(deck.cards),
			"top_id": "none" if deck.cards.is_empty() else deck.cards.back()}}


static func _binding(state: Dictionary, resolution: Dictionary) -> bool:
	var context: Dictionary = resolution.context
	var deck: Dictionary = Sequences._zone_for_holder(state, "p1", "mazo")
	var top_id: String = context.top_id
	var matching: bool = context.deck_binding == _fingerprint(deck.cards) \
		and (top_id == "none" if deck.cards.is_empty() else top_id == deck.cards.back())
	if resolution.get("cursor", 0) > 0 and not matching:
		var eliminated: Dictionary = Sequences._zone_for_holder(state, null, "eliminadas")
		var reconstructed: Array = deck.cards.duplicate()
		reconstructed.append(top_id)
		matching = not eliminated.is_empty() and top_id in eliminated.cards \
			and context.deck_binding == _fingerprint(reconstructed)
	return resolution.source_id == null and context.occurrence_id == OCCURRENCE \
		and context.owner_id == "p1" and context.turn_number == 1 \
		and context.entry_phase == "libre" and not deck.is_empty() \
		and matching


static func _scope(_state: Dictionary, _context: Dictionary) -> Array:
	return ["p1"]


static func _empty_params(params: Dictionary) -> bool:
	return params.is_empty()


static func _fingerprint(cards: Array) -> String:
	return "deck_" + JSON.stringify(cards).sha256_text()


static func _offer(state: Dictionary, context: Dictionary, _params: Dictionary) -> Dictionary:
	var deck: Dictionary = Sequences._zone_for_holder(state, context.owner_id, "mazo")
	if deck.is_empty() or context.deck_binding != _fingerprint(deck.cards):
		return {}
	if deck.cards.is_empty():
		return {"kind": "eleccion", "recipients": [context.owner_id], "options": [], "min": 0, "max": 0}
	var card: Dictionary = state.instances[deck.cards.back()]
	if card.owner_id != context.owner_id:
		return {}
	return {"kind": "eleccion", "recipients": [context.owner_id], "options": ["conservar", "eliminar"], "min": 1, "max": 1}


static func _auto_empty(state: Dictionary, context: Dictionary, _params: Dictionary) -> bool:
	return Sequences._zone_for_holder(state, context.owner_id, "mazo").cards.is_empty()


static func _confirm(state: Dictionary, context: Dictionary, params: Dictionary, _rng: RandomNumberGenerator, selected: Array) -> bool:
	var offer: Dictionary = _offer(state, context, params)
	if selected.is_empty() and offer.get("options") == []:
		return true
	if offer.is_empty() or selected.size() != 1 or selected[0] not in offer.options:
		return false
	if selected[0] == "conservar":
		return true
	var deck: Dictionary = Sequences._zone_for_holder(state, context.owner_id, "mazo")
	var eliminated: Dictionary = Sequences._zone_for_holder(state, null, "eliminadas")
	if deck.is_empty() or eliminated.is_empty() or deck.cards.is_empty():
		return false
	var card_id: String = deck.cards.back()
	if not state.instances.has(card_id) or state.instances[card_id].owner_id != context.owner_id:
		return false
	deck.cards.pop_back()
	eliminated.cards.append(card_id)
	return true
