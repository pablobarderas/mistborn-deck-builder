extends RefCounted
## Ejecución por ID; nunca interpreta las notas del descriptor.
const Combat = preload("res://scripts/game/defender_combat.gd")
const Setup = preload("res://scripts/game/asesinar_setup.gd")
const Cycle = preload("res://scripts/game/card_cycle.gd")
const Refresh = preload("res://scripts/game/metal_refresh.gd")
const R = preload("res://scripts/game/sequence_registry.gd")
const CARD: String = "mercado_02_f03_izquierda"

static func allies(s: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id: String in s.instances:
		if Setup.definitions()[s.instances[id].definition_id].tipo == "aliado":
			ids.append(id)
	return ids

static func pending_ally(s: Dictionary) -> String:
	var index: int = s.turn.counters.get("e_ally", 0) - 1
	var ids: Array[String] = allies(s)
	return ids[index] if index >= 0 and index < ids.size() else ""

static func window_id(s: Dictionary) -> String:
	return "asesinar_window_%d" % s.turn.counters.get("e_window", 0)

static func eligible(s: Dictionary) -> bool:
	var owner: String = s.instances.esconderse.owner_id
	return owner != s.turn.active_id and not Combat.player(s, owner).eliminated and "esconderse" in s.zones[owner + "_mano"].cards

static func burn(p: Dictionary, token_id: String) -> String:
	var used: int = 0
	for token: Dictionary in p.metals:
		used += 1 if token.used_this_turn else 0
	if used >= p.burn_limit or p.burned.get("acero", 0) == R.MAX_INT:
		return "accion_ilegal"
	for token: Dictionary in p.metals:
		if token.token_id == token_id and token.metal == "acero" and not token.exhausted and not token.used_this_turn:
			token.used_this_turn = true
			p.burned["acero"] = p.burned.get("acero", 0) + 1
			return ""
	return "accion_ilegal"

static func react(s: Dictionary, actor: String, payload: Dictionary) -> String:
	if actor != s.instances.esconderse.owner_id:
		return "accion_ilegal"
	if not R.exact_keys(payload, ["window_id", "ally_id", "instance_id", "use"]) or not payload.window_id is String or not payload.ally_id is String or not payload.instance_id is String or not payload.use is bool:
		return "formato_invalido"
	if payload.window_id != window_id(s) or payload.ally_id != pending_ally(s) or payload.instance_id != "esconderse" or not eligible(s):
		return "eleccion_invalida"
	if payload.use:
		s.zones[actor + "_mano"].cards.erase("esconderse")
		s.zones[actor + "_descarte"].cards.append("esconderse")
	else:
		Combat.defeat(s, pending_ally(s))
	s.turn.counters = {}
	return ""

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.lifecycle != "en_curso" or s.turn.phase != "libre" or Combat.player(s, actor).eliminated:
		return "accion_ilegal"
	if s.turn.counters.get("e_stage", 0) == 1:
		return react(s, actor, payload) if kind == "reaccionar_esconderse" else "accion_ilegal"
	if actor != s.turn.active_id or not s.turn.counters.is_empty():
		return "accion_ilegal"
	var card: Dictionary = s.instances.asesinar
	var p: Dictionary = Combat.player(s, actor)
	if kind == "refrescar_metal":
		if not R.exact_keys(payload, ["instance_id", "token_id"]) or payload.instance_id != "asesinar" or not R.valid_id(payload.token_id):
			return "formato_invalido"
		if "asesinar" not in s.zones[actor + "_mano"].cards:
			return "accion_ilegal"
		for token: Dictionary in p.metals:
			if token.token_id == payload.token_id and token.metal in ["acero", "hierro"] and token.exhausted:
				if not Refresh.apply(s, actor, [payload.token_id]):
					return "accion_ilegal"
				s.zones[actor + "_mano"].cards.erase("asesinar")
				s.zones[actor + "_descarte"].cards.append("asesinar")
				return ""
		return "accion_ilegal"
	if kind not in ["jugar_asesinar", "adicional_asesinar"]:
		return "accion_no_soportada"
	var keys: Array = ["instance_id", "token_id", "market_id" if kind == "jugar_asesinar" else "ally_id"]
	if not R.exact_keys(payload, keys) or payload.instance_id != "asesinar" or not R.valid_id(payload.token_id):
		return "formato_invalido"
	if card.owner_id != actor or card.definition_id != CARD:
		return "accion_ilegal"
	if kind == "jugar_asesinar":
		if "asesinar" not in s.zones[actor + "_mano"].cards or p.turn_resources.ataque > R.MAX_INT - 3:
			return "accion_ilegal"
		if payload.market_id != null:
			if not R.valid_id(payload.market_id):
				return "formato_invalido"
			if payload.market_id not in s.zones.mercado.cards:
				return "accion_ilegal"
		var error: String = burn(p, payload.token_id)
		if not error.is_empty():
			return error
		p.turn_resources.ataque += 3
		s.zones[actor + "_mano"].cards.erase("asesinar")
		s.zones[actor + "_juego"].cards.append("asesinar")
		card.state.flags["asesinar_primary"] = true
		if payload.market_id != null:
			s.zones.mercado.cards.erase(payload.market_id)
			s.zones.eliminadas.cards.append(payload.market_id)
			var deck: Dictionary = s.zones.mazo_mercado
			if deck.cards.is_empty():
				# SRC-002 Miscellaneous: la recién eliminada también se recicla.
				deck.cards.assign(s.zones.eliminadas.cards)
				s.zones.eliminadas.cards.clear()
				for id: String in deck.cards:
					s.instances[id].owner_id = null
					s.instances[id].state = {"ability_uses": {}, "flags": {}}
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = s.authority.rng_seed
				rng.state = s.authority.rng_state
				Cycle.new(Setup.definitions(), s.catalog_id)._shuffle(deck.cards, rng)
				s.authority.rng_state = rng.state
			s.zones.mercado.cards.append(deck.cards.pop_back())
		return ""
	if not R.valid_id(payload.ally_id):
		return "formato_invalido"
	if "asesinar" not in s.zones[actor + "_juego"].cards or not card.state.flags.get("asesinar_primary", false) or card.state.flags.get("asesinar_secondary", false):
		return "accion_ilegal"
	var id: String = payload.ally_id
	var ally: Dictionary = s.instances.get(id, {})
	if id not in allies(s) or ally.owner_id == actor or Combat.player(s, ally.owner_id).eliminated or id not in s.zones[ally.owner_id + "_juego"].cards:
		return "accion_ilegal"
	if not Combat.protectors(s, ally.owner_id).is_empty() and not Combat.is_defender(ally.definition_id):
		return "accion_ilegal"
	var error: String = burn(p, payload.token_id)
	if not error.is_empty():
		return error
	card.state.flags["asesinar_secondary"] = true
	if eligible(s):
		if s.authority.next_id == R.MAX_INT:
			return "estado_invalido"
		s.turn.counters = {"e_stage": 1, "e_ally": allies(s).find(id) + 1, "e_window": s.authority.next_id}
		s.authority.next_id += 1
	else:
		Combat.defeat(s, id)
	return ""
