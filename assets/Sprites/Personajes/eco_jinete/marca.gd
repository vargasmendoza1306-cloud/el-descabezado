extends Node2D

const AVISO := 0.95
var espera := 0.0
var tiempo := 0.0
var activa := false
@onready var jefe = get_parent()

func activar() -> void:
	top_level = true
	activa = true
	espera = 0.65

func _physics_process(delta: float) -> void:
	if not activa or jefe.vida <= 0 or GameState.hp <= 0:
		hide()
		return
	espera -= delta
	if not visible:
		if espera <= 0 and is_instance_valid(jefe.objetivo) and absf(jefe.objetivo.global_position.x - jefe.global_position.x) < 450:
			global_position = Vector2(jefe.objetivo.global_position.x, jefe.global_position.y)
			tiempo = AVISO
			show()
			jefe.Sonido.reproducir(self, preload("res://sereno/campana.wav"))
	else:
		var anterior := tiempo
		tiempo -= delta
		if anterior > 0 and tiempo <= 0:
			jefe.Sonido.reproducir(self, preload("res://sonidos/vigia_temblor.wav"))
			var consulta := PhysicsShapeQueryParameters2D.new()
			consulta.shape = $Impacto/Forma.shape
			consulta.transform = $Impacto/Forma.global_transform
			consulta.collision_mask = $Impacto.collision_mask
			for hit in get_world_2d().direct_space_state.intersect_shape(consulta):
				if hit.collider == jefe.objetivo:
					GameState.take_damage(2)
					break
		if tiempo < -0.22:
			hide()
			espera = 1.65
	queue_redraw()

func _draw() -> void:
	var rojo := Color("ff473f")
	draw_rect(Rect2(-72,-6,144,6),Color("8e1431"))
	if tiempo > 0:
		var ancho := 72.0 * (1.0 - tiempo / AVISO)
		draw_rect(Rect2(-ancho,-6,ancho*2,5),rojo)
		for lado in [-1,1]:
			draw_rect(Rect2(lado*70-2,-16,4,16),Color("ffd68b"))
	else:
		for x in range(-72,72,8):
			var alto := (17.0 + 7.0*cos(x)) * (1.0 + tiempo / 0.22)
			draw_rect(Rect2(x,-alto,8,alto),rojo)
			draw_rect(Rect2(x,-alto,6,3),Color("ffd68b"))
