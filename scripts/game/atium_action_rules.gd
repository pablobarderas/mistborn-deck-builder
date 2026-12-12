extends RefCounted
## Ensayo directo de un turno. La autoridad arranca con los tres borradores fijados.
const Funding = preload("res://scripts/game/funding_play.gd")
const Registry = preload("res://scripts/game/sequence_registry.gd")
const Validator = preload("res://scripts/game/state_validator.gd")
const ACTION := "jugar_accion_atium"
const MARK := "atium_revision"
const GAINS := {
	"mercado_01_f03_izquierda": [4, 4],
	"mercado_02_f03_derecha": [5, 2],
	"mercado_08_f03_derecha": [1, 7],
}
const HASHES := {
	"equilibrio": "a805a64b9a53d47b1c9e009e31150f0bf1d0dbdfcfe03d44d2b29f6fba6ef69f",
	"conservar": "47049693f8f6e230b662e8b11e18a267a49b3c67a6b1f296d05d8debbfd44f48",
	"ruina": "06c5dcb1d03397cc1640daeacf62e81328a96cce0f54e1ff88b111065c0c2d74",
}
const PROFILE := "acciones_atium_v1_93c15dea2849a7cd41bbb1c8992d06bc24ddf0e7ed25c5254856a048976fe312"


static func definitions() -> Dictionary:
	var cards := {}
	for name: String in HASHES:
		var path := "res://data/%s.json" % name
		var text := FileAccess.get_file_as_string(path).replace("\r\n", "\n")
		if text.sha256_text() != HASHES[name]:
			push_error("Descriptor de Atium ausente o modificado: " + name)
			return {}
		var card: Dictionary = JSON.parse_string(text).cartas[0]
		cards[card.id] = card
	return cards


static func _available(state: Dictionary, actor: String, id: String) -> bool:
	var card: Dictionary = state.instances.get(id, {})
	var key: String = card.get("definition_id", "")
	return GAINS.has(key) and Funding._eligible(state, actor, id, key) \
			and card.state.ability_uses.is_empty() and card.state.flags.is_empty()


static func _token(player: Dictionary, id: String) -> Dictionary:
	var used := 0
	var selected := {}
	for token: Dictionary in player.metals:
		if token.used_this_turn:
			used += 1
		elif token.token_id == id and token.metal == "atium" and not token.exhausted:
			selected = token
	return selected if used < player.burn_limit else {}


static func activate(state: Dictionary, actor: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if state.catalog_id != PROFILE:
		return "accion_ilegal"
	if not Registry.exact_keys(payload, ["instance_id", "aplicar", "origen"]) \
			or not Registry.valid_id(payload.instance_id) or not payload.aplicar is bool or not payload.origen is Dictionary:
		return "formato_invalido"
	var source: Dictionary = payload.origen
	if payload.aplicar:
		if not Registry.exact_keys(source, ["tipo", "id"]) or source.tipo not in ["ficha", "carta"] or not Registry.valid_id(source.id):
			return "formato_invalido"
	elif not source.is_empty():
		return "formato_invalido"
	var id: String = payload.instance_id
	if not _available(state, actor, id):
		return "accion_ilegal"
	var player := Funding._funding_player(state, actor)
	var moving: Array[String] = [id]
	var token := {}
	var gains: Array = GAINS[state.instances[id].definition_id]
	if payload.aplicar:
		if source.tipo == "carta":
			if source.id == id or not _available(state, actor, source.id):
				return "accion_ilegal"
			moving.append(source.id)
		else:
			token = _token(player, source.id)
			if token.is_empty():
				return "accion_ilegal"
		if player.turn_resources.mision > Registry.MAX_INT - gains[0] \
				or player.turn_resources.ataque > Registry.MAX_INT - gains[1] \
				or player.burned.get("atium", 0) >= Registry.MAX_INT:
			return "estado_invalido"
	var hand := Funding._zone(state, "mano", actor)
	var play := Funding._zone(state, "juego", actor)
	if play.cards.size() > Validator.MAX_ITEMS - moving.size():
		return "estado_invalido"
	for instance: String in moving:
		hand.cards.erase(instance)
		play.cards.append(instance)
		state.instances[instance].state.ability_uses[MARK] = state.revision + 1
	if payload.aplicar:
		if not token.is_empty():
			token.used_this_turn = true
		player.burned["atium"] = player.burned.get("atium", 0) + 1
		player.turn_resources.mision += gains[0]
		player.turn_resources.ataque += gains[1]
	return ""
