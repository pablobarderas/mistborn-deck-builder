extends RefCounted
## Perfil cerrado por ID: primaria y adicional son intenciones independientes.
const Funding = preload("res://scripts/game/funding_play.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
const Core = preload("res://scripts/game/game_engine.gd")
const ACTION: String = "jugar_infiltrarse"
const MARK: String = "infiltrarse_revision"
const ADD_MARK: String = "infiltrarse_adicional_revision"
const CARD: String = "mercado_08_f04_izquierda"
const SOURCE_ID: String = "src_005_mercado_8"
const SOURCE_SHA256: String = "a33a249dee3271fbd88c2426e7eea72053990ccf8658c33fa448e84c17b5ee1d"

static func card_supported(card: Dictionary) -> bool:
	if card.id != CARD or card.tipo != "accion" or card.cantidad != 1 or card.coste_compra != 3 or card.metales != ["cobre", "bronce"] or card.vinculos != [] or card.rasgos != {} or card.habilidades.size() != 2:
		return false
	return Funding._same_descriptor(card.habilidades, [
		{"id": "principal_bronce", "momento": "al_jugar", "condicion": {"op": "metal_asignado", "metales": ["bronce"]}, "limite_por_turno": null, "efectos": [{"op": "ganar", "recurso": "ataque", "cantidad": 2, "objetivo": "propio"}, {"op": "ganar", "recurso": "recursos", "cantidad": 2, "objetivo": "propio"}]},
		{"id": "adicional_bronce", "momento": "al_jugar", "condicion": {"op": "todas", "condiciones": [{"op": "metal_asignado", "metales": ["bronce"]}, {"op": "primaria_aplicada", "habilidad_id": "principal_bronce"}]}, "limite_por_turno": null, "efectos": [{"op": "ganar", "recurso": "ataque", "cantidad": 1, "objetivo": "propio"}, {"op": "ganar", "recurso": "mision", "cantidad": 2, "objetivo": "propio"}]}])

static func source_supported(catalog: Dictionary) -> bool:
	for card: Dictionary in catalog.cartas:
		if card.id == CARD:
			if card.fuentes.size() != 1 or card.fuentes[0].id != SOURCE_ID:
				return false
			for source: Dictionary in catalog.fuentes:
				if source.id == SOURCE_ID:
					return source.tipo == "carta_fisica" and source.get("sha256") == SOURCE_SHA256
	return false

static func payload_error(payload: Dictionary) -> String:
	if not Registry.exact_keys(payload, ["instance_id", "ruta", "aplicar", "metal", "origen"]) or not Registry.valid_id(payload.instance_id) or not payload.aplicar is bool or payload.ruta not in ["primaria", "adicional", "metal"] or not payload.origen is Dictionary:
		return "formato_invalido"
	if payload.ruta == "metal":
		return "" if payload.aplicar and payload.metal in ["cobre", "bronce"] and payload.origen.is_empty() else "formato_invalido"
	if not payload.aplicar:
		return "" if payload.ruta == "primaria" and payload.metal == null and payload.origen.is_empty() else "formato_invalido"
	return "" if payload.metal == "bronce" and Registry.exact_keys(payload.origen, ["tipo", "id"]) and payload.origen.tipo in ["ficha", "carta"] and Registry.valid_id(payload.origen.id) else "formato_invalido"

static func apply(state: Dictionary, owner: String, payload: Dictionary, definitions: Dictionary) -> String:
	var syntax: String = payload_error(payload)
	if not syntax.is_empty():
		return syntax
	if state.mode != "competitivo" or state.players.size() != 2 or state.turn.number != 1:
		return "accion_ilegal"
	var player: Dictionary = Funding._funding_player(state, owner)
	var hand: Dictionary = Funding._zone(state, "mano", owner)
	var play: Dictionary = Funding._zone(state, "juego", owner)
	var extra: bool = payload.ruta == "adicional"
	if extra:
		var instance: Dictionary = state.instances.get(payload.instance_id, {})
		if state.turn.phase != "libre" or state.turn.active_id != owner or state.resolution != null or state.outcome != null or instance.get("owner_id") != owner or instance.get("definition_id") != CARD or payload.instance_id not in play.cards or not instance.state.ability_uses.has(MARK) or instance.state.ability_uses.has(ADD_MARK):
			return "accion_ilegal"
		# Solo una primaria aplicada puede habilitar el adicional.
		var paid: bool = false
		for receipt: Dictionary in state.authority.receipts.get(owner, {}).values():
			var cursor: Array = [0, 256]
			var parsed: Variant = _decode(receipt.canonical, cursor, 0)
			if parsed is Dictionary and parsed.get("tipo") == ACTION and parsed.payload.instance_id == payload.instance_id and parsed.payload.ruta == "primaria" and parsed.payload.aplicar:
				paid = true
		if not paid:
			return "accion_ilegal"
	elif not Funding._eligible(state, owner, payload.instance_id, CARD):
		return "accion_ilegal"
	var attack: int = (1 if extra else 2) if payload.aplicar and payload.ruta != "metal" else 0
	var coins: int = 2 if payload.ruta == "primaria" and payload.aplicar else 0
	var mission: int = 2 if extra else 0
	var fuel: String = ""
	var token: Dictionary = {}
	if payload.ruta != "metal" and payload.aplicar:
		if payload.origen.tipo == "carta":
			fuel = payload.origen.id
			var instance: Dictionary = state.instances.get(fuel, {})
			var definition: Dictionary = definitions.get(instance.get("definition_id"), {})
			if fuel == payload.instance_id or fuel not in hand.cards or instance.get("owner_id") != owner or definition.get("tipo") != "accion" or "bronce" not in definition.get("metales", []) or not instance.state.ability_uses.is_empty() or not instance.state.flags.is_empty():
				return "accion_ilegal"
		else:
			var used: int = 0
			for item: Dictionary in player.metals:
				used += 1 if item.used_this_turn else 0
				if item.token_id == payload.origen.id:
					token = item
			if token.is_empty() or token.metal != "bronce" or token.exhausted or token.used_this_turn or used >= player.burn_limit:
				return "accion_ilegal"
	if player.turn_resources.ataque > Registry.MAX_INT - attack or player.turn_resources.recursos > Registry.MAX_INT - coins or player.turn_resources.mision > Registry.MAX_INT - mission or play.cards.size() > 10000 - (0 if extra else 1) - (1 if not fuel.is_empty() else 0):
		return "estado_invalido"
	if not token.is_empty():
		if player.burned.get("bronce", 0) == Registry.MAX_INT:
			return "estado_invalido"
		token.used_this_turn = true
		player.burned["bronce"] = player.burned.get("bronce", 0) + 1
	var moving: Array = [] if extra else [payload.instance_id]
	if not fuel.is_empty():
		moving.append(fuel)
	for id: String in moving:
		if not state.instances[id].state.ability_uses.is_empty() or not state.instances[id].state.flags.is_empty():
			return "estado_invalido"
		hand.cards.erase(id)
		play.cards.append(id)
		state.instances[id].state.ability_uses[MARK] = state.revision + 1
	if extra:
		state.instances[payload.instance_id].state.ability_uses[ADD_MARK] = state.revision + 1
	player.turn_resources.ataque += attack
	player.turn_resources.recursos += coins
	player.turn_resources.mision += mission
	return ""

static func closures_valid(state: Dictionary, definitions: Dictionary) -> bool:
	var expected: Dictionary = {}
	var primary_paid: Dictionary = {}
	var token_uses: Dictionary = {}
	var engine: Core = Core.new({}, "canonical_only")
	for owner: String in state.authority.receipts:
		var receipts: Array = state.authority.receipts[owner].values()
		receipts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.revision_aplicada < b.revision_aplicada)
		for receipt: Dictionary in receipts:
			var cursor: Array = [0, 256]
			var parsed: Variant = _decode(receipt.canonical, cursor, 0)
			if cursor[0] != receipt.canonical.length() or not parsed is Dictionary or parsed.get("tipo") != ACTION:
				continue
			if not engine._check_syntax(parsed).is_empty() or Core.canonical_intent(parsed) != receipt.canonical or parsed.match_id != state.match_id or state.authority.receipts[owner].get(parsed.action_id, {}) != receipt or parsed.expected_revision != receipt.revision_aplicada - 1 or not payload_error(parsed.payload).is_empty():
				return false
			var payload: Dictionary = parsed.payload
			var card: Dictionary = state.instances.get(payload.instance_id, {})
			if card.get("definition_id") != CARD or card.get("owner_id") != owner:
				return false
			var extra: bool = payload.ruta == "adicional"
			if extra:
				if not primary_paid.get(payload.instance_id, false) or expected[payload.instance_id].has(ADD_MARK):
					return false
				expected[payload.instance_id][ADD_MARK] = receipt.revision_aplicada
			else:
				if expected.has(payload.instance_id):
					return false
				expected[payload.instance_id] = {MARK: receipt.revision_aplicada}
				primary_paid[payload.instance_id] = payload.ruta == "primaria" and payload.aplicar
			if payload.ruta != "metal" and payload.aplicar:
				if payload.origen.tipo == "carta":
					var fuel: Dictionary = state.instances.get(payload.origen.id, {})
					var definition: Dictionary = definitions.get(fuel.get("definition_id"), {})
					if fuel.get("owner_id") != owner or definition.get("tipo") != "accion" or "bronce" not in definition.get("metales", []) or expected.has(payload.origen.id):
						return false
					expected[payload.origen.id] = {MARK: receipt.revision_aplicada}
				else:
					if token_uses.has(payload.origen.id):
						return false
					token_uses[payload.origen.id] = true
					var found: bool = false
					for token: Dictionary in Funding._funding_player(state, owner).metals:
						if token.token_id == payload.origen.id and token.metal == "bronce" and token.used_this_turn and not token.exhausted:
							found = true
					if not found:
						return false
	var count: int = 0
	for instance: Dictionary in state.instances.values():
		count += 1 if instance.definition_id == CARD else 0
		if expected.has(instance.instance_id):
			if instance.state.ability_uses != expected[instance.instance_id] or not instance.state.flags.is_empty():
				return false
			var zone: Dictionary = _location(state, instance.instance_id)
			if zone.kind not in ["juego", "eliminadas"] or (zone.kind == "juego" and zone.holder_id != instance.owner_id):
				return false
		elif not instance.state.ability_uses.is_empty() or not instance.state.flags.is_empty() or (instance.definition_id == CARD and _location(state, instance.instance_id).get("kind") == "juego"):
			return false
	return count <= 1

static func _location(state: Dictionary, id: String) -> Dictionary:
	for zone: Dictionary in state.zones.values():
		if id in zone.cards:
			return zone
	return {}


static func _decode(value: String, cursor: Array, depth: int) -> Variant:
	# Lee sólo la representación canónica acotada de P07; nunca ejecuta datos.
	cursor[1] -= 1
	if cursor[0] < 0 or cursor[0] >= value.length() or cursor[1] < 0 or depth > 8:
		cursor[0] = -10000
		return null
	var kind: String = value[cursor[0]]
	cursor[0] += 1
	if kind == "n":
		return null
	if kind == "b":
		if cursor[0] < value.length() and value[cursor[0]] in ["0", "1"]:
			cursor[0] += 1
			return value[cursor[0] - 1] == "1"
	else:
		var delimiter: String = {"i": ";", "s": ":", "a": "[", "d": "{"}.get(kind, "")
		var end: int = value.find(delimiter, cursor[0]) if not delimiter.is_empty() else -1
		if end >= cursor[0]:
			var digits: String = value.substr(cursor[0], end - cursor[0])
			if digits.is_valid_int():
				var count: int = int(digits)
				cursor[0] = end + 1
				if kind == "i":
					return count
				if count >= 0 and count <= 4096:
					if kind == "s" and cursor[0] + count <= value.length():
						var result: String = value.substr(cursor[0], count)
						cursor[0] += count
						return result
					if kind in ["a", "d"] and count <= 256:
						var result: Variant = [] if kind == "a" else {}
						for index: int in count:
							var item: Variant = _decode(value, cursor, depth + 1)
							if cursor[0] < 0:
								return null
							if kind == "a":
								result.append(item)
							else:
								if not item is String or result.has(item):
									cursor[0] = -10000
									return null
								result[item] = _decode(value, cursor, depth + 1)
								if cursor[0] < 0:
									return null
						if cursor[0] < value.length() and value[cursor[0]] == ("]" if kind == "a" else "}"):
							cursor[0] += 1
							return result
	cursor[0] = -10000
	return null
