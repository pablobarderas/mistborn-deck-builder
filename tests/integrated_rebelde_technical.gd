extends RefCounted
## REG-008/009/014–026/036–042/069–071. Escenarios dirigidos, no partidas naturales.
const Play = preload("res://scripts/game/integrated_rebelde_play.gd")
const F = preload("res://tests/integrated_rebelde_fixtures.gd")
const Previous = preload("res://scripts/game/integrated_trifulca_play.gd")
const OldF = preload("res://tests/integrated_trifulca_fixtures.gd")
const SEEDS: Dictionary = {2: 21290, 3: 2175, 4: 7543}
var checks: int = 0
var failures: int = 0
var serial: int = 0
var definitions: Dictionary = {}

# El checkpoint técnico se reproduce desde prepare_match y tiene identidad propia.
# No se intenta restaurar como partida normal un snapshot editado a posteriori.
class TechnicalPlay extends Play:
	var options: Dictionary = {}
	func _init(catalog: Dictionary, manifest: Dictionary) -> void:
		# La configuración viaja en el ID del catálogo técnico: el replay crea
		# otra instancia con exactamente los dos argumentos públicos del perfil.
		var flags: int = str(catalog.id_catalogo).trim_prefix("reb_technical_").to_int()
		options = {"combat": bool(flags & 1), "purchase": bool(flags & 2), "recycle": bool(flags & 4), "defenders": bool(flags & 8), "hides": flags >> 4}
		super(catalog, manifest)

	func _expected_identity() -> String:
		return REB_PROFILE + "_technical_" + Funding._canonical_content([super._expected_identity(), options]).sha256_text()

	static func relocate(state: Dictionary, id: String, owner: Variant, destination: String) -> void:
		for z: Dictionary in state.zones.values(): z.cards.erase(id)
		state.zones[(str(owner) + "_" if owner != null else "") + destination].cards.append(id)
		state.instances[id].owner_id = owner

	func prepare_match(match_id: String, seats: Array, first_player_id: String, seed: int) -> Dictionary:
		var result: Dictionary = super.prepare_match(match_id, seats, first_player_id, seed)
		if not result.ok: return result
		var s: Dictionary = get_authority_snapshot()
		s.turn.phase = "libre"
		s.players[0].training = 9
		s.players[0].burn_limit = 3
		s.players[0].turn_resources = {"recursos": 6, "ataque": 5, "mision": 0}
		var hides: int = 0
		var steel_ready: bool = false
		for id: String in s.instances:
			var definition: String = s.instances[id].definition_id
			if definition == REB_CARD:
				relocate(s, id, "p2" if options.get("combat", false) else "p1", "juego" if options.get("combat", false) else "mano")
				if options.get("combat", false): s.instances[id].state.ability_uses[REB_MARK] = s.turn.number
			elif definition in [LAN_CARD, ASE_CARD, TRI_CARD]: relocate(s, id, "p1", "mano")
			elif definition == HIDE_CARD:
				relocate(s, id, "p2" if hides < options.get("hides", 0) else null, "mano" if hides < options.get("hides", 0) else "eliminadas")
				hides += 1
			elif definition in ["mercado_05_f01_derecha", "mercado_02_f04_derecha"]:
				relocate(s, id, "p2", "juego" if options.get("defenders", false) else "descarte")
			elif not steel_ready and _content[definition].tipo == "entrenamiento" and "acero" in _content[definition].metales:
				relocate(s, id, "p1", "mano")
				steel_ready = true
		if options.get("combat", false): s.target_id = "p3" if seats.size() >= 3 else null
		while s.zones.mercado.cards.size() < 6: s.zones.mercado.cards.append(s.zones.mazo_mercado.cards.pop_back())
		if options.get("purchase", false):
			for id: String in s.instances:
				if s.instances[id].definition_id != REB_CARD: continue
				s.zones.mazo_mercado.cards.append(s.zones.mercado.cards.pop_back())
				relocate(s, id, null, "mercado")
		if options.get("recycle", false):
			s.zones.eliminadas.cards.append_array(s.zones.mazo_mercado.cards)
			s.zones.mazo_mercado.cards.clear()
		result = _state.try_load(s)
		if result.ok: _checkpoint = s.duplicate(true)
		return result

class Source extends Play.SnapshotSource:
	var entry: Dictionary
	func _init(value: Dictionary) -> void: entry = value.duplicate(true)
	func latest(_match_id: String, _profile_id: String) -> Dictionary: return entry.duplicate(true)

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("Rebelde técnica: " + label)

func action(e: Play, kind: String, payload: Dictionary = {}) -> Dictionary:
	serial += 1
	var s: Dictionary = e.get_authority_snapshot()
	return {"version_accion": 1, "match_id": s.match_id, "expected_revision": s.revision, "action_id": ("inicio_" if kind == Play.START_TURN_ACTION else ("limpieza_" if kind == Play.CLEANUP_ACTION else "reb_tecnica_")) + str(serial), "tipo": kind, "payload": payload}

func send(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var intent: Dictionary = action(e, kind, payload)
	var result: Dictionary = e.start_turn(actor, intent) if kind == Play.START_TURN_ACTION else (e.finish_cleanup(actor, intent) if kind == Play.CLEANUP_ACTION else e.submit(actor, intent))
	check(result.ok, "acción " + kind + " " + str(result))
	return intent

func reject(e: Play, actor: String, kind: String, payload: Dictionary = {}) -> Dictionary:
	var before: Dictionary = e.export_authority_entry()
	var result: Dictionary = e.submit(actor, action(e, kind, payload))
	check(not result.ok and e.export_authority_entry() == before, "rechazo atómico " + kind)
	return result

func setup(count: int = 2, options: Dictionary = {}) -> TechnicalPlay:
	var catalog: Dictionary = F.catalog()
	var flags: int = int(options.get("combat", false)) | (int(options.get("purchase", false)) << 1) | (int(options.get("recycle", false)) << 2) | (int(options.get("defenders", false)) << 3) | (int(options.get("hides", 0)) << 4)
	catalog.id_catalogo = "reb_technical_" + str(flags)
	var e: TechnicalPlay = TechnicalPlay.new(catalog, F.manifest())
	serial += 1
	var prepared: Dictionary = e.prepare_match("reb_technical_" + str(serial), F.seats(count), "p1", SEEDS[count])
	check(e.is_supported() and prepared.ok, "preparación técnica reproducible" + (": " + str(prepared) if not prepared.ok else ""))
	return e

func restored(e: TechnicalPlay) -> TechnicalPlay:
	var copy: TechnicalPlay = TechnicalPlay.new(e._catalog, F.manifest())
	var result: Dictionary = copy.restore_match(e.get_authority_snapshot().match_id, Source.new(e.export_authority_entry()))
	check(result.ok, "restauración técnica por replay" + (": " + str(result) if not result.ok else ""))
	check(copy.export_authority_entry() == e.export_authority_entry(), "restauración exacta de ventana/recibos/RNG")
	return copy if result.ok else e

func load_state(e: Play, state: Dictionary) -> void:
	var result: Dictionary = e._state.try_load(state)
	check(result.ok, "precondición dirigida válida" + (": " + str(result) if not result.ok else ""))

func card_id(e: Play, definition: String = Play.REB_CARD) -> String:
	var s: Dictionary = e.get_authority_snapshot()
	for id: String in s.instances:
		if s.instances[id].definition_id == definition: return id
	return ""

func token(e: Play, metal: String = "zinc") -> Dictionary:
	for item: Dictionary in e.get_authority_snapshot().players[0].metals:
		if item.metal == metal: return {"tipo": "ficha", "id": item.token_id}
	return {}

func fuel(e: Play, metal: String) -> Dictionary:
	var s: Dictionary = e.get_authority_snapshot()
	for id: String in s.instances:
		var definition: Dictionary = definitions[s.instances[id].definition_id]
		if definition.tipo == "entrenamiento" and metal in definition.metales and not s.instances[id].state.flags.get("e2_metal_" + metal, false):
			TechnicalPlay.relocate(s, id, "p1", "mano")
			load_state(e, s)
			return {"tipo": "carta", "id": id}
	return {}

func enter(e: Play) -> void:
	send(e, "p1", "jugar_aliado", {"instance_id": card_id(e)})

func burn(e: Play, origin: Dictionary, metal: String = "zinc") -> void:
	send(e, "p1", "quemar_metal", {"metal": metal, "origen": origin})

func activate(e: Play) -> Dictionary:
	return send(e, "p1", "activar_aliado", {"instance_id": card_id(e)})

func test_sources() -> void:
	for kind: String in ["ficha", "carta", "fulgurar", "atium"]:
		for first: bool in [true, false]:
			var e: Play = setup()
			var id: String = card_id(e)
			var origin: Dictionary = token(e)
			if kind == "carta": origin = fuel(e, "zinc")
			elif kind == "fulgurar": origin.tipo = "fulgurar"
			elif kind == "atium":
				var s: Dictionary = e.get_authority_snapshot()
				s.players[0].metals.append({"token_id": "reb_atium", "metal": "atium", "used_this_turn": false, "exhausted": false})
				s.players[0].persistent.atium += 1
				load_state(e, s)
				origin = {"tipo": "ficha", "id": "reb_atium"}
			if first: enter(e)
			burn(e, origin)
			if not first: enter(e)
			var before: Dictionary = e.get_authority_snapshot()
			check(before.players[0].turn_resources.ataque == 5 and not before.instances[id].state.ability_uses.has(Play.REB_MARK), "entrada/quema no activan automáticamente " + kind)
			var intent: Dictionary = activate(e)
			var s: Dictionary = e.get_authority_snapshot()
			check(s.players[0].turn_resources.ataque == 7 and s.players[0].burned.zinc == 1 and s.players[0].turn_resources.recursos == 6, "+2 sin pago adicional " + kind)
			check(s.instances[id].state.ability_uses[Play.REB_MARK] == s.turn.number, "marca ordinaria de instancia")
			check(e.submit("p1", intent).ok and e.get_authority_snapshot() == s, "reenvío activación idempotente")
			reject(e, "p1", "activar_aliado", {"instance_id": id})
			burn(e, fuel(e, "zinc"))
			reject(e, "p1", "activar_aliado", {"instance_id": id})
			if kind == "atium": check(e.get_authority_snapshot().players[0].burned.atium == 1, "Atium conserva ambas observaciones")
	var e: Play = setup()
	enter(e)
	for metal: String in ["laton", "peltre", "estano"]:
		burn(e, token(e, metal), metal)
		reject(e, "p1", "activar_aliado", {"instance_id": card_id(e)})
	check(not e.get_authority_snapshot().players[0].burned.has("zinc"), "pareja y metales de Trifulca no son cinc")
	var baseline: Dictionary = e.get_authority_snapshot()
	for metal: String in ["peltre", "estano"]:
		load_state(e, baseline)
		burn(e, {"tipo": "carta", "id": card_id(e, Play.TRI_CARD), "aplicar_savant": false}, metal)
		reject(e, "p1", "activar_aliado", {"instance_id": card_id(e)})
		check(e.get_authority_snapshot().players[0].burned.get(metal, 0) == baseline.players[0].burned.get(metal, 0) + 1 and not e.get_authority_snapshot().players[0].burned.has("zinc"), "Trifulca como metal no acredita cinc: " + metal)
	e = setup()
	enter(e)
	var origin: Dictionary = token(e)
	origin.tipo = "fulgurar"
	burn(e, origin)
	var n: int = e.get_authority_snapshot().players[0].burned.zinc
	send(e, "p1", "refrescar_metal", {"instance_id": fuel(e, "zinc").id, "token_id": origin.id})
	check(e.get_authority_snapshot().players[0].burned.zinc == n and e.get_authority_snapshot().players[0].turn_resources.ataque == 5, "refresco no observa ni activa")
	origin.tipo = "ficha"
	reject(e, "p1", "quemar_metal", {"metal": "zinc", "origen": origin})
	activate(e)

func test_guards() -> void:
	var e: Play = setup()
	var id: String = card_id(e)
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	reject(e, "p2", "jugar_aliado", {"instance_id": id})
	reject(e, "p1", "quemar_metal", {"metal": "zinc", "origen": {"tipo": "carta", "id": id}})
	reject(e, "p1", "refrescar_metal", {"instance_id": id, "token_id": token(e).id})
	enter(e)
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	var refresh: Dictionary = e.get_authority_snapshot()
	for item: Dictionary in refresh.players[0].metals:
		if item.metal == "zinc": item.exhausted = true
	load_state(e, refresh)
	send(e, "p1", "refrescar_metal", {"instance_id": fuel(e, "zinc").id, "token_id": token(e).id})
	check(e.get_authority_snapshot().players[0].burned.is_empty(), "refrescar cinc de otro turno no constituye quema")
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	burn(e, token(e))
	for invalid: Variant in [null, 3, [], {}, "inexistente"]:
		reject(e, "p1", "activar_aliado", {"instance_id": invalid})
	for payload: Dictionary in [{"instance_id": id, "origen": token(e)}, {"instance_id": id, "cantidad": 99}, {"instance_id": id, "owner_id": "p1"}, {"instance_id": id, "fuente": "zinc"}]:
		reject(e, "p1", "activar_aliado", payload)
	reject(e, "p2", "activar_aliado", {"instance_id": id})
	var stale: Dictionary = action(e, "activar_aliado", {"instance_id": id})
	stale.expected_revision -= 1
	var before: Dictionary = e.export_authority_entry()
	check(not e.submit("p1", stale).ok and e.export_authority_entry() == before, "revisión obsoleta atómica")
	var s: Dictionary = e.get_authority_snapshot()
	s.players[0].turn_resources.ataque = Play.Registry.MAX_INT - 1
	load_state(e, s)
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	s.players[0].turn_resources.ataque = Play.Registry.MAX_INT - 2
	s.turn.phase = "combate"
	load_state(e, s)
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	s.turn.phase = "libre"
	TechnicalPlay.relocate(s, id, "p2", "juego")
	load_state(e, s)
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	TechnicalPlay.relocate(s, id, "p1", "juego")
	load_state(e, s)
	activate(e)
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == Play.Registry.MAX_INT, "tope exacto admite dos")
	e = setup()
	s = e.get_authority_snapshot()
	s.players[0].training = 2
	s.players[0].burn_limit = 1
	load_state(e, s)
	enter(e)
	burn(e, token(e, "cobre"), "cobre")
	reject(e, "p1", "quemar_metal", {"metal": "zinc", "origen": token(e)})
	reject(e, "p1", "activar_aliado", {"instance_id": card_id(e)})
	# Mismo rechazo para mano ajena y existencia desconocida.
	s = e.get_authority_snapshot()
	TechnicalPlay.relocate(s, card_id(e), "p2", "mano")
	load_state(e, s)
	for injected: bool in [false, true]:
		var codes: Array[String] = []
		for hidden: String in [card_id(e), s.zones.p2_mano.cards[0], "inexistente"]:
			var probe: Dictionary = {"instance_id": hidden}
			if injected: probe["cantidad"] = 2
			codes.append(reject(e, "p1", "activar_aliado", probe).codigo)
		check(codes[0] == codes[1] and codes[1] == codes[2], "errores no revelan mano ajena; cantidad inyectada=" + str(injected))
	var public_view: String = JSON.stringify(e.get_view("p1"))
	for hidden: String in s.zones.p2_mano.cards:
		check(not public_view.contains(JSON.stringify(hidden)), "proyección oculta mano ajena")

func test_purchase() -> void:
	for level: bool in [false, true]:
		for recycle: bool in [false, true]:
			var e: TechnicalPlay = setup(2, {"purchase": true, "recycle": recycle})
			var id: String = card_id(e)
			var before: Dictionary = e.get_authority_snapshot()
			var expected_pool: Array = before.zones.mazo_mercado.cards.duplicate()
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = before.authority.rng_seed
			rng.state = before.authority.rng_state
			if recycle:
				expected_pool = before.zones.eliminadas.cards.duplicate()
				if level: expected_pool.append(id)
				Play.Cycle.new({}, "")._shuffle(expected_pool, rng)
			var expected_visible: String = expected_pool.pop_back()
			var intent: Dictionary = send(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": level})
			var s: Dictionary = e.get_authority_snapshot()
			check(s.players[0].turn_resources == {"recursos": 3, "ataque": 7 if level else 5, "mision": 0} and s.players[0].burned.is_empty(), "compra paga tres y primaria gratis solo II")
			check(s.resolution == null and id not in s.zones.p1_juego.cards and not s.instances[id].state.ability_uses.has(Play.REB_MARK), "sin entrada, reacción ni marca ordinaria por compra")
			check(s.players[0].ability_uses.has("e2_nivel_2") == level, "solo consume uso común si II")
			check((id in s.zones.p1_descarte.cards) == (not level), "compra normal adquiere en descarte")
			check(s.zones.mercado.cards.size() == 6 and s.zones.mercado.cards.back() == expected_visible and s.zones.mazo_mercado.cards == expected_pool and s.authority.rng_state == rng.state, "orden de reposición y RNG exactos")
			if level and not recycle: check(id in s.zones.eliminadas.cards, "nivel II elimina adquirida")
			if level and recycle: check(s.instances[id].owner_id == null and s.instances[id].state == {"ability_uses": {}, "flags": {}}, "reciclado reinicia propiedad y marcas")
			e = restored(e)
			var entry: Dictionary = e.export_authority_entry()
			check(e.submit("p1", intent).ok and e.export_authority_entry() == entry, "compra restaurada idempotente")
	var e: Play = setup(2, {"purchase": true})
	var id: String = card_id(e)
	for payload: Dictionary in [{"instance_id": id}, {"instance_id": id, "nivel_ii": null}, {"instance_id": id, "nivel_ii": 1}, {"instance_id": id, "nivel_ii": true, "ganancia": 2}]: reject(e, "p1", "comprar_carta", payload)
	reject(e, "p2", "comprar_carta", {"instance_id": id, "nivel_ii": false})
	var s: Dictionary = e.get_authority_snapshot()
	for guard: String in ["saldo", "nivel", "usado", "desbordamiento", "fase"]:
		var invalid: Dictionary = s.duplicate(true)
		if guard == "saldo": invalid.players[0].turn_resources.recursos = 2
		elif guard == "nivel":
			invalid.players[0].training = 2
			invalid.players[0].burn_limit = 1
		elif guard == "usado": invalid.players[0].ability_uses["e2_nivel_2"] = 1
		elif guard == "desbordamiento": invalid.players[0].turn_resources.ataque = Play.Registry.MAX_INT - 1
		else: invalid.turn.phase = "combate"
		load_state(e, invalid)
		reject(e, "p1", "comprar_carta", {"instance_id": id, "nivel_ii": true})

func attack_payload(e: Play, kind: String) -> Dictionary:
	if kind == "ordinary": return {"instance_id": card_id(e)}
	return {"instance_id": card_id(e, Play.ASE_CARD if kind == "asesinar" else Play.LAN_CARD), "ally_id": card_id(e), "origen": fuel(e, "acero")} if kind == "asesinar" else {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": card_id(e)}

func test_combat_path(count: int, kind: String, reaction: String) -> void:
	var e: TechnicalPlay = setup(count, {"combat": true, "hides": 0 if reaction == "none" else 1})
	var id: String = card_id(e)
	var route: String = "atacar_aliado"
	var payload: Dictionary = {"instance_id": id}
	if kind == "ordinary": send(e, "p1", "entrar_combate")
	elif kind == "asesinar":
		send(e, "p1", "jugar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "aplicar": true, "origen": token(e, "acero"), "market_id": null})
		var steel: Dictionary = fuel(e, "acero")
		payload = {"instance_id": card_id(e, Play.ASE_CARD), "ally_id": id, "origen": steel}
		route = "activar_asesinar"
	else:
		send(e, "p1", "jugar_aliado", {"instance_id": card_id(e, Play.LAN_CARD)})
		burn(e, token(e, "acero"), "acero")
		var steel: Dictionary = fuel(e, "acero")
		burn(e, steel, "acero")
		send(e, "p1", "activar_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD)})
		payload = {"instance_id": card_id(e, Play.LAN_CARD), "ally_id": id}
		route = "adicional_lanzamonedas"
	var before: Dictionary = e.get_authority_snapshot()
	var marks: Dictionary = before.instances[id].state.duplicate(true)
	var intent: Dictionary = send(e, "p1", route, payload)
	var reserved: Dictionary = e.get_authority_snapshot()
	check(reserved.players[0].turn_resources.ataque == before.players[0].turn_resources.ataque - (2 if kind == "ordinary" else 0), "reserva Defensa solo en ataque ordinario " + kind)
	if reaction != "none":
		check(reserved.resolution != null and id in reserved.zones.p2_juego.cards, "ventana antes de derrota " + kind)
		e = restored(e)
		var pending: Dictionary = e.export_authority_entry()
		check(e.submit("p1", intent).ok and e.export_authority_entry() == pending, "reenvío no repaga en ventana " + kind)
		var r: Dictionary = e.get_authority_snapshot().resolution
		var hide: String = ""
		for candidate: String in reserved.zones.p2_mano.cards:
			if reserved.instances[candidate].definition_id == Play.HIDE_CARD: hide = candidate
		reject(e, "p1", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [hide]})
		reject(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": ["inexistente"]})
		reject(e, "p1", "activar_aliado", {"instance_id": id})
		check(not JSON.stringify(e.get_view("p1")).contains(JSON.stringify(hide)), "opción de reacción privada " + kind)
		var reply: Dictionary = send(e, "p2", "responder", {"resolution_id": r.resolution_id, "step_id": "react", "options": [hide if reaction == "use" else "pasar"]})
		if reaction == "use": check(hide in e.get_authority_snapshot().zones.p2_descarte.cards, "Esconderse usado al descarte")
		e = restored(e)
		var closed: Dictionary = e.export_authority_entry()
		check(e.submit("p2", reply).ok and e.export_authority_entry() == closed, "respuesta restaurada idempotente " + kind)
	var s: Dictionary = e.get_authority_snapshot()
	check(s.resolution == null and (id in s.zones.p2_juego.cards) == (reaction == "use") and (id in s.zones.p2_descarte.cards) == (reaction != "use"), "derrota/salvación " + kind)
	check(s.players[0].turn_resources.ataque == reserved.players[0].turn_resources.ataque and s.target_id == before.target_id, "pagos conservados y Target intacto " + kind)
	if reaction == "use":
		check(s.instances[id].state == marks, "salvar conserva marcas de Rebelde")
		if kind == "ordinary":
			send(e, "p1", route, payload)
			check(id in e.get_authority_snapshot().zones.p2_descarte.cards and e.get_authority_snapshot().players[0].turn_resources.ataque == before.players[0].turn_resources.ataque - 4, "segundo ataque paga de nuevo")
		else: reject(e, "p1", route, payload)

func test_defenders() -> void:
	for kind: String in ["ordinary", "asesinar", "lanzamonedas"]:
		var e: Play = setup(3, {"combat": true, "defenders": true})
		var route: String = "atacar_aliado"
		var payload: Dictionary = {"instance_id": card_id(e)}
		if kind == "ordinary": send(e, "p1", "entrar_combate")
		elif kind == "asesinar":
			send(e, "p1", "jugar_asesinar", {"instance_id": card_id(e, Play.ASE_CARD), "aplicar": true, "origen": token(e, "acero"), "market_id": null})
			payload = attack_payload(e, kind)
			route = "activar_asesinar"
		else:
			send(e, "p1", "jugar_aliado", {"instance_id": card_id(e, Play.LAN_CARD)})
			burn(e, token(e, "acero"), "acero")
			burn(e, fuel(e, "acero"), "acero")
			send(e, "p1", "activar_lanzamonedas", {"instance_id": card_id(e, Play.LAN_CARD)})
			payload = attack_payload(e, kind)
			route = "adicional_lanzamonedas"
		for defender: String in ["mercado_05_f01_derecha", "mercado_02_f04_derecha"]:
			reject(e, "p1", route, payload)
			var s: Dictionary = e.get_authority_snapshot()
			TechnicalPlay.relocate(s, card_id(e, defender), "p2", "descarte")
			load_state(e, s)
		if kind == "ordinary":
			var s: Dictionary = e.get_authority_snapshot()
			s.players[0].turn_resources.ataque = 1
			load_state(e, s)
			reject(e, "p1", route, payload)
			s.players[0].turn_resources.ataque = 2
			load_state(e, s)
		send(e, "p1", route, payload)
		check(card_id(e) in e.get_authority_snapshot().zones.p2_descarte.cards, "sin Defensor derrota legal con Target ajeno " + kind)
		if kind == "ordinary":
			var s: Dictionary = e.get_authority_snapshot()
			TechnicalPlay.relocate(s, card_id(e), "p2", "juego")
			TechnicalPlay.relocate(s, card_id(e, Play.LAN_CARD), "p2", "juego")
			s.players[0].turn_resources.ataque = 3
			s.target_id = "p2"
			load_state(e, s)
			send(e, "p1", "atacar_aliado", {"instance_id": card_id(e, Play.LAN_CARD)})
			check(card_id(e) in e.get_authority_snapshot().zones.p2_juego.cards, "Rebelde no protege al otro aliado")
			s = e.get_authority_snapshot()
			s.players[0].turn_resources.ataque = 1
			load_state(e, s)
			send(e, "p1", "resolver_combate", {"damage": 1, "target_order": [], "pass_target_id": null})
			check(e.get_authority_snapshot().players[1].health == s.players[1].health - 1, "Rebelde no protege a su titular")

func test_identity() -> void:
	var m: Dictionary = F.manifest()
	check(m.market_cards.size() == 82 and m.market_cards.count("e2_mision") == 12 and m.market_cards.count(Play.REB_CARD) == 1, "manifiesto 70 ficticias +12 cotejadas")
	for field: String in ["descriptor", "id", "revision", "fuente", "adicional", "faltante"]:
		var c: Dictionary = F.catalog()
		if field == "adicional": c.cartas.append(JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json")).cartas[0])
		else:
			for definition: Dictionary in c.cartas:
				if definition.id != Play.REB_CARD: continue
				if field == "descriptor": definition.rasgos.escudos = 3
				elif field == "id": definition.id = "rebelde_alterada"
				elif field == "revision": definition.revision.estado = "borrador"
				elif field == "faltante": c.cartas.erase(definition)
			if field == "fuente":
				var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json"))
				for source: Dictionary in c.fuentes:
					if source.id == document.fuentes[0].id: source.sha256 = "a".repeat(64)
		check(not Play.new(c, F.manifest()).is_supported(), "cierre de catálogo " + field)
	m.market_cards[m.market_cards.find(Play.REB_CARD)] = "e2_mision"
	check(not Play.new(F.catalog(), m).is_supported(), "cantidad alterada rechazada")
	check(not Previous.new(F.catalog(), F.manifest()).is_supported() and not Play.new(OldF.catalog(), OldF.manifest()).is_supported(), "perfiles cerrados a sus propios manifiestos")
	check(JSON.parse_string(FileAccess.get_file_as_string("res://data/rebelde.json")).cartas[0].revision.estado == "borrador", "promoción exclusiva en memoria")
	var e: Play = Play.new(F.catalog(), F.manifest())
	check(e.prepare_match("reb_identity", F.seats(2), "p1", SEEDS[2]).ok, "preparación ordinaria para cierre")
	var old: Previous = Previous.new(OldF.catalog(), OldF.manifest())
	check(not old.restore_match("reb_identity", Source.new(e.export_authority_entry())).ok, "perfil anterior rechaza Rebelde")
	check(old.prepare_match("old_reb_identity", F.seats(2), "p1", SEEDS[2]).ok, "perfil anterior intacto")
	var fresh: Play = Play.new(F.catalog(), F.manifest())
	check(not fresh.restore_match("old_reb_identity", Source.new(old.export_authority_entry())).ok and fresh.get_authority_snapshot().is_empty(), "Rebelde rechaza estado anterior")
	var corrupt: Dictionary = e.export_authority_entry()
	corrupt.snapshot.zones.mercado.cards.reverse()
	check(not fresh.restore_match("reb_identity", Source.new(corrupt)).ok and fresh.get_authority_snapshot().is_empty(), "restauración rechaza snapshot manipulado")
	var isolated: Dictionary = e.get_authority_snapshot()
	isolated.catalog_id = preload("res://scripts/game/rebelde_rules.gd").PROFILE
	check(not e._state.try_load(isolated).ok, "identidad aislada no entra al estado integrado")

func finish_turn(e: Play) -> void:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	send(e, owner, "entrar_combate")
	send(e, owner, "resolver_combate", {"damage": 0, "target_order": [], "pass_target_id": null})
	if e.get_view(owner).combat.awaiting_target: send(e, owner, "pasar_target", {"target_id": null})
	send(e, owner, "entrar_limpieza")
	send(e, owner, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})

func test_turns() -> void:
	var e: TechnicalPlay = setup()
	enter(e)
	burn(e, token(e))
	activate(e)
	var id: String = card_id(e)
	finish_turn(e)
	check(id in e.get_authority_snapshot().zones.p1_juego.cards, "Rebelde persiste en limpieza")
	var s: Dictionary = e.get_authority_snapshot()
	send(e, "p2", Play.START_TURN_ACTION, {"turn_number": s.turn.number})
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	finish_turn(e)
	s = e.get_authority_snapshot()
	send(e, "p1", Play.START_TURN_ACTION, {"turn_number": s.turn.number})
	check(id in e.get_authority_snapshot().zones.p1_juego.cards and e.get_authority_snapshot().players[0].burned.is_empty(), "nuevo turno sin quemas heredadas")
	reject(e, "p1", "activar_aliado", {"instance_id": id})
	burn(e, token(e))
	activate(e)
	check(e.get_authority_snapshot().players[0].turn_resources.ataque == 2, "uso renovado requiere nueva quema propia")
	e = restored(e)
	check(id in e.get_authority_snapshot().zones.p1_juego.cards, "permanencia y marcas restauradas entre turnos")

func run() -> void:
	for definition: Dictionary in F.catalog().cartas: definitions[definition.id] = definition
	test_sources()
	test_guards()
	test_purchase()
	test_defenders()
	test_turns()
	for kind: String in ["ordinary", "asesinar", "lanzamonedas"]:
		for reaction: String in ["none", "pass", "use"]: test_combat_path(2, kind, reaction)
	# Tamaños adicionales contrastan Target tercero y el mismo binding privado.
	for count: int in [3, 4]: test_combat_path(count, "ordinary", "use")
	test_identity()
