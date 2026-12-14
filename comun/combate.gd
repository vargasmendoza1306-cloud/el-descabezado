extends CharacterBody2D

const Sonido = preload("res://comun/sonidos.gd")
@onready var sprite: AnimatedSprite2D = $personaje
var frente := 1.0
var golpeados := []

func mirar(lado: float) -> void:
	if lado == 0:
		return
	frente = signf(lado)
	sprite.flip_h = frente < 0
	for zona in get_children():
		if zona is Area2D:
			zona.scale = Vector2(frente, 1)

func tocar(zona: Area2D, dano: int, del_jugador := false) -> void:
	var forma: CollisionShape2D = zona.get_node("Forma")
	if forma.disabled:
		return
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma.shape
	consulta.transform = forma.global_transform
	consulta.collision_mask = zona.collision_mask
	consulta.exclude = [get_rid()]
	for contacto in get_world_2d().direct_space_state.intersect_shape(consulta):
		var cuerpo = contacto.collider
		if cuerpo in golpeados:
			continue
		if del_jugador and cuerpo.has_method("recibir_golpe"):
			golpeados.append(cuerpo)
			cuerpo.recibir_golpe(dano)
		elif not del_jugador and cuerpo.is_in_group("jugador"):
			if cuerpo.has_method("en_carga") and cuerpo.en_carga():
				continue
			golpeados.append(cuerpo)
			GameState.take_damage(dano)

func mover(delta: float) -> void:
	velocity.y += 980 * delta
	move_and_slide()
