extends CharacterBody2D

const Sonidos = preload("res://sonidos/sonidos_combate.gd")
const CADENA = preload("audio/aviso_cadena.wav")
const AIRE = preload("audio/barrido_aire.wav")
const IMPACTO = preload("audio/impacto.wav")
const GANCHO = preload("audio/recuperacion_gancho.wav")
const DANO = preload("audio/recibir_dano.wav")
const DERROTA = preload("audio/derrota.wav")
const PASO_01 = preload("audio/paso_01.wav")
const PASO_02 = preload("audio/paso_02.wav")

enum Estado { REPOSO, CAMINAR, AVISO, BARRIDO, RECUPERACION, DANO, DERROTA }

@export_range(1, 100) var vida_maxima := 8
@export var experiencia := 20
@export var velocidad := 64.0
@export var distancia_deteccion := 200.0
@export var alcance_inicio := 57.0
@export var dano_ataque := 1

@onready var personaje: AnimatedSprite2D = $personaje
@onready var area_de_ataque: Area2D = $area_de_ataque
@onready var forma_ataque: CollisionShape2D = $area_de_ataque/CollisionShape2D
@onready var base_ataque: Vector2 = area_de_ataque.position
@onready var vida := vida_maxima

var estado := Estado.REPOSO
var direccion := 1.0
var impacto_aplicado := false
var ataque_activo := false


func _ready() -> void:
	personaje.animation_finished.connect(_al_terminar_animacion)
	personaje.frame_changed.connect(_al_cambiar_fotograma)
	personaje.play(&"reposo")


func _physics_process(delta: float) -> void:
	if estado == Estado.DERROTA:
		return
	var jugador := get_tree().get_first_node_in_group(&"jugador") as CharacterBody2D
	velocity.x = 0.0
	velocity.y += 980.0 * delta

	if estado in [Estado.REPOSO, Estado.CAMINAR]:
		_decidir_movimiento(jugador)
	move_and_slide()

	if ataque_activo and not impacto_aplicado and is_instance_valid(jugador) and GameState.hp > 0:
		_comprobar_impacto(jugador)


func _decidir_movimiento(jugador: CharacterBody2D) -> void:
	if jugador == null or GameState.hp <= 0 or not is_on_floor():
		_cambiar_estado(Estado.REPOSO, &"reposo")
		return
	var diferencia := jugador.global_position - global_position
	if absf(diferencia.x) > distancia_deteccion or absf(diferencia.y) > 85.0:
		_cambiar_estado(Estado.REPOSO, &"reposo")
		return

	if absf(diferencia.x) > 3.0:
		direccion = signf(diferencia.x)
	personaje.flip_h = direccion < 0.0
	area_de_ataque.position.x = absf(base_ataque.x) * direccion
	if absf(diferencia.x) <= alcance_inicio:
		impacto_aplicado = false
		Dialogos.combate(self, "farolero")
		_cambiar_estado(Estado.AVISO, &"aviso")
	else:
		velocity.x = velocidad * direccion
		_cambiar_estado(Estado.CAMINAR, &"caminar")


func _cambiar_estado(siguiente: Estado, animacion: StringName) -> void:
	if estado == siguiente:
		return
	estado = siguiente
	_activar_area(false)
	personaje.play(animacion)
	personaje.set_frame_and_progress(0, 0.0)


func _activar_area(activa: bool) -> void:
	ataque_activo = activa
	forma_ataque.set_deferred(&"disabled", not activa)


func _al_cambiar_fotograma() -> void:
	var frame := personaje.frame
	match estado:
		Estado.CAMINAR:
			if frame == 0 or frame == 2:
				Sonidos.reproducir(self, PASO_01 if frame == 0 else PASO_02, -12)
		Estado.AVISO:
			if frame == 2:
				Sonidos.reproducir(self, CADENA, -6)
		Estado.BARRIDO:
			_activar_area(frame == 1 or frame == 2)
		Estado.RECUPERACION:
			if frame == 1:
				Sonidos.reproducir(self, GANCHO, -8)


func _al_terminar_animacion() -> void:
	match estado:
		Estado.AVISO:
			_cambiar_estado(Estado.BARRIDO, &"barrido")
			Sonidos.reproducir(self, AIRE, -7)
		Estado.BARRIDO:
			_cambiar_estado(Estado.RECUPERACION, &"recuperacion")
		Estado.RECUPERACION, Estado.DANO:
			_cambiar_estado(Estado.REPOSO, &"reposo")
		Estado.DERROTA:
			queue_free()


func _comprobar_impacto(jugador: CharacterBody2D) -> void:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma_ataque.shape
	consulta.transform = forma_ataque.global_transform
	consulta.collision_mask = area_de_ataque.collision_mask
	consulta.exclude = [get_rid()]
	for contacto in get_world_2d().direct_space_state.intersect_shape(consulta):
		if contacto["collider"] == jugador:
			impacto_aplicado = true
			GameState.take_damage(dano_ataque)
			Sonidos.reproducir(self, IMPACTO, -4)
			return


func recibir_golpe(cantidad: int) -> void:
	if cantidad <= 0 or vida <= 0:
		return
	vida = maxi(0, vida - cantidad)
	$BarraVida.actualizar(vida, vida_maxima)
	$DestelloDano.activar()
	if vida == 0:
		Dialogos.recuerdo("farolero")
		_cambiar_estado(Estado.DERROTA, &"derrota")
		$area_de_colision.set_deferred(&"disabled", true)
		GameState.add_exp(experiencia)
		Sonidos.reproducir(self, DERROTA, -4)
		return

	Sonidos.reproducir(self, DANO, -7)
	# La recuperación conserva su duración aunque reciba varios golpes.
	if estado == Estado.RECUPERACION:
		return
	if estado == Estado.DANO:
		personaje.set_frame_and_progress(0, 0.0)
	else:
		_cambiar_estado(Estado.DANO, &"recibir_dano")
