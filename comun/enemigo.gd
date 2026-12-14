extends "res://comun/combate.gd"

signal derrotado
@export var vida := 20
@export var dano := 1
@export var experiencia := 30
@onready var maxima := vida
var espera := 0.4
var objetivo: CharacterBody2D

func _ready() -> void:
	sprite.animation_finished.connect(terminar)
	sprite.frame_changed.connect(al_cambiar)
	sprite.play("reposo")

func _physics_process(delta: float) -> void:
	if vida <= 0:
		return
	velocity.x = 0
	espera -= delta
	var jugador := get_tree().get_first_node_in_group("jugador") as CharacterBody2D
	if jugador and GameState.hp > 0:
		if objetivo != jugador:
			add_collision_exception_with(jugador)
			objetivo = jugador
		var distancia := jugador.global_position - global_position
		if sprite.animation in [&"reposo", &"caminar"]:
			if absf(distancia.y) < 115 and absf(distancia.x) < 420 and espera <= 0:
				Dialogos.combate(self, "eco" if has_node("Pisoton") else "sereno")
				elegir(distancia.x)
			else:
				sprite.play("reposo")
		else:
			atacar()
	mover(delta)

func elegir(x: float) -> void:
	mirar(x)
	if absf(x) > 90:
		velocity.x = frente * 65
		sprite.play("caminar")
	else:
		sprite.play("aviso")

func al_cambiar() -> void:
	if sprite.animation == &"aviso" and sprite.frame == 3:
		Sonido.reproducir(self, preload("res://sereno/campana.wav"))

func atacar() -> void:
	if sprite.animation == &"arremetida" and sprite.frame in [1,2]:
		velocity.x = frente * 235
		tocar($Empujon, dano)

func terminar() -> void:
	match sprite.animation:
		&"aviso":
			golpeados.clear()
			sprite.play("arremetida")
		&"arremetida": sprite.play("recuperacion")
		&"derrota": queue_free()
		_:
			espera = 0.32
			sprite.play("reposo")

func recibir_golpe(cantidad: int) -> void:
	if vida <= 0 or cantidad <= 0 or sprite.animation == &"transformacion":
		return
	vida = maxi(0, vida - cantidad)
	$Vida.actualizar(vida,maxima)
	$Destello.activar()
	if vida == 0:
		$Cuerpo.set_deferred("disabled",true)
		GameState.add_exp(experiencia)
		sprite.play("derrota")
		Dialogos.recuerdo("eco" if has_node("Pisoton") else "sereno")
		derrotado.emit()
	elif sprite.animation in [&"reposo",&"caminar",&"recuperacion"]:
		sprite.play("recibir_dano")
