extends Node2D

const FPS_ONDA := 18.0
const VELOCIDAD := 205.0
const DISTANCIA_MAXIMA := 155.0
const MASCARA_PISO := 1

var sentido := 1.0
var dano := 1
var distancia_recorrida := 0.0
var origen_x := 0.0
var origen_rid: RID
var impacto_realizado := false
var tiempo := 0.0
@onready var forma_impacto: CollisionShape2D = $AreaAtaque/CollisionShape2D
@onready var efecto: Sprite2D = $Efecto


func iniciar(origen: Vector2, hacia_izquierda: bool, cantidad: int, rid_vigia: RID) -> void:
	sentido = -1.0 if hacia_izquierda else 1.0
	dano = cantidad
	origen_x = origen.x
	origen_rid = rid_vigia
	global_position = origen + Vector2(sentido * 12.0, 0.0)
	efecto.flip_h = hacia_izquierda
	z_index = 2


func _physics_process(delta: float) -> void:
	var jugador := get_tree().get_first_node_in_group(&"jugador") as CollisionObject2D
	var excluir_piso: Array[RID] = [origen_rid]
	if jugador != null:
		excluir_piso.append(jugador.get_rid())

	var paso := minf(VELOCIDAD * delta, DISTANCIA_MAXIMA - distancia_recorrida)
	var siguiente_x := global_position.x + paso * sentido
	var espacio := get_world_2d().direct_space_state
	var altura_pared := global_position.y - 6.0
	var rayo_pared := PhysicsRayQueryParameters2D.create(
		Vector2(global_position.x, altura_pared), Vector2(siguiente_x, altura_pared),
		MASCARA_PISO, excluir_piso
	)
	if not espacio.intersect_ray(rayo_pared).is_empty():
		queue_free()
		return

	var rayo_piso := PhysicsRayQueryParameters2D.create(
		Vector2(siguiente_x, global_position.y - 12.0), Vector2(siguiente_x, global_position.y + 18.0),
		MASCARA_PISO, excluir_piso
	)
	var suelo := espacio.intersect_ray(rayo_piso)
	if suelo.is_empty() or Vector2(suelo["normal"]).dot(Vector2.UP) < 0.5:
		queue_free()
		return

	var punto_piso: Vector2 = suelo["position"]
	global_position = punto_piso
	distancia_recorrida += paso
	tiempo += delta
	_intentar_golpe(jugador, espacio)
	efecto.frame = int(tiempo * FPS_ONDA) % efecto.hframes

	if distancia_recorrida >= DISTANCIA_MAXIMA:
		queue_free()


func _intentar_golpe(jugador: CollisionObject2D, espacio: PhysicsDirectSpaceState2D) -> void:
	if impacto_realizado or jugador == null:
		return
	if (jugador.global_position.x - origen_x) * sentido < 0.0:
		return

	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma_impacto.shape
	consulta.transform = forma_impacto.global_transform
	consulta.collision_mask = jugador.collision_layer
	consulta.exclude = [origen_rid]

	for contacto in espacio.intersect_shape(consulta):
		if contacto["collider"] == jugador:
			impacto_realizado = true
			var estado := get_node_or_null("/root/GameState")
			if estado != null:
				estado.call(&"take_damage", dano)
			return
