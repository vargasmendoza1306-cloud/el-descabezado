extends CanvasLayer

@onready var level_label: Label = $TopLeftPanel/VBox/LevelLabel
@onready var hp_label: Label = $TopLeftPanel/VBox/HPLabel
@onready var hp_bar: ProgressBar = $TopLeftPanel/VBox/HPBar
@onready var exp_label: Label = $TopLeftPanel/VBox/EXPLabel
@onready var exp_bar: ProgressBar = $TopLeftPanel/VBox/EXPBar

@onready var btn_explorar: Button = $SideMenu/BtnExplorar
@onready var btn_inventario: Button = $SideMenu/BtnInventario
@onready var btn_habilidades: Button = $SideMenu/BtnHabilidades
@onready var btn_guardar: Button = $SideMenu/BtnGuardar
@onready var btn_nueva_partida: Button = $SideMenu/BtnNuevaPartida
@onready var btn_salir: Button = $SideMenu/BtnSalir

@onready var minimap_grid: GridContainer = $MinimapPanel/MinimapGrid

@onready var info_popup: PanelContainer = $InfoPopup
@onready var popup_title: Label = $InfoPopup/PopupVBox/PopupTitle
@onready var popup_body: Label = $InfoPopup/PopupVBox/PopupBody
@onready var btn_cerrar_popup: Button = $InfoPopup/PopupVBox/BtnCerrarPopup

const MAX_LEVEL: int = 4
const DEATH_RESET_SECONDS: float = 3.0
const LEVEL_UP_SECONDS: float = 4.5
const MAX_LEVEL_POPUP_SECONDS: float = 6.5

# Mapa de 3x3 salas (puedes ajustar los IDs según el diseño de salas)
const ROOM_LAYOUT: Array[String] = [
	"z1_s1", "z1_s2", "z2_s1",
	"",      "z2_s2", "z3_s1",
	"",      "",      "boss_room"
]

const TEST_ROOMS: Array[String] = ["z1_s2", "z2_s1", "z2_s2", "z3_s1", "boss_room"]

var room_cells: Dictionary = {}
var _test_room_index: int = 0
var _is_restarting_after_death: bool = false
var _popup_token: int = 0

func _ready() -> void:
	info_popup.visible = false
	_is_restarting_after_death = false

	# Conectar botones del menú lateral
	btn_explorar.pressed.connect(_on_explorar_pressed)
	btn_inventario.pressed.connect(_on_inventario_pressed)
	btn_habilidades.pressed.connect(_on_habilidades_pressed)
	btn_guardar.pressed.connect(_on_guardar_pressed)
	btn_nueva_partida.pressed.connect(_on_nueva_partida_pressed)
	btn_salir.pressed.connect(_on_salir_pressed)
	btn_cerrar_popup.pressed.connect(func():
		_popup_token += 1
		info_popup.visible = false
	)

	# Conectar señales globales de GameState
	GameState.stats_changed.connect(_update_stats)
	GameState.level_up.connect(_on_level_up)
	GameState.room_changed.connect(_update_minimap)

	_build_minimap()
	if SaveSystem.has_method("load_game"):
		SaveSystem.load_game()
	_update_stats()
	_update_minimap(GameState.current_room)

func _update_stats() -> void:
	var shown_level: int = mini(GameState.level, MAX_LEVEL)
	level_label.text = "Nv. %d" % shown_level

	hp_label.text = "Vida: %d / %d" % [max(GameState.hp, 0), GameState.max_hp]
	hp_bar.max_value = GameState.max_hp
	hp_bar.value = max(GameState.hp, 0)

	if shown_level >= MAX_LEVEL:
		exp_label.text = "EXP: MAX (Nv. %d)" % MAX_LEVEL
		exp_bar.max_value = 100
		exp_bar.value = 100
	else:
		exp_label.text = "EXP: %d / %d" % [GameState.exp, GameState.exp_to_next]
		exp_bar.max_value = GameState.exp_to_next
		exp_bar.value = GameState.exp

	if GameState.hp <= 0 and not _is_restarting_after_death:
		_trigger_death_and_restart()

func _trigger_death_and_restart() -> void:
	_is_restarting_after_death = true
	_show_popup(
		"Has muerto",
		"Tu vida llegó a 0.\nReiniciando en %.0f segundos..." % DEATH_RESET_SECONDS,
		DEATH_RESET_SECONDS
	)
	await get_tree().create_timer(DEATH_RESET_SECONDS).timeout
	_reset_game_to_start()

func _reset_game_to_start() -> void:
	if GameState.has_method("reset_state"):
		GameState.reset_state()
	else:
		GameState.level = 1
		GameState.exp = 0
		GameState.exp_to_next = 100
		GameState.max_hp = 5
		GameState.hp = 5
		GameState.damage = 1
		GameState.unlocked_abilities.clear()
		GameState.current_room = "z1_s1"
		GameState.visited_rooms = ["z1_s1"]
		if GameState.has_signal("stats_changed"):
			GameState.stats_changed.emit()
		if GameState.has_signal("room_changed"):
			GameState.room_changed.emit(GameState.current_room)

	_test_room_index = 0
	_popup_token += 1
	info_popup.visible = false
	_is_restarting_after_death = false
	_update_stats()
	_update_minimap(GameState.current_room)

func _on_level_up(new_level: int) -> void:
	if new_level > MAX_LEVEL:
		return

	var msg := "¡Subiste a Nivel %d!\nDaño actual: %d" % [new_level, GameState.damage]
	if new_level == 2:
		msg += "\nNueva habilidad: Dash"
	elif new_level == 3:
		msg += "\nNueva habilidad: Eco del Cuello"
	elif new_level == MAX_LEVEL:
		msg += "\n¡Llegaste al Nivel 4 (Nivel Máximo)!"

	var popup_duration: float = MAX_LEVEL_POPUP_SECONDS if new_level == MAX_LEVEL else LEVEL_UP_SECONDS
	_show_popup("¡Subida de Nivel!", msg, popup_duration)

func _build_minimap() -> void:
	for child in minimap_grid.get_children():
		child.queue_free()
	room_cells.clear()

	for room_id in ROOM_LAYOUT:
		var cell := ColorRect.new()
		cell.custom_minimum_size = Vector2(22, 22)
		if room_id == "":
			cell.color = Color(0, 0, 0, 0) # Espacio vacío
		else:
			cell.color = Color(0.2, 0.2, 0.25, 0.8) # No visitada
			room_cells[room_id] = cell
		minimap_grid.add_child(cell)

func _update_minimap(current_id: String) -> void:
	for room_id in room_cells.keys():
		var cell: ColorRect = room_cells[room_id]
		if room_id == current_id:
			cell.color = Color(0.95, 0.8, 0.2, 1.0) # Sala actual (dorado)
		elif room_id in GameState.visited_rooms:
			cell.color = Color(0.45, 0.65, 0.85, 0.9) # Visitada (azul claro)
		else:
			cell.color = Color(0.2, 0.2, 0.25, 0.8) # No visitada (gris oscuro)

func _show_popup(title: String, body: String, duration: float = 3.5) -> void:
	_popup_token += 1
	var current_token: int = _popup_token

	popup_title.text = title
	popup_body.text = body
	info_popup.visible = true

	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(func():
			if is_instance_valid(info_popup) and current_token == _popup_token and not _is_restarting_after_death:
				info_popup.visible = false
		)

func _on_explorar_pressed() -> void:
	_popup_token += 1
	info_popup.visible = false

func _on_inventario_pressed() -> void:
	_show_popup("Inventario", "Banda Presidencial\nTraje Formal Oscuro\n(Sin objetos adicionales)", 3.5)

func _on_habilidades_pressed() -> void:
	if GameState.unlocked_abilities.is_empty():
		_show_popup("Habilidades", "Aún no has desbloqueado habilidades.\nSube a Nv. 2 para obtener Dash.", 3.5)
	else:
		var lista := ""
		for ab in GameState.unlocked_abilities:
			lista += "- " + ab.capitalize() + "\n"
		_show_popup("Habilidades Desbloqueadas", lista, 3.5)

func _on_guardar_pressed() -> void:
	if SaveSystem.save_game():
		_show_popup("Guardado", "Partida guardada correctamente en JSON.", 2.5)
	else:
		_show_popup("Error", "No se pudo guardar la partida.", 2.5)

func _on_nueva_partida_pressed() -> void:
	var deleted := true
	if SaveSystem.has_method("delete_save"):
		deleted = SaveSystem.delete_save()

	_reset_game_to_start()

	if deleted:
		_show_popup("Nueva Partida", "Progreso borrado. Iniciando desde Nivel 1.", 3.0)
	else:
		_show_popup("Aviso", "Estado reiniciado, pero no se pudo borrar el archivo.", 3.0)

func _on_salir_pressed() -> void:
	get_tree().quit()

# Teclas de prueba rápida solo al ejecutar hud.tscn directamente (F6)
func _unhandled_input(event: InputEvent) -> void:
	if _is_restarting_after_death:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			if GameState.level < MAX_LEVEL:
				GameState.add_exp(50)
		elif event.keycode == KEY_2:
			GameState.take_damage(1)
		elif event.keycode == KEY_3:
			var next_room := TEST_ROOMS[_test_room_index % TEST_ROOMS.size()]
			_test_room_index += 1
			GameState.enter_room(next_room)
