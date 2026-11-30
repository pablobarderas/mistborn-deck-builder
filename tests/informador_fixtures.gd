extends RefCounted

const Profile = preload("res://scripts/game/informador_profile.gd")
const Fixtures = preload("res://tests/game_state_fixtures.gd")


static func catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/informador.json"))


static func definitions(profile: Profile) -> Dictionary:
	var result: Dictionary = Fixtures.definitions()
	result.merge(profile.definitions())
	return result


static func initial(profile: Profile, deck: Array = ["low", "top"]) -> Dictionary:
	var state: Dictionary = Fixtures.snapshot()
	state.version_esquema = Profile.SCHEMA
	state.version_motor = profile.snapshot_profile().engine_version
	state.catalog_id = Profile.CATALOG
	state.lifecycle = "en_curso"
	state.turn = {"number": 1, "active_id": "p1", "phase": "libre", "counters": {}}
	state.instances.erase("c2")
	state.zones.p1_mazo.cards.clear()
	for id: String in deck:
		state.instances[id] = Fixtures.instance(id, "test_action", "p1")
		state.zones.p1_mazo.cards.append(id)
	state.instances["informador_1"] = Fixtures.instance("informador_1", Profile.CARD, "p1")
	state.zones.p1_juego.cards.append("informador_1")
	state.players[0].burned["laton"] = 1
	return state
