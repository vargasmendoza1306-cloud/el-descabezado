@tool
extends CharacterBody2D

signal derrotado
signal fragmento_recogido

const Sonidos = preload("res://sonidos/sonidos_combate.gd")
#const AVISO = preload("res://guardian_camino/aviso.wav")
#const RASPADO = preload("res://guardian_camino/raspado.wav")
#const IMPACTO = preload("res://guardian_camino/impacto.wav")
#const CRISTAL = preload("res://guardian_camino/cristal.wav")
#const FAROL = preload("res://guardian_camino/farol.wav")
#const EMBESTIDA = preload("res://guardian_camino/embestida.wav")
#const MARCA = preload("res://guardian_camino/marca.wav")
#const BLOQUEO = preload("res://guardian_camino/bloqueo.wav")
#const DANO = preload("res://guardian_camino/dano.wav")
#const PASO = preload("res://guardian_camino/paso.wav")


@export var AVISO: AudioStream
@export var RASPADO: AudioStream
@export var IMPACTO: AudioStream
@export var CRISTAL: AudioStream
@export var FAROL: AudioStream
@export var EMBESTIDA: AudioStream
@export var MARCA: AudioStream
@export var BLOQUEO: AudioStream
@export var DANO: AudioStream
@export var PASO: AudioStream








const AMBAR := Color("#ffb458")
const CLIPS_ATAQUE := ["barrido", "embestida", "barrido_doble", "camino_marcado"]
const FUEGO := Color("#ff7353")

enum Estado { GUARDIA, AVISO, GOLPE, RECUPERACION, TRANSICION, CAIDA, FRAGMENTO, RECOGIDO }
enum Ataque { BARRIDO, EMBESTIDA, DOBLE, MARCAS }

@export_range(2, 100) var vida_maxima := 28
@export var experiencia := 65

@onready var animacion: AnimatedSprite2D = $Animacion
@onready var vida := vida_maxima
var fase := 1
var estado := Estado.GUARDIA
var ataque := Ataque.BARRIDO
var reloj := 0.0
var turno := 0
var frente := 1.0
var golpeado := false
var marca := -1
var segundo_golpe := false
var marcas: Array[Vector2] = []
var golpe_rect := Rect2()
var destello := 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	reloj += delta
	destello = maxf(0.0, destello - delta)
	var jugador := get_tree().get_first_node_in_group(&"jugador") as CharacterBody2D
	if jugador != null and not jugador in get_collision_exceptions():
		add_collision_exception_with(jugador)
	if estado >= Estado.FRAGMENTO:
		if estado == Estado.FRAGMENTO and jugador != null and jugador.global_position.distance_to(global_position + Vector2(0, -30)) < 56.0 and GameState.hp > 0:
			_entrar(Estado.RECOGIDO)
			Sonidos.reproducir(self, FAROL)
			fragmento_recogido.emit()
		_actualizar_animacion()
		queue_redraw()
		return

	velocity.x = 0.0
	velocity.y += 980.0 * delta
	if estado == Estado.GOLPE and ataque == Ataque.EMBESTIDA:
		velocity.x = frente * (410.0 if fase == 1 else 470.0)
	elif estado == Estado.GUARDIA and jugador != null and GameState.hp > 0 and is_on_floor():
		var distancia := jugador.global_position.x - global_position.x
		if absf(distancia) > 120.0 and absf(distancia) < 440.0:
			frente = signf(distancia)
			velocity.x = frente * 62.0
	if estado != Estado.CAIDA:
		move_and_slide()

	match estado:
		Estado.GUARDIA:
			if jugador != null and GameState.hp > 0 and is_on_floor() and absf(jugador.global_position.x - global_position.x) < 440.0 and reloj >= 0.6:
				_elegir(jugador)
		Estado.AVISO:
			if reloj >= _duracion_aviso():
				_entrar(Estado.GOLPE)
				match ataque:
					Ataque.EMBESTIDA: Sonidos.reproducir(self, EMBESTIDA)
					Ataque.MARCAS: Sonidos.reproducir(self, PASO)
					_: Sonidos.reproducir(self, IMPACTO)
		Estado.GOLPE:
			_ejecutar(jugador)
		Estado.RECUPERACION:
			if reloj >= (1.42 if fase == 1 else 1.23):
				_entrar(Estado.GUARDIA)
		Estado.TRANSICION:
			if reloj >= 1.25:
				_entrar(Estado.GUARDIA)
		Estado.CAIDA:
			if reloj >= 1.05:
				Sonidos.reproducir(self, FAROL)
				_entrar(Estado.FRAGMENTO)
				derrotado.emit()
	_actualizar_animacion()
	queue_redraw()


func _entrar(nuevo: Estado) -> void:
	estado = nuevo
	reloj = 0.0
	golpe_rect = Rect2()


func _elegir(jugador: CharacterBody2D) -> void:
	var distancia := jugador.global_position.x - global_position.x
	frente = -1.0 if distancia < 0.0 else 1.0
	if fase == 1:
		ataque = Ataque.BARRIDO if absf(distancia) <= 108.0 and turno % 2 == 0 else Ataque.EMBESTIDA
	else:
		var patron := [Ataque.DOBLE, Ataque.MARCAS, Ataque.EMBESTIDA]
		ataque = patron[turno % patron.size()]
		if ataque == Ataque.DOBLE and absf(distancia) > 128.0:
			ataque = Ataque.EMBESTIDA
	turno += 1
	golpeado = false
	segundo_golpe = false
	marca = -1
	marcas.clear()
	if ataque == Ataque.MARCAS:
		for distancia_marca in [60.0, 128.0, 196.0]:
			marcas.append(global_position + Vector2(frente * distancia_marca, 0))
	Dialogos.combate(self, "guardian")
	_entrar(Estado.AVISO)
	var aviso := RASPADO if ataque in [Ataque.BARRIDO, Ataque.DOBLE] else PASO
	Sonidos.reproducir(self, AVISO if ataque == Ataque.MARCAS else aviso)


func _duracion_aviso() -> float:
	match ataque:
		Ataque.EMBESTIDA: return 0.70
		Ataque.MARCAS: return 0.86
		_: return 0.56


func _ejecutar(jugador: CharacterBody2D) -> void:
	golpe_rect = Rect2()
	match ataque:
		Ataque.BARRIDO:
			golpe_rect = _al_frente(93.0, 24.0)
			if reloj >= 0.20:
				_entrar(Estado.RECUPERACION)
		Ataque.EMBESTIDA:
			golpe_rect = _al_frente(44.0, 43.0)
			if reloj >= 0.50 or is_on_wall():
				_entrar(Estado.RECUPERACION)
		Ataque.DOBLE:
			if reloj < 0.19:
				golpe_rect = _al_frente(93.0, 24.0)
			elif reloj >= 0.60:
				if not segundo_golpe:
					segundo_golpe = true
					Sonidos.reproducir(self, IMPACTO)
				golpe_rect = _al_frente(73.0, 78.0)
			elif not segundo_golpe and reloj - get_physics_process_delta_time() < 0.19:
				Sonidos.reproducir(self, AVISO)
			if reloj >= 0.80:
				_entrar(Estado.RECUPERACION)
		Ataque.MARCAS:
			var indice := int(reloj / 0.32)
			if indice >= marcas.size():
				_entrar(Estado.RECUPERACION)
				return
			if indice != marca:
				marca = indice
				Sonidos.reproducir(self, MARCA, -6.0)
			if fmod(reloj, 0.32) < 0.17:
				golpe_rect = Rect2(to_local(marcas[indice]) - Vector2(22, 54), Vector2(44, 54))

	if not golpeado and jugador != null and GameState.hp > 0 and golpe_rect.has_area():
		_aplicar_golpe(jugador)


func _al_frente(ancho: float, alto: float) -> Rect2:
	return Rect2(0.0 if frente > 0.0 else -ancho, -alto, ancho, alto)


func _aplicar_golpe(jugador: CharacterBody2D) -> void:
	var forma := RectangleShape2D.new()
	forma.size = golpe_rect.size
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = forma
	consulta.transform = global_transform.translated_local(golpe_rect.get_center())
	consulta.collision_mask = jugador.collision_layer
	consulta.exclude = [get_rid()]
	for contacto in get_world_2d().direct_space_state.intersect_shape(consulta):
		if contacto["collider"] == jugador:
			golpeado = true
			GameState.take_damage(1)
			return


func recibir_golpe(cantidad: int) -> void:
	if cantidad <= 0 or vida <= 0 or GameState.hp <= 0:
		return
	if estado != Estado.RECUPERACION:
		if destello <= 0.0:
			Sonidos.reproducir(self, BLOQUEO, -8.0)
			destello = 0.12
		return

	vida = maxi(0, vida - cantidad)
	destello = 0.24
	Sonidos.reproducir(self, DANO, -6.0)
	if vida == 0:
		Dialogos.recuerdo("guardian")
		$Colision.set_deferred("disabled", true)
		_entrar(Estado.CAIDA)
		GameState.add_exp(experiencia)
		Sonidos.reproducir(self, IMPACTO)
	elif fase == 1 and vida * 2 <= vida_maxima:
		fase = 2
		turno = 0
		_entrar(Estado.TRANSICION)
		Sonidos.reproducir(self, CRISTAL)


func _actualizar_animacion() -> void:
	animacion.visible = estado < Estado.FRAGMENTO
	if not animacion.visible:
		return

	animacion.flip_h = frente < 0.0
	var clip := "reposo"
	var frame := int(reloj * 3.0) % 2
	if estado == Estado.GUARDIA and absf(velocity.x) > 1.0:
		clip = "caminar"
		frame = int(reloj * 8.0) % 4
	elif estado == Estado.CAIDA:
		clip = "derrota"
		frame = mini(int(reloj / 0.35), 2)
	elif estado in [Estado.RECUPERACION, Estado.TRANSICION] and destello > 0.0:
		clip = "recibir_dano"
		frame = 0 if destello > 0.12 else 1
	elif estado in [Estado.AVISO, Estado.GOLPE] or (estado == Estado.RECUPERACION and reloj < 0.24):
		var pose := _pose_ataque()
		clip = CLIPS_ATAQUE[pose.x]
		frame = int(pose.y)

	animacion.animation = StringName("fase_%02d_%s" % [fase, clip])
	animacion.frame = frame


func _pose_ataque() -> Vector2i:
	var frame := 0
	if estado == Estado.GOLPE:
		match ataque:
			Ataque.BARRIDO: frame = 1 if reloj < 0.09 else 2
			Ataque.EMBESTIDA: frame = 1 if reloj < 0.42 else 2
			Ataque.DOBLE:
				if reloj < 0.19:
					frame = 1
				elif reloj < 0.60:
					frame = 2
				else:
					frame = 3
			Ataque.MARCAS: frame = 2 if golpe_rect.has_area() else 1
	elif estado == Estado.RECUPERACION:
		frame = 3
	return Vector2i(ataque, frame)


func _draw() -> void:
	if Engine.is_editor_hint():
		return
	if estado >= Estado.FRAGMENTO:
		_dibujar_recuerdo()
		return
	_dibujar_avisos()
	if (turno > 0 and estado < Estado.CAIDA) or estado == Estado.TRANSICION:
		_dibujar_barra()


func _dibujar_avisos() -> void:
	if estado == Estado.AVISO:
		var progreso := reloj / _duracion_aviso()
		if ataque == Ataque.MARCAS:
			for i in marcas.size():
				var centro := to_local(marcas[i])
				draw_rect(Rect2(centro - Vector2(23, 5), Vector2(46, 5)), Color(AMBAR, 0.32 + progreso * 0.5))
				draw_line(centro, centro + Vector2(0, -10 - i * 5), AMBAR, 2)
		else:
			var ancho := 210.0 if ataque == Ataque.EMBESTIDA else 93.0
			draw_rect(_al_frente(ancho, 4), Color(AMBAR, 0.28 + progreso * 0.6))
	if golpe_rect.has_area():
		draw_rect(golpe_rect, Color(FUEGO, 0.23))
		draw_line(golpe_rect.position, Vector2(golpe_rect.end.x, golpe_rect.position.y), AMBAR, 3)


func _dibujar_barra() -> void:
	var fuente := ThemeDB.fallback_font
	var titulo := "Guardián del Camino"
	draw_string(fuente, Vector2(-fuente.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5, -167), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_rect(Rect2(-63, -156, 126, 9), Color("#181521"))
	draw_rect(Rect2(-61, -154, 122.0 * vida / vida_maxima, 5), AMBAR if fase == 1 else FUEGO)
	draw_line(Vector2(0, -156), Vector2(0, -147), Color("#181521"), 2)
	if estado == Estado.RECUPERACION:
		draw_string(fuente, Vector2(-53, -179), "Farol expuesto", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBAR)


func _dibujar_recuerdo() -> void:
	var fuente := ThemeDB.fallback_font
	if estado == Estado.FRAGMENTO:
		var centro := Vector2(0, -29 + sin(reloj * 4.0) * 5.0)
		draw_line(Vector2(-88, -1), Vector2(88, -1), Color(AMBAR, 0.55), 2)
		draw_circle(centro, 23, Color(AMBAR, 0.16))
		draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -14), centro + Vector2(9, 0), centro + Vector2(0, 12), centro + Vector2(-9, 0)]), AMBAR)
		draw_string(fuente, Vector2(-94, -58), "Recoge el fragmento de ruta", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBAR)
	elif reloj < 7.0:
		draw_string(fuente, Vector2(-126, -115), "Recuerdo: el camino a Santa Rosa", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, AMBAR)
