extends RefCounted
## Primitivas internas de autoridad; el manejador decide cuándo y cuánto robar.
## No registra acciones de cliente, ejecuta efectos ni completa el turno.

const Validator = preload("res://scripts/game/state_validator.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
var _registry: Registry
var _definitions: Dictionary
var _catalog_id: String


func _init(definitions: Dictionary, catalog_id: String, registry: Registry = null) -> void:
	_definitions = definitions.duplicate(true)
	_catalog_id = catalog_id
	_registry = registry


func draw(snapshot: Variant, player_id: Variant, count: Variant, rng: Variant) -> Dictionary:
	var code: String = _check(snapshot, player_id)
	if not code.is_empty():
		return _result(code)
	if typeof(count) != TYPE_INT or count < 0 or not rng is RandomNumberGenerator:
		return _result("formato_invalido")
	var zones: Dictionary = _personal_zones(snapshot, player_id)
	var available: int = zones.mazo.cards.size() + zones.descarte.cards.size()
	var draw_count: int = mini(count, available)
	if draw_count == 0:
		return _result("")
	var candidate: Dictionary = snapshot.duplicate(true)
	zones = _personal_zones(candidate, player_id)
	var staged_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	staged_rng.seed = rng.seed
	staged_rng.state = rng.state
	for unused: int in draw_count:
		if zones.mazo.cards.is_empty():
			zones.mazo.cards.assign(zones.descarte.cards)
			zones.descarte.cards.clear()
			_shuffle(zones.mazo.cards, staged_rng)
		zones.mano.cards.append(zones.mazo.cards.pop_back())
	if not _valid(candidate):
		return _result("estado_invalido")
	# El RNG pertenece a la transacción; GameEngine guarda su estado al commit.
	snapshot.merge(candidate, true)
	rng.state = staged_rng.state
	return _result("")


func discard(snapshot: Variant, player_id: Variant, instance_ids: Variant) -> Dictionary:
	return _discard(snapshot, player_id, instance_ids, false)


func discard_from_hand(snapshot: Variant, player_id: Variant, instance_ids: Variant) -> bool:
	if not instance_ids is Array or instance_ids.is_empty():
		return false
	return _discard(snapshot, player_id, instance_ids, true).ok


func return_discard_to_deck(snapshot: Variant, player_id: Variant, draw_order: Variant) -> bool:
	if not draw_order is Array or draw_order.is_empty() or not _check(snapshot, player_id).is_empty():
		return false
	var discard_cards: Array = _personal_zones(snapshot, player_id).descarte.cards
	var selected: Dictionary = {}
	for id: Variant in draw_order:
		if not id is String or id not in discard_cards or selected.has(id):
			return false
		selected[id] = true
	var candidate: Dictionary = snapshot.duplicate(true)
	var zones: Dictionary = _personal_zones(candidate, player_id)
	for index: int in range(draw_order.size() - 1, -1, -1):
		var id: String = draw_order[index]
		zones.descarte.cards.erase(id)
		zones.mazo.cards.append(id)
	return _commit(snapshot, candidate).ok


func eliminate_from_discard(snapshot: Variant, player_id: Variant, instance_id: Variant) -> bool:
	if not instance_id is String or not _check(snapshot, player_id).is_empty():
		return false
	if instance_id not in _personal_zones(snapshot, player_id).descarte.cards:
		return false
	var candidate: Dictionary = snapshot.duplicate(true)
	var discard_zone: Dictionary = _personal_zones(candidate, player_id).descarte
	for zone: Dictionary in candidate.zones.values():
		if zone.kind == "eliminadas" and zone.holder_id == null:
			discard_zone.cards.erase(instance_id)
			zone.cards.append(instance_id)
			return _commit(snapshot, candidate).ok
	return false


func _discard(snapshot: Variant, player_id: Variant, instance_ids: Variant, hand_only: bool) -> Dictionary:
	var code: String = _check(snapshot, player_id)
	if not code.is_empty():
		return _result(code)
	if not instance_ids is Array:
		return _result("formato_invalido")
	var zones: Dictionary = _personal_zones(snapshot, player_id)
	var seen: Dictionary = {}
	for id: Variant in instance_ids:
		if not id is String or seen.has(id):
			return _result("formato_invalido")
		seen[id] = true
		if not id in zones.mano.cards and (hand_only or not id in zones.juego.cards):
			return _result("accion_ilegal")
	var candidate: Dictionary = snapshot.duplicate(true)
	zones = _personal_zones(candidate, player_id)
	for id: String in instance_ids:
		zones.mano.cards.erase(id)
		if not hand_only:
			zones.juego.cards.erase(id)
		zones.descarte.cards.append(id)
	return _commit(snapshot, candidate)


func cleanup_cards(snapshot: Variant, player_id: Variant) -> Dictionary:
	var code: String = _check(snapshot, player_id)
	if not code.is_empty():
		return _result(code)
	var zones: Dictionary = _personal_zones(snapshot, player_id)
	var selected: Array = zones.mano.cards.duplicate()
	for id: String in zones.juego.cards:
		var definition_id: String = snapshot.instances[id].definition_id
		if _definitions[definition_id].tipo != "aliado":
			selected.append(id)
	return discard(snapshot, player_id, selected)


func _check(snapshot: Variant, player_id: Variant) -> String:
	if not _valid(snapshot):
		return "estado_invalido"
	if not player_id is String:
		return "formato_invalido"
	for player: Dictionary in snapshot.players:
		if player.player_id == player_id:
			return ""
	return "accion_ilegal"


func _valid(snapshot: Variant) -> bool:
	return Validator.new().validate(snapshot, _definitions, _catalog_id, _registry).ok


func _personal_zones(snapshot: Dictionary, player_id: String) -> Dictionary:
	var result: Dictionary = {}
	for zone: Dictionary in snapshot.zones.values():
		if zone.holder_id == player_id:
			result[zone.kind] = zone
	return result


func _commit(snapshot: Dictionary, candidate: Dictionary) -> Dictionary:
	if not _valid(candidate):
		return _result("estado_invalido")
	snapshot.merge(candidate, true)
	return _result("")


func _shuffle(cards: Array, rng: RandomNumberGenerator) -> void:
	for index: int in range(cards.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var saved: Variant = cards[index]
		cards[index] = cards[other]
		cards[other] = saved


func _result(code: String) -> Dictionary:
	return {"ok": code.is_empty(), "codigo": "aceptada" if code.is_empty() else code}
