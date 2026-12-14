extends CharacterBody2D

const VELOCIDAD := 180.0
const FUERZA_SALTO := -360.0
const GRAVEDAD := 980.0
const DISTANCIA_ATAQUE := 24.0

@onready var sprite: AnimatedSprite2D = $personaje
@onready var area_ataque: Area2D = $area_de_ataque
@onready var forma_ataque: CollisionShape2D = $area_de_ataque/CollisionShape2D
@onready var dash = $Dash

var animacion_reposo: StringName = &"default"
var atacando := false
var impacto_pendiente := false


func _ready() -> void:
	GameState.player_damaged.connect(_al_recibir_dano)
	add_to_group("jugador")
	if sprite.sprite_frames.has_animation(&"idle"):
		animacion_reposo = &"idle"

	sprite.frame_changed.connect(_al_cambiar_fotograma)
	sprite.animation_finished.connect(_al_terminar_animacion)


func _physics_process(delta: float) -> void:
	var izquierda := Input.is_action_pressed("mover_izquierda")
	var derecha := Input.is_action_pressed("mover_derecha") or Input.is_physical_key_pressed(KEY_D)
	var direccion := int(derecha) - int(izquierda)
	velocity.x = direccion * VELOCIDAD

	if direccion != 0 and not atacando and not dash.en_curso():
		sprite.flip_h = direccion < 0
		area_ataque.position.x = -DISTANCIA_ATAQUE if sprite.flip_h else DISTANCIA_ATAQUE
	if dash.procesar(delta, sprite.flip_h, not atacando):
		sprite.play(&"dash")
		return
		
	if not is_on_floor():
		velocity.y += GRAVEDAD * delta
	elif Input.is_action_just_pressed("saltar"):
		velocity.y = FUERZA_SALTO

	move_and_slide()

	if impacto_pendiente:
		impacto_pendiente = false
		atacar()

	if not atacando and Input.is_action_just_pressed("atacar"):
		atacando = true
		sprite.play(&"ataque")
		sprite.set_frame_and_progress(0, 0.0)

	if not atacando:
		if is_on_floor():
			sprite.play(&"correr" if direccion != 0 else animacion_reposo)
		elif velocity.y < 0.0:
			sprite.play(&"salto")
		else:
			sprite.play(&"caida")


func _al_cambiar_fotograma() -> void:
	if atacando and sprite.animation == &"ataque" and sprite.frame == 1:
		impacto_pendiente = true


func _al_terminar_animacion() -> void:
	if sprite.animation == &"ataque":
		atacando = false


func atacar() -> void:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma_ataque.shape
	consulta.transform = forma_ataque.global_transform
	consulta.exclude = [get_rid()]

	var objetivos_golpeados: Array[Node2D] = []
	for resultado in get_world_2d().direct_space_state.intersect_shape(consulta):
		var objetivo := resultado["collider"] as Node2D
		if objetivo != null and objetivo.has_method("recibir_golpe") and not objetivos_golpeados.has(objetivo):
			objetivos_golpeados.append(objetivo)
			objetivo.call("recibir_golpe", 1)
			
func _al_recibir_dano(_cantidad: int, vida_restante: int) -> void:
	if vida_restante > 0:
		$DestelloDano.call(&"activar")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_H:
			GameState.take_damage(1)
