extends RefCounted
const Combat = preload("res://scripts/game/soldado_brazo_combat.gd")
const R = preload("res://scripts/game/sequence_registry.gd")
const CARDS: Dictionary = {"soldado": "mercado_05_f01_derecha", "brazo_peltre": "mercado_02_f04_derecha"}

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.lifecycle != "en_curso" or actor != s.turn.active_id or Combat.player(s, actor).eliminated:
		return "accion_ilegal"
	if kind in ["atacar_aliado", "resolver_combate"]:
		return Combat.apply(s, actor, kind, payload)
	var p: Dictionary = Combat.player(s, actor)
	if kind == "pasar_target":
		if not R.exact_keys(payload, ["target_id"]) or (payload.target_id != null and not R.valid_id(payload.target_id)):
			return "formato_invalido"
		if s.turn.phase != "combate" or not s.turn.counters.has("soldado_brazo_atacante") or s.target_id != actor:
			return "accion_ilegal"
		if payload.target_id != null and (payload.target_id == actor or payload.target_id not in Combat.alive(s)):
			return "eleccion_invalida"
		if payload.target_id != null:
			s.target_id = payload.target_id
		s.turn.active_id = s.player_order[s.turn.counters.soldado_brazo_atacante - 1]
		s.turn.counters = {"soldado_brazo_resuelto": 1}
		return ""
	if kind == "avanzar_turno_ensayo":
		if not payload.is_empty():
			return "formato_invalido"
		if s.turn.phase != "combate" or s.turn.counters != {"soldado_brazo_resuelto": 1} or s.turn.number == R.MAX_INT:
			return "accion_ilegal"
		for offset: int in range(1, s.player_order.size()):
			var next: String = s.player_order[(s.player_order.find(actor) + offset) % s.player_order.size()]
			if not Combat.player(s, next).eliminated:
				s.turn = {"number": s.turn.number + 1, "active_id": next, "phase": "libre", "counters": {}}
				var next_player: Dictionary = Combat.player(s, next)
				next_player.burned = {}
				for token: Dictionary in next_player.metals:
					token.used_this_turn = false
				return ""
		return "accion_ilegal"
	if s.turn.phase != "libre":
		return "accion_ilegal"
	match kind:
		"entrar_combate":
			if not payload.is_empty():
				return "formato_invalido"
			s.turn.phase = "combate"
			return ""
		"jugar_soldado", "activar_soldado", "jugar_brazo_peltre", "activar_brazo_peltre":
			var id: String = "soldado" if kind.ends_with("soldado") else "brazo_peltre"
			if not R.exact_keys(payload, ["instance_id"]) or not payload.instance_id is String or payload.instance_id != id:
				return "formato_invalido"
			var card: Dictionary = s.instances[id]
			if card.owner_id != actor or card.definition_id != CARDS[id]:
				return "accion_ilegal"
			if kind.begins_with("jugar_"):
				if id not in s.zones[actor + "_mano"].cards:
					return "accion_ilegal"
				s.zones[actor + "_mano"].cards.erase(id)
				s.zones[actor + "_juego"].cards.append(id)
				return ""
			var amount: int = 1 if id == "soldado" else 2
			var marker: String = id + "_turno"
			if id not in s.zones[actor + "_juego"].cards or p.burned.get("peltre", 0) < 1 or card.state.ability_uses.get(marker, 0) == s.turn.number or p.turn_resources.ataque > R.MAX_INT - amount:
				return "accion_ilegal"
			card.state.ability_uses[marker] = s.turn.number
			p.turn_resources.ataque += amount
			return ""
		"quemar_peltre":
			if not R.exact_keys(payload, ["token_id"]) or not R.valid_id(payload.token_id):
				return "formato_invalido"
			var used: int = 0
			for token: Dictionary in p.metals:
				used += 1 if token.used_this_turn else 0
			for token: Dictionary in p.metals:
				if token.token_id == payload.token_id and token.metal == "peltre" and not token.exhausted and not token.used_this_turn and used < p.burn_limit and p.burned.get("peltre", 0) < R.MAX_INT:
					token.used_this_turn = true
					p.burned["peltre"] = p.burned.get("peltre", 0) + 1
					return ""
			return "accion_ilegal"
	return "accion_no_soportada"
