extends Area2D

signal encuentro_terminado
@onready var sprite := $personaje as AnimatedSprite2D
var iniciado := false
var protagonista: CharacterBody2D

func _ready() -> void:
	sprite.play("reposo")
	body_entered.connect(encontrar)
	sprite.animation_finished.connect(seguir)

func encontrar(cuerpo: Node2D) -> void:
	if iniciado or not cuerpo.is_in_group("jugador"):
		return
	iniciado = true
	protagonista = cuerpo
	protagonista.set_physics_process(false)
	protagonista.velocity = Vector2.ZERO
	protagonista.get_node("personaje").play("default")
	protagonista.get_node("personaje").flip_h = cuerpo.global_position.x > global_position.x
	sprite.flip_h = cuerpo.global_position.x > global_position.x
	sprite.play("sorpresa")

func seguir() -> void:
	match sprite.animation:
		&"sorpresa": sprite.play("reconocimiento")
		&"reconocimiento": sprite.play("extender_mano")
		&"extender_mano":
			sprite.play("hablar")
			
			while not Dialogos.cola.is_empty() or not Dialogos.actual.is_empty():
				await get_tree().process_frame
				
			Dialogos.decir("puerta", self, "Mujer de Santa Rosa", 84, "Reconocería esas herraduras en cualquier lugar.")
			Dialogos.recordar("regreso", "¿Todavía me recuerdas?")
			Dialogos.decir("abrazo", self, "Mujer de Santa Rosa", 84, "Nunca dejé de esperarte.")
			while not Dialogos.cola.is_empty() or not Dialogos.actual.is_empty():
				await get_tree().process_frame
			if is_instance_valid(protagonista):
				protagonista.get_node("personaje").hide()
			sprite.play("abrazo_final")
		&"abrazo_final": encuentro_terminado.emit()
