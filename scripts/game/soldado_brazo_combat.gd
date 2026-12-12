extends RefCounted
## Combate ordinario cerrado. Nunca interpreta texto ni admite derrota directa.
const CARD: String = "mercado_02_f04_derecha"
const MAT_CARD := "mercado_08_f02_derecha"
const MAT_PROFILE := "e3_integrated_mataneblinos_v1_snapshot9"
const SOLDADO: String = "mercado_05_f01_derecha"
const R = preload("res://scripts/game/sequence_registry.gd")

static func player(s: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in s.players:
		if p.player_id == id:
			return p
	return {}

static func alive(s: Dictionary) -> Array:
	var ids: Array = []
	for id: String in s.player_order:
		if not player(s, id).eliminated:
			ids.append(id)
	return ids

static func defense(definition: String) -> int:
	return 2 if definition in [SOLDADO, "fixture_ally"] else 3

static func supports_mataneblinos(s: Dictionary) -> bool:
	return s.get("catalog_id", "").begins_with(MAT_PROFILE + "_")

static func is_defender(definition: String, state: Dictionary = {}) -> bool:
	return definition in [CARD, SOLDADO] or (definition == MAT_CARD and supports_mataneblinos(state))

static func protectors(s: Dictionary, owner: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in s.zones[owner + "_juego"].cards:
		if s.instances[id].owner_id == owner and is_defender(s.instances[id].definition_id, s):
			ids.append(id)
	return ids

static func protector(s: Dictionary, owner: String) -> String:
	var ids: Array[String] = protectors(s, owner)
	return "" if ids.is_empty() else ids[0]

static func ambiguous_branches(s: Dictionary, actor: String, amount: int) -> bool:
	if amount > 0:
		for owner: String in alive(s):
			if owner != actor and protectors(s, owner).size() > 1:
				return true
	return false

static func defeat(s: Dictionary, id: String) -> void:
	var owner: String = s.instances[id].owner_id
	s.zones[owner + "_juego"].cards.erase(id)
	s.zones[owner + "_descarte"].cards.append(id)

static func damage(s: Dictionary, owner: String, amount: int) -> void:
	var p: Dictionary = player(s, owner)
	p.health = maxi(0, p.health - amount)
	p.eliminated = p.health == 0

static func branch(s: Dictionary, owner: String, amount: int) -> int:
	# Una rama de Target propio absorbe solo aquí la defensa del titular.
	var id: String = protector(s, owner)
	if not id.is_empty():
		var cost: int = defense(s.instances[id].definition_id)
		if amount < cost:
			return 0
		defeat(s, id)
		amount -= cost
	var dealt: int = mini(amount, player(s, owner).health)
	damage(s, owner, dealt)
	return dealt

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.turn.phase != "combate" or not s.turn.counters.is_empty():
		return "accion_ilegal"
	var p: Dictionary = player(s, actor)
	if kind == "atacar_aliado":
		if not R.exact_keys(payload, ["instance_id"]) or not R.valid_id(payload.instance_id):
			return "formato_invalido"
		var id: String = payload.instance_id
		var card: Dictionary = s.instances.get(id, {})
		if card.is_empty() or card.owner_id == actor or card.definition_id not in [CARD, SOLDADO, "fixture_ally"] or player(s, card.owner_id).eliminated or id not in s.zones[card.owner_id + "_juego"].cards:
			return "accion_ilegal"
		if not protector(s, card.owner_id).is_empty() and not is_defender(card.definition_id, s):
			return "accion_ilegal"
		var cost: int = defense(card.definition_id)
		if p.turn_resources.ataque < cost:
			return "accion_ilegal"
		p.turn_resources.ataque -= cost
		defeat(s, id)
		return ""
	if kind != "resolver_combate":
		return "accion_no_soportada"
	if not R.exact_keys(payload, ["damage", "target_order"]) or not payload.damage is int or not payload.target_order is Array:
		return "formato_invalido"
	for choice: Variant in payload.target_order:
		if not R.valid_id(choice):
			return "formato_invalido"
	var amount: int = payload.damage
	if amount < 0 or amount > p.turn_resources.ataque or (s.target_id == actor and amount not in [0, p.turn_resources.ataque]):
		return "accion_ilegal"
	var choices: Array = payload.target_order.duplicate()
	var damaged_holder: String = ""
	if s.target_id == actor:
		if ambiguous_branches(s, actor, amount):
			return "accion_ilegal"
		for owner: String in alive(s):
			if owner != actor:
				branch(s, owner, amount)
	else:
		var remaining: int = amount
		while remaining > 0 and alive(s).size() > 1:
			var ids: Array = alive(s)
			var owner: String = s.target_id if s.target_id != null else (ids[0] if ids[1] == actor else ids[1])
			# El ataque explícito al jugador requiere retirar primero su Defensor.
			if not protector(s, owner).is_empty():
				return "accion_ilegal"
			var dealt: int = mini(remaining, player(s, owner).health)
			damage(s, owner, dealt)
			remaining -= dealt
			ids = alive(s)
			if not player(s, owner).eliminated:
				if dealt > 0 and s.target_id != null:
					damaged_holder = owner
				break
			if ids.size() <= 2:
				s.target_id = null
			elif not choices.is_empty() and choices[0] in ids:
				s.target_id = choices.pop_front()
				if s.target_id == actor:
					# Al tomar Target propio debe asignarse toda la reserva restante.
					# Una asignacion parcial no puede omitir esa rama automatica.
					if amount != p.turn_resources.ataque:
						return "accion_ilegal"
					if ambiguous_branches(s, actor, remaining):
						return "accion_ilegal"
					for rival: String in ids:
						if rival != actor:
							branch(s, rival, remaining)
					remaining = 0
			else:
				return "eleccion_invalida"
	if not choices.is_empty():
		return "eleccion_invalida"
	p.turn_resources.ataque -= amount
	var survivors: Array = alive(s)
	if survivors.size() <= 2:
		s.target_id = null
	if survivors.size() == 1:
		s.lifecycle = "finalizada"
		s.turn.phase = "finalizada"
		s.outcome = {"winner_id": actor, "reason": "ultimo_superviviente", "mission_id": null, "turn_number": s.turn.number}
	elif not damaged_holder.is_empty() and survivors.size() >= 3:
		s.turn.counters = {"soldado_brazo_atacante": s.player_order.find(actor) + 1}
		s.turn.active_id = damaged_holder
	else:
		s.turn.counters = {"soldado_brazo_resuelto": 1}
	return ""
