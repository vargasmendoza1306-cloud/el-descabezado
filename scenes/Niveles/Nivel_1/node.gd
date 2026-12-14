extends Node

signal nivel_completado
@export var efecto1: AudioStreamPlayer
@onready var mapa := get_parent()
var jugador: CharacterBody2D
var meta: Label
var terminado := false
var guia := 0.0
var encuentro := false

func _ready() -> void:
	if mapa is Control:
		set_physics_process(false)
		return
	jugador = mapa.get_node("descabezado")
	meta = Label.new()
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.position = Vector2(166,14)
	meta.size = Vector2(840,56)
	meta.add_theme_constant_override("outline_size",6)
	meta.add_theme_color_override("font_outline_color",Color.BLACK)
	mapa.get_node("HUD").add_child(meta)
	if has_node("GuardianDelCamino"):
		$GuardianDelCamino.fragmento_recogido.connect($GuardianDelCamino.queue_free)
	if has_node("Eco"):
		$Sereno.derrotado.connect(func(): GameState.heal(GameState.max_hp))
		$Eco.derrotado.connect(func(): GameState.heal(GameState.max_hp))
	call_deferred("orientar")

func orientar() -> void:
	if not is_instance_valid(jugador):
		return
	var objetivo: Node2D
	var texto := ""
	if mapa.name == &"Nivel1" and not GameState.first_memory_completed:
		objetivo = mapa.get_node("FragmentoHerraduras")
		texto = "Recoge la herradura"
	elif encuentro:
		objetivo = mapa.get_node("Rosa")
		texto = "Acércate a la mujer de Santa Rosa"
		if objetivo.iniciado:
			meta.hide()
			mapa.get_node("HUD").hide()
			return
	else:
		for nodo in get_children():
			if nodo is CharacterBody2D and (not objetivo or nodo.position.distance_to(jugador.position) < objetivo.position.distance_to(jugador.position)):
				objetivo = nodo
		if objetivo:
			texto = "Derrota a los enemigos"
			if objetivo.name == &"Vigia":
				texto = "Salta sobre el Vigía y golpéalo por detrás"
			if objetivo.has_signal("fragmento_recogido"):
				texto = "Golpea al Guardián cuando descanse"
			if objetivo.has_signal("fragmento_recogido") and objetivo.vida == 0:
				texto = "Recoge el recuerdo del Guardián"
	if not objetivo:
		meta.text = "Camino despejado"
		return
	if objetivo.name in [&"SombraAlta", &"FaroleroAlto"]:
		if jugador.position.y > 600:
			meta.text = "Salta por las plataformas  " + ("→" if jugador.position.x < 1810 else ("←" if jugador.position.x > 1920 else "↑")) + "\nW  Saltar   ·   Arriba ve a la " + ("izquierda" if objetivo.name == &"SombraAlta" else "derecha")
			return
		texto = "Derrota a la Sombra del balcón" if objetivo.name == &"SombraAlta" else "Derrota al Farolero Errante"
	var dx := objetivo.global_position.x - jugador.global_position.x
	var flecha := " ←" if dx < -45 else (" →" if dx > 45 else "")
	var teclas := "A / D  Mover     W  Saltar     J  Puño     K  Patada"
	if GameState.can_use_dash():
		teclas += "     Espacio  Dash"
	if mapa.name == &"Plaza":
		teclas = "A / D  Galopar     W  Saltar     Mantén J para embestir" if not encuentro else ""
	if objetivo.name == &"Eco" and objetivo.segunda:
		texto = "Salta la marca roja (W) y embiste al Eco cuando frene (J)"
		teclas = "Durante la carga fantasmal es invulnerable"
	meta.text = texto + flecha + "\n" + teclas

func _physics_process(delta: float) -> void:
	if terminado or GameState.hp <= 0:
		return
	guia -= delta
	if guia <= 0:
		orientar()
		guia = 0.15
	if mapa.name == &"Nivel1" and jugador.position.y > 435:
		jugador.position = Vector2(1868,329)
		jugador.velocity = Vector2.ZERO
	if jugador.position.y > 920 or jugador.position.x < 0 or jugador.position.x > 2360:
		jugador.position = Vector2(1868,329) if mapa.name == &"Nivel1" else Vector2(903,760)
		jugador.velocity = Vector2.ZERO
		GameState.take_damage(1)
		return
	for rival in get_children():
		if rival is CharacterBody2D and rival.get("vida") != 0:
			if rival.position.y > 930 or rival.position.x < 0 or rival.position.x > 2350:
				rival.position = Vector2(1270,338) if mapa.name == &"Nivel1" else Vector2(1530,765)
				rival.velocity = Vector2.ZERO
	if encuentro or (mapa.name == &"Nivel1" and not GameState.first_memory_completed):
		return
	for nodo in get_children():
		if nodo is CharacterBody2D:
			return
	if not Dialogos.actual.is_empty() or not Dialogos.cola.is_empty():
		return
	if mapa.name == &"Plaza":
		reencuentro()
	else:
		finalizar()

func reencuentro() -> void:
	encuentro = true
	var pie = preload("res://scenes/Extras/descabezado.tscn").instantiate()
	pie.position = Vector2(1400,776)
	jugador.remove_from_group("jugador")
	mapa.add_child(pie)
	jugador.get_node("Camera2D").reparent(pie,false)
	jugador.queue_free()
	jugador = pie
	var rosa = preload("res://Assets/Sprites/Personajes/mujer_santa_rosa/rosa.tscn").instantiate()
	rosa.position = Vector2(1640,825)
	rosa.name = "Rosa"
	mapa.add_child(rosa)
	rosa.encuentro_terminado.connect(finalizar)

func finalizar() -> void:
	terminado = true
	if efecto1:
		efecto1.play()
	await get_tree().create_timer(1.1).timeout
	nivel_completado.emit()
