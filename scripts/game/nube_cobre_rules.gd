extends RefCounted
## Máquina cerrada de combate y ventanas. Los contadores son privados del ensayo.
const Combat = preload("res://scripts/game/defender_combat.gd")
const R = preload("res://scripts/game/sequence_registry.gd")
const CARD: String = "mercado_06_f01_izquierda"

static func index(s: Dictionary, id: String) -> int:
	return s.player_order.find(id) + 1

static func id_at(s: Dictionary, value: int) -> String:
	return s.player_order[value - 1] if value > 0 and value <= s.player_order.size() else ""

static func eligible(s: Dictionary) -> bool:
	var owner: String = s.instances.nube.owner_id
	return owner != s.turn.active_id and not Combat.player(s, owner).eliminated and "nube" in s.zones[owner + "_mano"].cards

static func window_id(s: Dictionary) -> String:
	return "nube_window_%d" % s.turn.counters.get("n_window", 0)

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.lifecycle != "en_curso" or Combat.player(s, actor).eliminated:
		return "accion_ilegal"
	var c: Dictionary = s.turn.counters
	var stage: int = c.get("n_stage", 0)
	if stage == 1:
		if kind != "reaccionar_nube" or actor != s.instances.nube.owner_id:
			return "accion_ilegal"
		if not R.exact_keys(payload, ["window_id", "recipient_id", "instance_id", "use"]) or not payload.window_id is String or not payload.recipient_id is String or not payload.instance_id is String or not payload.use is bool:
			return "formato_invalido"
		if payload.window_id != window_id(s) or payload.recipient_id != id_at(s, c.n_recipient) or payload.instance_id != "nube" or not eligible(s):
			return "eleccion_invalida"
		if payload.use:
			var owner: String = s.instances.nube.owner_id
			s.zones[owner + "_mano"].cards.erase("nube")
			s.zones[owner + "_descarte"].cards.append("nube")
		deal(s, maxi(0, c.n_amount - (3 if payload.use else 0)))
		return advance(s)
	if stage == 2:
		if kind != "elegir_target" or actor != s.turn.active_id or not R.exact_keys(payload, ["target_id"]) or not payload.target_id is String:
			return "accion_ilegal"
		if payload.target_id not in Combat.alive(s):
			return "eleccion_invalida"
		if payload.target_id == actor and Combat.player(s, actor).turn_resources.ataque != 0:
			return "accion_ilegal"
		s.target_id = payload.target_id
		if payload.target_id == actor:
			c.n_aoe = 1
			c.n_cursor = 0
		else:
			c.n_recipient = index(s, payload.target_id)
		c.n_stage = 0
		return advance(s)
	if stage == 3:
		if kind != "pasar_target" or actor != id_at(s, c.n_holder) or not R.exact_keys(payload, ["target_id"]):
			return "accion_ilegal"
		if payload.target_id != null and (not payload.target_id is String or payload.target_id == actor or payload.target_id not in Combat.alive(s)):
			return "eleccion_invalida"
		if payload.target_id != null:
			s.target_id = payload.target_id
		s.turn.counters = {"n_stage": 4}
		return ""
	if actor != s.turn.active_id or stage != 0:
		return "accion_ilegal"
	if kind == "entrar_combate":
		if not payload.is_empty() or s.turn.phase != "libre":
			return "accion_ilegal"
		s.turn.phase = "combate"
		return ""
	if kind == "atacar_aliado":
		return Combat.apply(s, actor, kind, payload)
	if kind != "resolver_combate" or s.turn.phase != "combate" or not c.is_empty():
		return "accion_ilegal"
	if not R.exact_keys(payload, ["damage"]) or not payload.damage is int:
		return "formato_invalido"
	var amount: int = payload.damage
	var p: Dictionary = Combat.player(s, actor)
	if amount < 0 or amount > p.turn_resources.ataque or (s.target_id == actor and amount not in [0, p.turn_resources.ataque]):
		return "accion_ilegal"
	var owner: String = s.target_id if s.target_id != null else opponent(s)
	if owner != actor and amount > 0 and not Combat.protectors(s, owner).is_empty():
		return "accion_ilegal"
	p.turn_resources.ataque -= amount
	s.turn.counters = {"n_stage": 0, "n_remaining": amount, "n_amount": 0, "n_recipient": index(s, owner), "n_aoe": 1 if owner == actor else 0, "n_cursor": 0, "n_holder": 0, "n_window": 0}
	return advance(s)

static func opponent(s: Dictionary) -> String:
	for id: String in Combat.alive(s):
		if id != s.turn.active_id:
			return id
	return ""

static func advance(s: Dictionary) -> String:
	var c: Dictionary = s.turn.counters
	while c.n_stage == 0:
		if c.n_remaining <= 0 or Combat.alive(s).size() <= 1:
			finish(s)
			return ""
		var recipient: String = id_at(s, c.n_recipient)
		var amount: int = c.n_remaining
		if c.n_aoe == 1:
			recipient = ""
			while c.n_cursor < s.player_order.size():
				c.n_cursor += 1
				var next: String = id_at(s, c.n_cursor)
				if next != s.turn.active_id and not Combat.player(s, next).eliminated:
					recipient = next
					break
			if recipient.is_empty():
				finish(s)
				return ""
			c.n_recipient = index(s, recipient)
			var defenders: Array[String] = Combat.protectors(s, recipient)
			if defenders.size() > 1:
				return "accion_ilegal"
			if not defenders.is_empty():
				var defender: String = defenders[0]
				var cost: int = Combat.defense(s.instances[defender].definition_id)
				if amount < cost:
					continue
				Combat.defeat(s, defender)
				amount -= cost
		if amount <= 0:
			continue
		if c.n_aoe == 0 and not Combat.protectors(s, recipient).is_empty():
			return "accion_ilegal"
		c.n_amount = amount
		if eligible(s):
			if s.authority.next_id == R.MAX_INT:
				return "estado_invalido"
			c.n_window = s.authority.next_id
			s.authority.next_id += 1
			c.n_stage = 1
			return ""
		deal(s, amount)
	return ""

static func deal(s: Dictionary, amount: int) -> void:
	var c: Dictionary = s.turn.counters
	var recipient: String = id_at(s, c.n_recipient)
	var p: Dictionary = Combat.player(s, recipient)
	var lost: int = mini(p.health, amount)
	Combat.damage(s, recipient, lost)
	c.n_stage = 0
	if c.n_aoe == 1:
		return
	c.n_remaining = amount - lost
	var alive: Array = Combat.alive(s)
	if not p.eliminated:
		if lost > 0 and s.target_id != null:
			c.n_holder = c.n_recipient
		c.n_remaining = 0
	elif alive.size() <= 2:
		s.target_id = null
		c.n_recipient = index(s, opponent(s))
	elif c.n_remaining > 0:
		# La elección se solicita al atacante después de resolver la reacción.
		c.n_stage = 2
	else:
		# Incluso sin reserva restante hay que reemplazar al portador eliminado.
		c.n_stage = 2

static func finish(s: Dictionary) -> void:
	var alive: Array = Combat.alive(s)
	if alive.size() <= 2:
		s.target_id = null
	if alive.size() == 1:
		s.lifecycle = "finalizada"
		s.turn.phase = "finalizada"
		s.turn.counters = {"n_stage": 4}
		s.outcome = {"winner_id": s.turn.active_id, "reason": "ultimo_superviviente", "mission_id": null, "turn_number": s.turn.number}
	elif s.turn.counters.n_holder > 0 and alive.size() >= 3:
		s.turn.counters.n_stage = 3
	else:
		s.turn.counters = {"n_stage": 4}
