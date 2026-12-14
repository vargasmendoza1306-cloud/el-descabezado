extends "res://comun/enemigo.gd"

var segunda := false
var vuelta := false
var carrera := 0.0
var turno := 0

func elegir(x: float) -> void:
	golpeados.clear()
	if x * frente < -15 and absf(x) < 95:
		sprite.play("patada_trasera")
		return
	mirar(x)
	turno += 1
	if absf(x) < 116 and turno % 2 == 1:
		sprite.play("pisoton_doble" if segunda else "pisoton")
	elif absf(x) > 330:
		turno -= 1
		velocity.x = frente * 80
		sprite.play("caminar")
	else:
		sprite.play("preparar_embestida")

func al_cambiar() -> void:
	if (sprite.animation == &"pisoton" and sprite.frame == 4) or (sprite.animation == &"pisoton_doble" and sprite.frame in [1,5]):
		golpeados.clear()
		Sonido.reproducir(self,preload("res://sonidos/vigia_temblor.wav"))

func atacar() -> void:
	match sprite.animation:
		&"galopar", &"embestida_fantasmal":
			carrera -= get_physics_process_delta_time()
			velocity.x = frente * (510 if segunda else 410)
			tocar($Carga,dano)
			if carrera <= 0 or (is_on_wall() and get_wall_normal().x * frente < 0):
				frenar()
		&"patada_trasera":
			if sprite.frame == 2:
				tocar($Patada,dano)
		&"pisoton":
			if sprite.frame == 4:
				tocar($Pisoton,dano)
		&"pisoton_doble":
			if sprite.frame in [1,5]:
				tocar($Pisoton,dano)

func frenar() -> void:
	velocity.x = 0
	if segunda and not vuelta:
		vuelta = true
		mirar(-frente)
		sprite.play("preparar_embestida",1.6)
	else:
		vuelta = false
		sprite.play("recuperacion")

func terminar() -> void:
	match sprite.animation:
		&"preparar_embestida":
			golpeados.clear()
			carrera = 0.84
			sprite.play("embestida_fantasmal" if segunda else "galopar",0.55 if segunda else 1.0)
			Sonido.reproducir(self,preload("res://Assets/Sprites/Enemigos/guardian_camino/embestida.wav"))
		&"embestida_fantasmal": frenar()
		&"pisoton", &"pisoton_doble", &"patada_trasera": sprite.play("recuperacion")
		_: super.terminar()

func recibir_golpe(cantidad: int) -> void:
	if segunda and sprite.animation == &"embestida_fantasmal":
		return
	super.recibir_golpe(cantidad)
	if vida <= 0:
		$Huella.hide()
	if not segunda and vida > 0 and vida * 2 <= maxima:
		segunda = true
		vuelta = false
		$Huella.activar()
		Dialogos.decir("ceniza", self, "Eco del Jinete", 180, "Yo soy la historia que contaron de ti.")
		sprite.play("transformacion")
