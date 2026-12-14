extends CharacterBody2D

#const Sonidos = preload("res://sonidos/sonidos_combate.gd")
#const SFX_ARANA = preload("res://sonidos/sombra_arana.wav")
#const SFX_DANO = preload("res://sonidos/sombra_dano.wav")
#const SFX_MUERTE = preload("res://sonidos/sombra_muerte.wav")


@export var Sonidos:Script
@export var SFX_ARANA:AudioStream
@export var SFX_DANO:AudioStream
@export var SFX_MUERTE:AudioStream


const GRAVEDAD := 980.0
const ALCANCE_GOLPE := 38.0
const TOLERANCIA_ALTURA := 20.0
const PAUSA_ENTRE_GOLPES := 0.65

@export_range(1, 99, 1) var vida_maxima: int = 2
@export_range(1, 99, 1) var dano: int = 1
@export_range(0, 999, 1) var experiencia: int = 25
@export var velocidad: float = 65.0
@export var distancia_deteccion: float = 160.0

@onready var vida: int = vida_maxima
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var colision: CollisionShape2D = $CollisionShape2D
@onready var area_ataque: Area2D = $area_de_ataque
@onready var forma_ataque: CollisionShape2D = $area_de_ataque/CollisionShape2D

var atacando := false
var recibiendo_dano := false
var muriendo := false
var impacto_pendiente := false
var pausa_restante := 0.0
var orientacion := 1.0


func _ready() -> void:
	sprite.frame_changed.connect(_al_cambiar_fotograma)
	sprite.animation_finished.connect(_al_terminar_animacion)
	sprite.play(&"reposo_sombra")


func _physics_process(delta: float) -> void:
	if muriendo:
		return

	pausa_restante = maxf(0.0, pausa_restante - delta)
	velocity.y += GRAVEDAD * delta

	velocity.x = 0.0
	if recibiendo_dano:
		move_and_slide()
		return

	var jugador := get_tree().get_first_node_in_group(&"jugador") as Node2D

	if impacto_pendiente:
		impacto_pendiente = false
		Sonidos.reproducir(self, SFX_ARANA, -6.0)
		var consulta := PhysicsShapeQueryParameters2D.new()
		consulta.shape = forma_ataque.shape
		consulta.transform = forma_ataque.global_transform
		consulta.exclude = [get_rid()]

		for resultado in get_world_2d().direct_space_state.intersect_shape(consulta):
			if resultado["collider"] == jugador:
				GameState.take_damage(dano)
				break

	if not atacando:
		if jugador != null:
			var diferencia := jugador.global_position - global_position
			if diferencia.length() <= distancia_deteccion:
				if absf(diferencia.x) > 0.1:
					orientacion = signf(diferencia.x)
					sprite.flip_h = orientacion < 0.0
					area_ataque.position.x = 40.0 * orientacion

				if absf(diferencia.x) > ALCANCE_GOLPE:
					velocity.x = orientacion * velocidad
				elif pausa_restante == 0.0 and is_on_floor() and _esta_al_alcance(diferencia):
					Dialogos.combate(self, "sombra")
					atacando = true
					sprite.play(&"ataque")
					sprite.set_frame_and_progress(0, 0.0)

		if not atacando:
			sprite.play(&"caminar" if velocity.x != 0.0 else &"reposo_sombra")

	move_and_slide()


func recibir_golpe(cantidad: int) -> void:
	if muriendo or cantidad <= 0:
		return

	vida = maxi(0, vida - cantidad)
	$BarraVida.call(&"actualizar", vida, vida_maxima)
	if vida > 0:
		Sonidos.reproducir(self, SFX_DANO)
		atacando = false
		impacto_pendiente = false
		recibiendo_dano = true
		sprite.play(&"dano")
		sprite.set_frame_and_progress(0, 0.0)
		$DestelloDano.call("activar")
	
	if vida == 0:
		Dialogos.recuerdo("sombra")
		muriendo = true
		recibiendo_dano = false
		atacando = false
		impacto_pendiente = false
		colision.set_deferred("disabled", true)
		var estado := get_node_or_null("/root/GameState")
		if estado != null:
			estado.call(&"add_exp", experiencia)

		Sonidos.reproducir(self, SFX_MUERTE)
		sprite.play(&"morir")


func _esta_al_alcance(diferencia: Vector2) -> bool:
	return absf(diferencia.x) <= ALCANCE_GOLPE and absf(diferencia.y) <= TOLERANCIA_ALTURA


func _al_cambiar_fotograma() -> void:
	if atacando and sprite.animation == &"ataque" and sprite.frame == 1:
		impacto_pendiente = true


func _al_terminar_animacion() -> void:
	if sprite.animation == &"morir":
		queue_free()
	elif sprite.animation == &"dano":
		recibiendo_dano = false
	elif sprite.animation == &"ataque":
		atacando = false
		pausa_restante = PAUSA_ENTRE_GOLPES
