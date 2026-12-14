extends CharacterBody2D

#const  = preload("res://sonidos/sonidos_combate.gd")
#const  = preload("res://sonidos/descabezado_puno.wav")
#const  = preload("res://sonidos/descabezado_patada.wav")
#const  = preload("res://sonidos/descabezado_dano.wav")
#const  = preload("res://sonidos/descabezado_dash.wav")


@export var Sonidos:Script
@export var SFX_PUNO:AudioStream
@export var SFX_PATADA:AudioStream
@export var SFX_DANO:AudioStream
@export var SFX_DASH:AudioStream




const VELOCIDAD := 250.0
const FUERZA_SALTO := -430.0
const GRAVEDAD := 980.0
const DISTANCIA_ATAQUE := 24.0

@onready var dash = $Dash
@onready var sprite: AnimatedSprite2D = $personaje
@onready var area_ataque: Area2D = $area_de_ataque
@onready var forma_ataque: CollisionShape2D = $area_de_ataque/CollisionShape2D

var animacion_reposo: StringName = &"default"
var atacando := false
var recibiendo_dano := false
var impacto_pendiente := false
var animacion_ataque: StringName = &"ataque"


func _ready() -> void:
	add_to_group(&"jugador")
	GameState.player_damaged.connect(_al_recibir_dano)
	if sprite.sprite_frames.has_animation(&"idle"):
		animacion_reposo = &"idle"

	sprite.frame_changed.connect(_al_cambiar_fotograma)
	sprite.animation_finished.connect(_al_terminar_animacion)


func _physics_process(delta: float) -> void:
	var izquierda := Input.is_action_pressed("mover_izquierda")
	var derecha := Input.is_action_pressed("mover_derecha") or Input.is_physical_key_pressed(KEY_D)
	var direccion := int(derecha) - int(izquierda)
	velocity.x = direccion * VELOCIDAD

	var ya_en_dash: bool = dash.en_curso()
	if direccion != 0 and not atacando and not recibiendo_dano and not ya_en_dash:
		sprite.flip_h = direccion < 0
		area_ataque.position.x = -DISTANCIA_ATAQUE if sprite.flip_h else DISTANCIA_ATAQUE

	if dash.procesar(delta, sprite.flip_h, not atacando and not recibiendo_dano):
		if not ya_en_dash:
			Sonidos.reproducir(self, SFX_DASH, -7.0)
		if not recibiendo_dano:
			sprite.play(&"dash")
		return

	if not is_on_floor():
		velocity.y += GRAVEDAD * delta
	elif Input.is_action_just_pressed("saltar"):
		velocity.y = FUERZA_SALTO

	move_and_slide()

	if recibiendo_dano:
		return

	if impacto_pendiente:
		impacto_pendiente = false
		Sonidos.reproducir(self, SFX_PUNO if animacion_ataque == &"ataque" else SFX_PATADA, -8.0)
		atacar()

	if not atacando:
		if Input.is_action_just_pressed("atacar"):
			_iniciar_ataque(&"ataque")
		elif Input.is_action_just_pressed("patear"):
			_iniciar_ataque(&"patada_suelo" if is_on_floor() else &"patada_aire")

	if not atacando:
		if is_on_floor():
			sprite.play(&"correr" if direccion != 0 else animacion_reposo)
		elif velocity.y < 0.0:
			sprite.play(&"salto")
		else:
			sprite.play(&"caida")


func _iniciar_ataque(animacion: StringName) -> void:
	animacion_ataque = animacion
	atacando = true
	sprite.play(animacion)
	sprite.set_frame_and_progress(0, 0.0)


func _al_cambiar_fotograma() -> void:
	if atacando and sprite.animation == animacion_ataque and sprite.frame == 1:
		impacto_pendiente = true


func _al_terminar_animacion() -> void:
	if sprite.animation == &"dano":
		recibiendo_dano = false
	elif atacando and sprite.animation == animacion_ataque:
		atacando = false


func _al_recibir_dano(_cantidad: int, vida_restante: int) -> void:
	Sonidos.reproducir(self, SFX_DANO)
	if vida_restante <= 0:
		return

	atacando = false
	impacto_pendiente = false
	recibiendo_dano = true
	sprite.play(&"dano")
	sprite.set_frame_and_progress(0, 0.0)
	$DestelloDano.call(&"activar")


func atacar() -> void:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma_ataque.shape
	consulta.transform = forma_ataque.global_transform
	consulta.exclude = [get_rid()]
	var dano_golpe := GameState.damage

	if animacion_ataque == &"patada_suelo":
		_configurar_area_patada(consulta, Vector2(33.0, 10.0), Vector2(38.0, 22.0))
		dano_golpe = GameState.damage + 1
	elif animacion_ataque == &"patada_aire":
		_configurar_area_patada(consulta, Vector2(32.0, 25.0), Vector2(38.0, 30.0))
		dano_golpe = GameState.damage + 1

	var objetivos_golpeados: Array[Node2D] = []
	for resultado in get_world_2d().direct_space_state.intersect_shape(consulta):
		var objetivo := resultado["collider"] as Node2D
		if objetivo != null and objetivo.has_method("recibir_golpe") and not objetivos_golpeados.has(objetivo):
			objetivos_golpeados.append(objetivo)
			objetivo.call("recibir_golpe", dano_golpe)
			_camera_shake(dano_golpe * 10.0)

func _configurar_area_patada(
	consulta: PhysicsShapeQueryParameters2D, centro: Vector2, tamano: Vector2
) -> void:
	var rectangulo := RectangleShape2D.new()
	rectangulo.size = tamano
	if sprite.flip_h:
		centro.x = -centro.x

	consulta.shape = rectangulo
	consulta.transform = global_transform.translated_local(centro)

func _camera_shake(strength: float, duration: float = 0.2) -> void:
	var camara := get_viewport().get_camera_2d()
	if camara == null:
		return
	var tiempo := 0.0
	while tiempo < duration:
		var fuerza = strength * (1.0 - tiempo / duration)
		camara.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * fuerza
		
		await get_tree().process_frame
		
		tiempo += get_process_delta_time()
	camara.offset = Vector2.ZERO
