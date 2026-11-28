extends "res://scripts/game/game_engine.gd"

const Profile = preload("res://tests/set_aside_registry.gd")
const Cleanup = preload("res://scripts/game/turn_cleanup.gd")
const Training = preload("res://scripts/game/training_advance.gd")
const RESERVE_ACTION: String = "apartar_ensayo"
const RETURN_ACTION: String = "restituir_ensayo"
const RETURN_PREFIX: String = "restituir_ensayo_"
const ADVANCE_ACTION: String = "avanzar_fase"
var _cleanup: Cleanup
var _training: Training


func _init(profile: Profile) -> void:
	var definitions: Dictionary = Profile.Fixtures.definitions()
	super(definitions, Profile.CATALOG, {ADVANCE_ACTION: _advance_phase}, profile, {RESERVE_ACTION: Profile.reserve_request})
	_cleanup = Cleanup.new(definitions, Profile.CATALOG, profile)
	_training = Training.new(definitions, Profile.CATALOG, {
		"catalog_id": Profile.CATALOG, "track_id": "test_training_track",
		"definition": definitions.test_training_track, "marks": Training.PANEL.duplicate()
	}, profile)


func submit_internal(actor: String, intent: Dictionary) -> Dictionary:
	match intent.get("tipo"):
		RETURN_ACTION:
			return _submit(actor, intent, Profile.return_request, RETURN_ACTION, true)
		START_TURN_ACTION:
			return _submit(actor, intent, _start_turn)
		CLEANUP_ACTION:
			return _submit(actor, intent, _finish_cleanup, CLEANUP_ACTION)
	return _reject("accion_no_soportada", get_authority_snapshot().get("revision", 0))


func _internal_actions() -> Dictionary:
	var actions: Dictionary = super._internal_actions()
	actions[RETURN_ACTION] = RETURN_PREFIX
	return actions


func _allows_new_action(current: Dictionary, action: String) -> bool:
	return not Profile.due(current) or action == RETURN_ACTION


func _start_turn(candidate: Dictionary, actor: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not payload.is_empty():
		return "formato_invalido"
	var advanced: Dictionary = _training.advance(candidate, actor)
	if not advanced.ok:
		return advanced.codigo if advanced.codigo == "accion_ilegal" else "estado_invalido"
	candidate.merge(advanced.candidate, true)
	candidate.turn.phase = "libre"
	return ""


func _finish_cleanup(candidate: Dictionary, actor: String, payload: Dictionary, rng: RandomNumberGenerator) -> String:
	if not payload.is_empty():
		return "formato_invalido"
	var result: Dictionary = _cleanup.finish_cleanup(candidate, actor, rng)
	return "" if result.ok else result.codigo


func _advance_phase(candidate: Dictionary, _actor: String, payload: Dictionary, _rng: RandomNumberGenerator) -> String:
	if not payload.is_empty():
		return "formato_invalido"
	match candidate.turn.phase:
		"libre":
			candidate.turn.phase = "combate"
		"combate":
			candidate.turn.phase = "limpieza"
		_:
			return "accion_ilegal"
	return ""
