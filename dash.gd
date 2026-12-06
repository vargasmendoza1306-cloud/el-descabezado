extends Node

const VELOCIDAD_DASH := 480.0
const DURACION_DASH := 0.14
const RECARGA_DASH := 0.7

@onready var jugador := get_parent() as CharacterBody2D

var tiempo_restante := 0.0
var recarga_restante := 0.0
var usado_en_el_aire := false
var sentido := 1.0
var espacio_anterior := false


func en_curso() -> bool:
	return tiempo_restante > 0.0


func procesar(delta: float, mira_izquierda: bool, puede_iniciar: bool) -> bool:
	var espacio := Input.is_physical_key_pressed(KEY_SPACE)
	var pulso_dash := espacio and not espacio_anterior
	espacio_anterior = espacio

	if not GameState.can_use_dash():
		tiempo_restante = 0.0
		recarga_restante = 0.0
		usado_en_el_aire = false
		return false

	recarga_restante = maxf(0.0, recarga_restante - delta)
	var en_suelo := jugador.is_on_floor()

	if en_suelo:
		usado_en_el_aire = false

	if not en_curso():
		if not puede_iniciar or recarga_restante > 0.0:
			return false
		if not pulso_dash or (not en_suelo and usado_en_el_aire):
			return false

		sentido = -1.0 if mira_izquierda else 1.0
		tiempo_restante = DURACION_DASH
		recarga_restante = RECARGA_DASH
		usado_en_el_aire = not en_suelo

	var paso := minf(tiempo_restante, delta)
	jugador.velocity = Vector2(sentido * VELOCIDAD_DASH * paso / delta, 0.0)
	jugador.move_and_slide()
	tiempo_restante = maxf(0.0, tiempo_restante - delta)

	if jugador.is_on_wall():
		tiempo_restante = 0.0

	return true
