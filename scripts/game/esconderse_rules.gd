extends RefCounted
## Ventana de derrota aislada. Nunca ejecuta texto de efectos ni reglas de cartas disparadoras.
const Combat = preload("res://scripts/game/defender_combat.gd")
const Setup = preload("res://scripts/game/esconderse_setup.gd")
const R = preload("res://scripts/game/sequence_registry.gd")
const CARD: String = "mercado_03_f02_izquierda"

static func allies(s: Dictionary) -> Array[String]:
	var result: Array[String] = []
	# Orden técnico estable de fixture, conservado incluso tras mover cartas.
	for id: String in s.instances:
		if Setup.definitions()[s.instances[id].definition_id].tipo == "aliado":
			result.append(id)
	return result

static func pending_ally(s: Dictionary) -> String:
	var position: int = s.turn.counters.get("e_ally", 0) - 1
	var ids: Array[String] = allies(s)
	return ids[position] if position >= 0 and position < ids.size() else ""

static func window_id(s: Dictionary) -> String:
	return "esconderse_window_%d" % s.turn.counters.get("e_window", 0)

static func eligible(s: Dictionary) -> bool:
	var owner: String = s.instances.esconderse.owner_id
	return owner != s.turn.active_id and not Combat.player(s, owner).eliminated and "esconderse" in s.zones[owner + "_mano"].cards

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.lifecycle != "en_curso" or Combat.player(s, actor).eliminated:
		return "accion_ilegal"
	var c: Dictionary = s.turn.counters
	if c.get("e_stage", 0) == 1:
		if kind != "reaccionar_esconderse" or actor != s.instances.esconderse.owner_id:
			return "accion_ilegal"
		if not R.exact_keys(payload, ["window_id", "ally_id", "instance_id", "use"]) or not payload.window_id is String or not payload.ally_id is String or not payload.instance_id is String or not payload.use is bool:
			return "formato_invalido"
		if payload.window_id != window_id(s) or payload.ally_id != pending_ally(s) or payload.instance_id != "esconderse" or not eligible(s):
			return "eleccion_invalida"
		if payload.use:
			var owner: String = s.instances.esconderse.owner_id
			s.zones[owner + "_mano"].cards.erase("esconderse")
			s.zones[owner + "_descarte"].cards.append("esconderse")
		else:
			Combat.defeat(s, pending_ally(s))
		c.e_stage = 0
		return advance(s)
	if actor != s.turn.active_id or not c.is_empty():
		return "accion_ilegal"
	if kind == "entrar_combate":
		if not payload.is_empty() or s.turn.phase != "libre":
			return "accion_ilegal"
		s.turn.phase = "combate"
		return ""
	if kind == "ensayo_voragine":
		if not payload.is_empty() or s.turn.phase != "libre":
			return "accion_ilegal"
		s.turn.counters = {"e_stage": 0, "e_mode": 2, "e_cursor": 0, "e_ally": 0, "e_window": 0}
		return advance(s)
	if kind not in ["atacar_aliado", "ensayo_asesinar", "ensayo_lanzamonedas"]:
		return "accion_no_soportada"
	if not R.exact_keys(payload, ["instance_id"]) or not R.valid_id(payload.instance_id):
		return "formato_invalido"
	var id: String = payload.instance_id
	var card: Dictionary = s.instances.get(id, {})
	if card.is_empty() or id not in allies(s) or card.owner_id == actor or Combat.player(s, card.owner_id).eliminated or id not in s.zones[card.owner_id + "_juego"].cards:
		return "accion_ilegal"
	if not Combat.protectors(s, card.owner_id).is_empty() and not Combat.is_defender(card.definition_id):
		return "accion_ilegal"
	if kind == "atacar_aliado":
		if s.turn.phase != "combate":
			return "accion_ilegal"
		var cost: int = Combat.defense(card.definition_id)
		var p: Dictionary = Combat.player(s, actor)
		if p.turn_resources.ataque < cost:
			return "accion_ilegal"
		p.turn_resources.ataque -= cost
	elif s.turn.phase != "libre":
		return "accion_ilegal"
	s.turn.counters = {"e_stage": 0, "e_mode": 1, "e_cursor": 0, "e_ally": allies(s).find(id) + 1, "e_window": 0}
	return offer(s, id)

static func offer(s: Dictionary, id: String) -> String:
	if eligible(s):
		if s.authority.next_id == R.MAX_INT:
			return "estado_invalido"
		s.turn.counters.e_window = s.authority.next_id
		s.authority.next_id += 1
		s.turn.counters.e_stage = 1
		return ""
	Combat.defeat(s, id)
	return advance(s)

static func advance(s: Dictionary) -> String:
	var c: Dictionary = s.turn.counters
	if c.e_mode == 2:
		var ids: Array[String] = allies(s)
		while c.e_cursor < ids.size():
			var id: String = ids[c.e_cursor]
			c.e_cursor += 1
			var owner: String = s.instances[id].owner_id
			if owner != s.turn.active_id and not Combat.player(s, owner).eliminated and id in s.zones[owner + "_juego"].cards:
				c.e_ally = c.e_cursor
				return offer(s, id)
		# Fixture cerrado con mazo vacío: eliminación sin reposición de mercado.
		for id: String in s.zones.mercado.cards:
			s.zones.eliminadas.cards.append(id)
		s.zones.mercado.cards.clear()
	s.turn.counters = {}
	return ""
