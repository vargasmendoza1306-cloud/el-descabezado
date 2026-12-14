extends Area2D

@onready var panel: PanelContainer = $CanvasLayer/Recuerdo
@onready var mensaje: Label = $CanvasLayer/Aviso

var leyendo := false


func _ready() -> void:
	body_entered.connect(_al_tocar)
	GameState.stats_changed.connect(_actualizar_fragmento)
	_actualizar_fragmento()


func _actualizar_fragmento() -> void:
	visible = not GameState.first_memory_completed
	set_deferred("monitoring", visible)
	if visible:
		mensaje.hide()


func _al_tocar(cuerpo: Node2D) -> void:
	if leyendo or GameState.first_memory_completed or GameState.hp <= 0:
		return
	if not cuerpo.is_in_group("jugador"):
		return

	leyendo = true
	panel.show()
	get_tree().paused = true


func _unhandled_key_input(event: InputEvent) -> void:
	if not leyendo:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		get_viewport().set_input_as_handled()
		leyendo = false
		panel.hide()
		GameState.complete_first_memory()
		mensaje.show()
		get_tree().paused = false
