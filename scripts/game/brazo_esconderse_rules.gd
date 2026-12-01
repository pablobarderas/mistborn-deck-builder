extends RefCounted
## Solo ataques explícitos: el coste se paga antes de ofrecer la reacción.
const Combat = preload("res://scripts/game/brazo_peltre_combat.gd")
const R = preload("res://scripts/game/sequence_registry.gd")

static func window_id(s: Dictionary) -> String:
	return "brazo_esconderse_window_%d" % s.turn.counters.get("be_window", 0)

static func pending_ally(s: Dictionary) -> String:
	var position: int = s.turn.counters.get("be_ally", 0) - 1
	var ids: Array = s.instances.keys()
	return ids[position] if position >= 0 and position < ids.size() else ""

static func eligible(s: Dictionary) -> bool:
	var owner: String = s.instances.esconderse.owner_id
	return owner != s.turn.active_id and not Combat.player(s, owner).eliminated and "esconderse" in s.zones[owner + "_mano"].cards

static func apply(s: Dictionary, actor: String, kind: String, payload: Dictionary) -> String:
	if s.lifecycle != "en_curso" or Combat.player(s, actor).eliminated:
		return "accion_ilegal"
	if not s.turn.counters.is_empty():
		if kind != "reaccionar_esconderse" or actor != s.instances.esconderse.owner_id or not eligible(s):
			return "accion_ilegal"
		if not R.exact_keys(payload, ["window_id", "ally_id", "instance_id", "use"]) or not payload.window_id is String or not payload.ally_id is String or not payload.instance_id is String or not payload.use is bool:
			return "formato_invalido"
		if payload.window_id != window_id(s) or payload.ally_id != pending_ally(s) or payload.instance_id != "esconderse":
			return "eleccion_invalida"
		if payload.use:
			s.zones[actor + "_mano"].cards.erase("esconderse")
			s.zones[actor + "_descarte"].cards.append("esconderse")
		else:
			Combat.defeat(s, pending_ally(s))
		s.turn.counters = {}
		return ""
	if actor != s.turn.active_id:
		return "accion_ilegal"
	if kind == "entrar_combate":
		if not payload.is_empty() or s.turn.phase != "libre":
			return "accion_ilegal"
		s.turn.phase = "combate"
		return ""
	if kind != "atacar_aliado":
		return "accion_no_soportada"
	# El servicio compartido valida fase, objetivo protegido, Defensa y pago completo.
	# Se difiere únicamente su traslado; un rechazo de cualquier paso revierte el candidato.
	var before: Dictionary = s.duplicate(true)
	var error: String = Combat.apply(s, actor, kind, payload)
	if not error.is_empty():
		return error
	var id: String = payload.instance_id
	if not eligible(s):
		return ""
	if s.authority.next_id == R.MAX_INT:
		return "estado_invalido"
	var owner: String = s.instances[id].owner_id
	s.zones[owner + "_juego"].cards = before.zones[owner + "_juego"].cards.duplicate()
	s.zones[owner + "_descarte"].cards = before.zones[owner + "_descarte"].cards.duplicate()
	s.turn.counters = {"be_window": s.authority.next_id, "be_ally": s.instances.keys().find(id) + 1}
	s.authority.next_id += 1
	return ""
