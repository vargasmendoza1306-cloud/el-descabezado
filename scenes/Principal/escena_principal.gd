extends Node2D
#echo por humanos carajo!!
@export var _niveles: Array[PackedScene]
var _nivel_actual = 1
var _nivel_instanciado: Node

func _ready() -> void:
	cargar_nivel()

func cargar_nivel() -> void:


	_nivel_instanciado = _niveles[_nivel_actual - 1].instantiate()
	add_child(_nivel_instanciado)

	var _gestor_enemigos = _nivel_instanciado.get_node("enemigos_contenedor")
 
	_gestor_enemigos.nivel_completado.connect(_on_nivel_completado)

func _on_nivel_completado() -> void:
	_nivel_actual += 1
	if _nivel_actual > _niveles.size():
		print("¡Juego terminado!")
		return

	_nivel_instanciado.queue_free()
	await get_tree().process_frame
	cargar_nivel()
