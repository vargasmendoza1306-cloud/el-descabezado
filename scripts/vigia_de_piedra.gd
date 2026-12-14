extends CharacterBody2D

const Sonidos = preload("res://sonidos/sonidos_combate.gd")
const SFX_BLOQUEO = preload("res://sonidos/vigia_bloqueo.wav")
const SFX_DANO = preload("res://sonidos/vigia_dano.wav")
const SFX_TEMBLOR = preload("res://sonidos/vigia_temblor.wav")
const SFX_MUERTE = preload("res://sonidos/vigia_muerte.wav")

const GRAVEDAD := 980.0
const ALCANCE := 42.0
const TOLERANCIA_VERTICAL := 26.0
const PAUSA_GOLPE := 1.3
#const OndaVigia = preload("res://onda_vigia.tscn")
@export var OndaVigia: PackedScene

@export var vida := 3
@onready var vida_maxima: int = vida
@export var mira_izquierda := true
@export var dano := 1
@export var experiencia := 35

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var colision: CollisionShape2D = $CollisionShape2D
@export var distancia_deteccion := 120.0

var atacando := false
var impacto_pendiente := false
var pausa_restante := 0.0


func _ready() -> void:
	sprite.flip_h = mira_izquierda
	sprite.frame_changed.connect(_al_cambiar_fotograma)
	sprite.animation_finished.connect(_al_terminar_animacion)
	sprite.play(&"guardia")


func _physics_process(delta: float) -> void:
	if vida <= 0:
		return

	velocity.y += GRAVEDAD * delta
	move_and_slide()
	pausa_restante = maxf(0.0, pausa_restante - delta)

	var jugador := get_tree().get_first_node_in_group(&"jugador") as Node2D
	if jugador != null and not atacando and pausa_restante == 0.0:
		var diferencia := jugador.global_position - global_position
		var detecta_jugador := absf(diferencia.x) <= distancia_deteccion \
			and absf(diferencia.y) <= TOLERANCIA_VERTICAL

		if detecta_jugador and absf(diferencia.x) > 4.0:
			mira_izquierda = diferencia.x < 0.0
			sprite.flip_h = mira_izquierda
	if impacto_pendiente:
		impacto_pendiente = false
		Sonidos.reproducir(self, SFX_TEMBLOR, -3.0)
		var onda = OndaVigia.instantiate()
		get_parent().add_child(onda)
		onda.iniciar($OrigenOnda.global_position, mira_izquierda, dano, get_rid())

	if not atacando and pausa_restante == 0.0 and is_on_floor():
		if jugador != null and _al_alcance(jugador):
			Dialogos.combate(self, "vigia")
			atacando = true
			sprite.play(&"ataque")
			sprite.set_frame_and_progress(0, 0.0)


func recibir_golpe(cantidad: int) -> void:
	if vida <= 0 or cantidad <= 0:
		return

	var jugador := get_tree().get_first_node_in_group(&"jugador") as Node2D
	if jugador == null:
		return

	if _esta_delante(jugador):
		Sonidos.reproducir(self, SFX_BLOQUEO)
		print("¡El escudo bloqueó el golpe!")
		return

	vida = maxi(0, vida - cantidad)
	$BarraVida.call(&"actualizar", vida, vida_maxima)
	$DestelloDano.call(&"activar")
	Sonidos.reproducir(self, SFX_DANO if vida > 0 else SFX_MUERTE)
	print("Vida del Vigía: ", vida)
	if vida == 0:
		Dialogos.recuerdo("vigia")
		atacando = false
		impacto_pendiente = false
		colision.set_deferred("disabled", true)
		var estado := get_node_or_null("/root/GameState")
		if estado != null:
			estado.call(&"add_exp", experiencia)
		sprite.play(&"morir")
	elif not atacando:
		pausa_restante = maxf(pausa_restante, 0.22)
		sprite.play(&"recibir_dano")


func _esta_delante(jugador: Node2D) -> bool:
	var frente := -1.0 if mira_izquierda else 1.0
	return (jugador.global_position.x - global_position.x) * frente >= 0.0


func _al_alcance(jugador: Node2D) -> bool:
	var diferencia := jugador.global_position - global_position
	return _esta_delante(jugador) and absf(diferencia.x) <= ALCANCE and absf(diferencia.y) <= TOLERANCIA_VERTICAL


func _al_cambiar_fotograma() -> void:
	if atacando and sprite.animation == &"ataque" and sprite.frame == 1:
		impacto_pendiente = true


func _al_terminar_animacion() -> void:
	if sprite.animation == &"morir":
		queue_free()
	elif sprite.animation == &"recibir_dano":
		sprite.play(&"guardia")
	elif sprite.animation == &"ataque":
		atacando = false
		pausa_restante = PAUSA_GOLPE
		sprite.play(&"guardia")
