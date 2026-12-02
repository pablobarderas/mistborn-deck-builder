extends "res://tests/integrated_combat_test.gd"
## Recorridos naturales y casos técnicos separados de Sobrevivir integrado.
const Survive = preload("res://scripts/game/integrated_survive_play.gd")
const SF = preload("res://tests/integrated_survive_fixtures.gd")
const SURVIVE_SEEDS: Dictionary = {2: 21290, 3: 2175, 4: 7543}
var paid: bool = false
var observed: bool = false
var allow_allies: bool = false
var paid_instance: String = ""
var paid_turn: int = 0
var cycled: bool = false

func fresh(count: int = 2) -> Play:
	var e: Play = Survive.new(SF.catalog(), SF.manifest())
	check(e.is_supported() and e.prepare_match("survive_%d_%d" % [count, serial], SF.seats(count), "p1", SURVIVE_SEEDS[count]).ok, "Perfil Sobrevivir preparado")
	return e

func restore(e: Play) -> Play:
	var copy: Play = Survive.new(SF.catalog(), SF.manifest())
	check(copy.restore_match(e.get_authority_snapshot().match_id, Source.new(e.export_authority_entry())).ok, "Sobrevivir restauración reproducida")
	check(copy.export_authority_entry() == e.export_authority_entry(), "Sobrevivir restauración exacta")
	for seat: String in e.get_authority_snapshot().player_order:
		check(copy.get_view(seat) == e.get_view(seat), "Proyección conservada al restaurar " + seat)
	return copy

func origin(s: Dictionary, owner: String, metal: String, excluded: String = "") -> Dictionary:
	var player: Dictionary = Funding._funding_player(s, owner)
	var used: int = 0
	for token: Dictionary in player.metals:
		used += 1 if token.used_this_turn and not player.ability_uses.has("e2_flare_" + token.token_id) else 0
	for token: Dictionary in player.metals:
		if not token.used_this_turn and not token.exhausted and token.metal in [metal, "atium"] and used < player.burn_limit:
			return {"tipo": "ficha", "id": token.token_id}
	for id: String in Play.zone(s, "mano", owner).cards:
		if id != excluded and s.instances[id].definition_id != SF.CARD and definition(s.instances[id].definition_id).get("tipo") in ["accion", "entrenamiento"] and metal in definition(s.instances[id].definition_id).get("metales", []):
			return {"tipo": "carta", "id": id}
	return {}

func play_hand(e: Play) -> void:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	var hand: Array = Play.zone(s, "mano", owner).cards.duplicate()
	for id: String in hand:
		if s.instances[id].definition_id == "financiacion":
			send(e, Funding.ACTION_ID, {"instance_id": id, "aplicar": true})
	if allow_allies and owner == "p1":
		for id: String in hand:
			if s.instances[id].definition_id in Survive.ALLIES and id in Play.zone(e.get_authority_snapshot(), "mano", owner).cards:
				send(e, "jugar_aliado", {"instance_id": id})
		s = e.get_authority_snapshot()
		var defender: String = ""
		for id: String in Play.zone(s, "juego", owner).cards:
			if s.instances[id].definition_id in Survive.ALLIES:
				defender = id
		for id: String in hand:
			if paid or defender.is_empty() or s.instances[id].definition_id != SF.CARD or id not in Play.zone(e.get_authority_snapshot(), "mano", owner).cards:
				continue
			var first: Dictionary = origin(e.get_authority_snapshot(), owner, "peltre", id)
			if first.is_empty():
				continue
			var simulated: Dictionary = e.get_authority_snapshot()
			if not e._burn(simulated, owner, "peltre", first).is_empty() or origin(simulated, owner, "peltre", id).is_empty():
				continue
			send(e, "jugar_sobrevivir", {"instance_id": id, "aplicar": true, "origen": first})
			check(Funding._funding_player(e.get_authority_snapshot(), owner).health == 33, "Ruta natural 30 a 33")
			var private_view: Dictionary = e.get_view("p1")
			var peer_view: Dictionary = e.get_view("p2")
			check(private_view.zones.p1_mano.has("cards") and not peer_view.zones.p1_mano.has("cards") and peer_view.zones.p1_juego.has("cards"), "Mano privada y carta jugada pública")
			restore(e)
			reject(e, "activar_sobrevivir", {"instance_id": id, "origen": first})
			send(e, "activar_aliado", {"instance_id": defender})
			observed = true
			var second: Dictionary = origin(e.get_authority_snapshot(), owner, "peltre", id)
			check(not second.is_empty(), "Segundo pago natural disponible")
			if second.is_empty():
				return
			send(e, "activar_sobrevivir", {"instance_id": id, "origen": second})
			check(Funding._funding_player(e.get_authority_snapshot(), owner).health == 37, "Ruta natural 33 a 37")
			var copy: Play = restore(e)
			var command: Dictionary = copy.export_authority_entry().commands.back()
			var before: Dictionary = copy.export_authority_entry()
			check(copy.submit(command.actor, command.intent).ok and copy.export_authority_entry() == before, "Reenvío restaurado no duplica curación")
			reject(e, "activar_sobrevivir", {"instance_id": id, "origen": second})
			paid = true
			paid_instance = id
			paid_turn = e.get_authority_snapshot().turn.number
	if paid and not cycled and owner == "p1" and paid_instance in Play.zone(e.get_authority_snapshot(), "mano", owner).cards and e.get_authority_snapshot().turn.number > paid_turn:
		var first: Dictionary = origin(e.get_authority_snapshot(), owner, "peltre", paid_instance)
		var simulated: Dictionary = e.get_authority_snapshot()
		if not first.is_empty() and e._burn(simulated, owner, "peltre", first).is_empty() and not origin(simulated, owner, "peltre", paid_instance).is_empty():
			pay(e, paid_instance, first)
			var second: Dictionary = origin(e.get_authority_snapshot(), owner, "peltre", paid_instance)
			if not second.is_empty():
				send(e, "activar_sobrevivir", {"instance_id": paid_instance, "origen": second})
				cycled = true
				check(true, "Misma copia admite primaria y adicional en otro ciclo")
	for id: String in hand:
		s = e.get_authority_snapshot()
		if id not in Play.zone(s, "mano", owner).cards:
			continue
		var card: Dictionary = definition(s.instances[id].definition_id)
		if card.get("tipo") not in ["accion", "entrenamiento"] or card.id == SF.CARD:
			continue
		var metal: String = card.habilidades[0].condicion.metales[0]
		var source: Dictionary = origin(s, owner, metal, id)
		if not source.is_empty():
			send(e, "jugar_accion" if card.tipo == "accion" else Play.PLAY, {"instance_id": id, "aplicar": true, "metal": metal, "origen": source})

func buy_target(e: Play, preferred: String) -> bool:
	var s: Dictionary = e.get_authority_snapshot()
	var owner: String = s.turn.active_id
	for id: String in s.zones.mercado.cards:
		if s.instances[id].definition_id == preferred and Funding._funding_player(s, owner).turn_resources.recursos >= definition(preferred).coste_compra:
			send(e, "comprar_carta", {"instance_id": id, "nivel_ii": false})
			return true
	return false

func natural(count: int) -> void:
	paid = false
	observed = false
	allow_allies = false
	paid_instance = ""
	paid_turn = 0
	cycled = false
	var e: Play = fresh(count)
	if e.get_authority_snapshot().is_empty():
		return
	var bought: Dictionary = {SF.CARD: false, SF.Base.Soldado: false}
	for turn: int in 220:
		if failures > 0 or paid:
			break
		var s: Dictionary = e.get_authority_snapshot()
		send(e, Play.START_TURN_ACTION, {"turn_number": s.turn.number})
		s = e.get_authority_snapshot()
		allow_allies = Funding._funding_player(s, "p1").health == 30
		play_hand(e)
		s = e.get_authority_snapshot()
		var owner: String = s.turn.active_id
		if owner == "p1":
			if not bought[SF.CARD]:
				bought[SF.CARD] = buy_target(e, SF.CARD)
			elif not bought[SF.Base.Soldado]:
				bought[SF.Base.Soldado] = buy_target(e, SF.Base.Soldado)
		else:
			# Las plazas rivales no adquieren accidentalmente los IDs del recorrido.
			for id: String in s.zones.mercado.cards:
				if s.instances[id].definition_id == "e2_combate" and Funding._funding_player(s, owner).turn_resources.recursos >= 2:
					send(e, "comprar_carta", {"instance_id": id, "nivel_ii": false})
					break
		send(e, "entrar_combate")
		s = e.get_authority_snapshot()
		var attack: int = Funding._funding_player(s, owner).turn_resources.ataque
		var damage: int = 0
		if count > 2 and s.target_id != "p1" and s.target_id != owner and attack > 0:
			damage = 1
		elif owner != "p1" and (s.target_id == "p1" or count == 2):
			damage = mini(attack, maxi(0, Funding._funding_player(s, "p1").health - 30))
		send(e, "resolver_combate", {"damage": damage, "target_order": [], "pass_target_id": null})
		s = e.get_authority_snapshot()
		if e.get_view(s.turn.active_id).combat.awaiting_target:
			send(e, "pasar_target", {"target_id": "p1" if s.turn.active_id != "p1" else null})
		send(e, "entrar_limpieza")
		send(e, Play.CLEANUP_ACTION, {"turn_number": e.get_authority_snapshot().turn.number})
	check(paid and observed and bought[SF.CARD] and bought[SF.Base.Soldado], "Compra/ciclo/pagos/Defensor naturales %dp" % count)
	if not paid:
		return
	e = restore(e)
	for card: Dictionary in e.get_authority_snapshot().instances.values():
		if card.definition_id == SF.CARD and card.owner_id == "p1":
			check(card.state.ability_uses.is_empty(), "Limpieza quita oportunidad adicional")
	allow_allies = false
	e = play_to_final(e)
	check(cycled, "Segundo ciclo de la misma copia en partida natural %dp" % count)
	check(e.get_authority_snapshot().lifecycle == "finalizada" and e.get_authority_snapshot().outcome.reason == "ultimo_superviviente", "Victoria en misma autoridad %dp" % count)
	if e.get_authority_snapshot().lifecycle == "finalizada":
		restore(e)
		reject(e, "jugar_sobrevivir", {})

func move(s: Dictionary, id: String, owner: String, destination: String) -> void:
	for z: Dictionary in s.zones.values():
		z.cards.erase(id)
	s.zones[owner + "_" + destination].cards.append(id)
	s.instances[id].owner_id = owner
	while s.zones.mercado.cards.size() < 6:
		s.zones.mercado.cards.append(s.zones.mazo_mercado.cards.pop_back())

func technical(health: int = 30, copies: int = 1) -> Play:
	var e: Play = fresh()
	send(e, Play.START_TURN_ACTION, {"turn_number": 1})
	var s: Dictionary = e.get_authority_snapshot()
	var found: int = 0
	for id: String in s.instances:
		if s.instances[id].definition_id == SF.CARD and found < copies:
			move(s, id, "p1", "mano")
			found += 1
		elif s.instances[id].definition_id == "e2_monedas" and Play.zone(s, "mano", "p1").cards.size() < 10:
			move(s, id, "p1", "mano")
	s.players[0].health = health
	check(found == copies and e._state.try_load(s).ok, "Escenario técnico separado de recorrido natural")
	return e

func survivors(e: Play) -> Array[String]:
	var result: Array[String] = []
	var s: Dictionary = e.get_authority_snapshot()
	for id: String in s.zones.p1_mano.cards:
		if s.instances[id].definition_id == SF.CARD:
			result.append(id)
	return result

func pay(e: Play, id: String, source: Dictionary) -> void:
	send(e, "jugar_sobrevivir", {"instance_id": id, "aplicar": true, "origen": source})

func test_edges() -> void:
	var invalid: Play = technical()
	var invalid_id: String = survivors(invalid)[0]
	reject(invalid, "jugar_sobrevivir", {"instance_id": invalid_id, "aplicar": true, "origen": {"tipo": "carta", "id": invalid_id}})
	reject(invalid, "jugar_sobrevivir", {"instance_id": invalid_id, "aplicar": true, "origen": {"tipo": "ficha", "id": "ajena"}})
	reject(invalid, "jugar_sobrevivir", {"instance_id": invalid_id, "aplicar": false, "origen": {}}, "p2")
	for health: int in [38, 40]:
		var e: Play = technical(health)
		var id: String = survivors(e)[0]
		pay(e, id, origin(e.get_authority_snapshot(), "p1", "peltre", id))
		check(e.get_authority_snapshot().players[0].health == 40, "Tope salud40 primaria")
		send(e, "activar_sobrevivir", {"instance_id": id, "origen": origin(e.get_authority_snapshot(), "p1", "peltre", id)})
		check(e.get_authority_snapshot().players[0].health == 40, "Tope salud40 adicional")
	var omitted: Play = technical()
	var id: String = survivors(omitted)[0]
	send(omitted, "jugar_sobrevivir", {"instance_id": id, "aplicar": false, "origen": {}})
	check(omitted.get_authority_snapshot().players[0].health == 30 and omitted.get_authority_snapshot().players[0].burned.is_empty(), "Omisión sin pago ni curación")
	reject(omitted, "activar_sobrevivir", {"instance_id": id, "origen": origin(omitted.get_authority_snapshot(), "p1", "peltre")})
	var two: Play = technical(20, 2)
	var ids: Array[String] = survivors(two)
	for item: String in ids:
		pay(two, item, origin(two.get_authority_snapshot(), "p1", "peltre", item))
	for item: String in ids:
		send(two, "activar_sobrevivir", {"instance_id": item, "origen": origin(two.get_authority_snapshot(), "p1", "peltre", item)})
	check(two.get_authority_snapshot().players[0].health == 34, "Dos copias con pagos y marcas independientes")
	for metal: String in ["peltre", "estano"]:
		var fuel: Play = technical()
		var fuel_id: String = survivors(fuel)[0]
		send(fuel, "quemar_metal", {"metal": metal, "origen": {"tipo": "carta", "id": fuel_id}})
		check(fuel.get_authority_snapshot().players[0].health == 30, "Como metal no cura " + metal)
		reject(fuel, "jugar_sobrevivir", {"instance_id": fuel_id, "aplicar": false, "origen": {}})
		reject(fuel, "activar_sobrevivir", {"instance_id": fuel_id, "origen": {}})

func test_sources() -> void:
	var overflow: Play = technical()
	var overflow_state: Dictionary = overflow.get_authority_snapshot()
	var overflow_id: String = survivors(overflow)[0]
	var overflow_source: Dictionary = origin(overflow_state, "p1", "peltre", overflow_id)
	overflow_state.players[0].burned["peltre"] = Registry.MAX_INT
	check(overflow._state.try_load(overflow_state).ok, "Observación en límite entero válida")
	reject(overflow, "jugar_sobrevivir", {"instance_id": overflow_id, "aplicar": true, "origen": overflow_source})
	for kind: String in ["ficha", "fulgurar", "carta", "atium"]:
		var e: Play = technical()
		var s: Dictionary = e.get_authority_snapshot()
		var id: String = survivors(e)[0]
		var source: Dictionary = {}
		if kind == "atium":
			s.players[0].metals.append({"token_id": "atium_probe", "metal": "atium", "used_this_turn": false, "exhausted": false})
			s.players[0].persistent.atium += 1
			source = {"tipo": "ficha", "id": "atium_probe"}
		elif kind == "carta":
			for fuel_id: String in s.zones.p1_mano.cards:
				if s.instances[fuel_id].definition_id == "e2_monedas":
					source = {"tipo": "carta", "id": fuel_id}
		else:
			for token: Dictionary in s.players[0].metals:
				if token.metal == "peltre":
					source = {"tipo": kind, "id": token.token_id}
		check(not source.is_empty() and e._state.try_load(s).ok, "Origen técnico " + kind)
		pay(e, id, source)
		check(e.get_authority_snapshot().players[0].health == 33 and e.get_authority_snapshot().players[0].burned.get("peltre", 0) == 1, "Pago y curación " + kind)
	for alternative: String in ["carta", "fulgurar"]:
		var e: Play = technical()
		var s: Dictionary = e.get_authority_snapshot()
		var id: String = survivors(e)[0]
		var used: int = 0
		for token: Dictionary in s.players[0].metals:
			if token.metal != "peltre" and used < s.players[0].burn_limit:
				token.used_this_turn = true
				used += 1
		check(e._state.try_load(s).ok, "Cupo ordinario lleno")
		var source: Dictionary = {}
		for token: Dictionary in s.players[0].metals:
			if token.metal == "peltre":
				source = {"tipo": "ficha", "id": token.token_id}
		reject(e, "jugar_sobrevivir", {"instance_id": id, "aplicar": true, "origen": source})
		if alternative == "fulgurar":
			source.tipo = "fulgurar"
		else:
			for fuel_id: String in s.zones.p1_mano.cards:
				if s.instances[fuel_id].definition_id == "e2_monedas":
					source = {"tipo": "carta", "id": fuel_id}
		pay(e, id, source)
		check(e.get_authority_snapshot().players[0].health == 33, "Cupo no bloquea " + alternative)

func test_level_refresh_identity() -> void:
	check(Survive._survive_descriptor_digest() == Survive.SURVIVE_DESCRIPTOR_HASH, "Huella fija Sobrevivir contrastada")
	var e: Play = technical()
	var s: Dictionary = e.get_authority_snapshot()
	var id: String = survivors(e)[0]
	for token: Dictionary in s.players[0].metals:
		if token.metal == "peltre":
			token.exhausted = true
			check(e._state.try_load(s).ok, "Ficha agotada para refresco")
			send(e, "refrescar_metal", {"instance_id": id, "token_id": token.token_id})
			check(e.get_authority_snapshot().players[0].health == 30 and e.get_authority_snapshot().players[0].burned.is_empty(), "Refresco no cura ni quema")
			break
	e = technical()
	s = e.get_authority_snapshot()
	id = survivors(e)[0]
	move(s, id, "p1", "descarte")
	s.zones.p1_descarte.cards.erase(id)
	s.zones.mercado.cards.append(id)
	s.instances[id].owner_id = null
	# La compra exige mercado de seis cartas; devolver una al mazo.
	var displaced: String = s.zones.mercado.cards.pop_front()
	s.zones.mazo_mercado.cards.append(displaced)
	s.players[0].training = 8
	s.players[0].burn_limit = 2
	s.players[0].turn_resources.recursos = 20
	check(e._state.try_load(s).ok, "Nivel II técnico")
	send(e, "comprar_carta", {"instance_id": id, "nivel_ii": true})
	check(e.get_authority_snapshot().players[0].health == 33 and e.get_authority_snapshot().players[0].burned.is_empty() and id in e.get_authority_snapshot().zones.eliminadas.cards, "Nivel II primaria gratis y eliminación")
	reject(e, "activar_sobrevivir", {"instance_id": id, "origen": {}})
	reject(e, "comprar_carta", {"instance_id": e.get_authority_snapshot().zones.mercado.cards[0], "nivel_ii": true})
	for mutation: String in ["cantidad", "efecto", "fuente"]:
		var catalog: Dictionary = SF.catalog()
		for card: Dictionary in catalog.cartas:
			if card.id == SF.CARD:
				if mutation == "cantidad": card.cantidad = 3
				elif mutation == "efecto": card.habilidades[0].efectos[0].cantidad = 99
				else: card.fuentes[0].localizador = "alterado"
		check(not Survive.new(catalog, SF.manifest()).is_supported(), "Catálogo adulterado " + mutation)
	var manifest: Dictionary = SF.manifest()
	manifest.market_cards[2] = "e2_monedas"
	check(not Survive.new(SF.catalog(), manifest).is_supported(), "Copia ausente rechazada")
	manifest = SF.manifest()
	manifest.market_cards[4] = SF.CARD
	check(not Survive.new(SF.catalog(), manifest).is_supported(), "Copia adicional rechazada")
	var entry: Dictionary = fresh().export_authority_entry()
	entry.profile_id = "ajeno"
	var wrong: Play = Survive.new(SF.catalog(), SF.manifest())
	check(not wrong.restore_match(entry.snapshot.match_id, Source.new(entry)).ok and wrong.get_authority_snapshot().is_empty(), "Identidad adulterada rechazada")

func _run() -> void:
	for card: Dictionary in SF.catalog().cartas:
		cards[card.id] = card
	if not OS.get_cmdline_user_args().has("--edges"):
		for count: int in [2, 3, 4]:
			natural(count)
	test_edges()
	test_sources()
	test_level_refresh_identity()
	if failures == 0:
		print("E3_INTEGRATED_SURVIVE_OK checks=", checks)
	quit(0 if failures == 0 else 1)
