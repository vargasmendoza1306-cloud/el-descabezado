extends Node2D

@export var _niveles: Array[PackedScene]
const SALAS = ["", "z1_s1", "", "z1_s2", "", "z2_s1", "z2_s2", "boss_room", ""]
var indice := 0
var nivel: Node
var cambiando := false
var entrada := {}

func _ready() -> void:
	SaveSystem.cargar_al_inicio()
	if SaveSystem.reanudar:
		indice = maxi(1, SALAS.find(GameState.current_room))
		SaveSystem.reanudar = false
	cargar()

func cargar() -> void:
	Dialogos.limpiar()
	if indice == SALAS.size():
		GameState.reset_state()
		get_tree().change_scene_to_file("res://scenes/Menu/menu.tscn")
		return
	if SALAS[indice] != "":
		GameState.inmunidad = 0.0
		GameState.enter_room(SALAS[indice])
		GameState.heal(GameState.max_hp)
		entrada.clear()
		for clave in ["level","exp","exp_to_next","max_hp","hp","damage","first_memory_completed","unlocked_abilities","frases"]:
			entrada[clave] = GameState.get(clave)
		entrada = entrada.duplicate(true)
	nivel = _niveles[indice].instantiate()
	add_child(nivel)
	cambiando = false
	if nivel is Control:
		nivel.continuar.connect(avanzar, CONNECT_ONE_SHOT)
	else:
		nivel.get_node("enemigos_contenedor").nivel_completado.connect(avanzar, CONNECT_ONE_SHOT)

func avanzar() -> void:
	if cambiando or GameState.hp <= 0:
		return
	indice += 1
	reemplazar()

func reintentar() -> void:
	if cambiando:
		return
	for clave in entrada:
		GameState.set(clave,entrada[clave])
	reemplazar()

func reemplazar() -> void:
	cambiando = true
	nivel.queue_free()
	await get_tree().process_frame
	cargar()
