extends Node

const SAVE_PATH := "user://savegame.json"

var reanudar := false
var progreso_cargado := false

func cargar_al_inicio() -> void:
	if not progreso_cargado:
		progreso_cargado = true
		reanudar = load_game()

func save_game() -> bool:
	var data := {
		"frases": GameState.frases,
		"first_memory_completed": GameState.first_memory_completed,
		"level": mini(int(GameState.level), GameState.MAX_LEVEL),
		"exp": int(GameState.exp),
		"exp_to_next": int(GameState.exp_to_next),
		"max_hp": int(GameState.max_hp),
		"hp": int(GameState.hp),
		"damage": int(GameState.damage),
		"unlocked_abilities": GameState.unlocked_abilities.duplicate(),
		"current_room": String(GameState.current_room),
		"visited_rooms": GameState.visited_rooms.duplicate()
	}

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo abrir el archivo para guardar: %s" % SAVE_PATH)
		return false

	file.store_string(JSON.stringify(data, "\t"))
	print("Guardado en: ", ProjectSettings.globalize_path(SAVE_PATH))
	file.close()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	print("Cargando partida desde: ", ProjectSettings.globalize_path(SAVE_PATH))

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir el archivo de guardado: %s" % SAVE_PATH)
		return false

	var raw_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_result := json.parse(raw_text)
	if parse_result != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_error("El archivo de guardado tiene un formato JSON inválido.")
		return false

	var data: Dictionary = json.data

	Dialogos.limpiar()
	GameState.frases = data.get("frases", {}) if data.get("frases", {}) is Dictionary else {}
	GameState.first_memory_completed = bool(data.get("first_memory_completed", false))

	var loaded_level: int = clampi(int(data.get("level", 1)), 1, GameState.MAX_LEVEL)
	GameState.level = loaded_level
	GameState.exp = 0 if loaded_level >= GameState.MAX_LEVEL else max(int(data.get("exp", 0)), 0)
	GameState.exp_to_next = max(int(data.get("exp_to_next", GameState.BASE_EXP_TO_NEXT)), 1)
	GameState.max_hp = max(int(data.get("max_hp", GameState.BASE_MAX_HP)), 1)
	GameState.hp = clampi(int(data.get("hp", GameState.max_hp)), 0, GameState.max_hp)
	GameState.damage = max(int(data.get("damage", GameState.BASE_DAMAGE)), 1)

	var abilities_typed: Array[String] = []
	var raw_abilities = data.get("unlocked_abilities", [])
	if typeof(raw_abilities) == TYPE_ARRAY:
		for ab in raw_abilities:
			abilities_typed.append(String(ab))
	GameState.unlocked_abilities = abilities_typed

	var room_id := String(data.get("current_room", GameState.START_ROOM))
	if room_id.is_empty():
		room_id = GameState.START_ROOM
	GameState.current_room = room_id

	var rooms_typed: Array[String] = []
	var raw_rooms = data.get("visited_rooms", [room_id])
	if typeof(raw_rooms) == TYPE_ARRAY:
		for r in raw_rooms:
			var r_str := String(r)
			if not r_str.is_empty() and not (r_str in rooms_typed):
				rooms_typed.append(r_str)
	if not (room_id in rooms_typed):
		rooms_typed.append(room_id)
	GameState.visited_rooms = rooms_typed

	if GameState.has_signal("stats_changed"):
		GameState.stats_changed.emit()
	if GameState.has_signal("room_changed"):
		GameState.room_changed.emit(GameState.current_room)

	return true

func delete_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true

	var dir := DirAccess.open("user://")
	if dir == null:
		push_error("No se pudo abrir el directorio user:// para borrar el guardado.")
		return false

	var file_name := SAVE_PATH.get_file()
	var err := dir.remove(file_name)
	if err != OK:
		push_error("No se pudo borrar %s (error %d)." % [SAVE_PATH, err])
		return false

	return true
