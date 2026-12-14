extends Control
signal continuar
@export var _enemigos: Node
var listo := false

func _ready() -> void:
	if name == &"Victoria":
		create_tween().tween_property($Cielo, "color", Color("#573951"), 2.0)
	_enemigos.process_mode = Node.PROCESS_MODE_DISABLED
	for nodo in _enemigos.get_children():
		nodo.hide()
	await get_tree().create_timer(0.25).timeout
	listo = true

func _input(event: InputEvent) -> void:
	if listo and event.is_action_pressed("ui_accept"):
		listo = false
		get_viewport().set_input_as_handled()
		$Node/Efecto1.play()
		await get_tree().create_timer(0.35).timeout
		continuar.emit()
