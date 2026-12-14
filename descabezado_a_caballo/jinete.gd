extends "res://comun/combate.gd"

@export var fuerza := 10
var espera := 0.0

func _ready() -> void:
	add_to_group("jugador")
	Dialogos.recordar("caballo", "Vamos, viejo amigo. Ya falta poco.")
	GameState.player_damaged.connect(_herido)
	sprite.animation_finished.connect(func(): sprite.play("reposo"))
	sprite.play("reposo")

func _herido(_golpe: int, _vida: int) -> void:
	$Destello.activar()
	sprite.play("recibir_dano")
	Sonido.reproducir(self, preload("res://sonidos/descabezado_dano.wav"))

func _physics_process(delta: float) -> void:
	espera -= delta
	velocity.x = 0
	if GameState.hp <= 0:
		return
	if sprite.animation == &"embestida":
		if sprite.frame in [2,3]:
			velocity.x = frente * 520
			mover(delta)
			tocar($Carga, fuerza, true)
			return
	elif sprite.animation != &"recibir_dano":
		var eje := Input.get_axis("mover_izquierda","mover_derecha")
		mirar(eje)
		velocity.x = eje * 245
		if is_on_floor() and Input.is_action_just_pressed("saltar"):
			velocity.y = -410
		if espera <= 0 and Input.is_action_pressed("atacar"):
			espera = 0.85
			golpeados.clear()
			sprite.play("embestida")
			Sonido.reproducir(self, preload("res://sonidos/descabezado_dash.wav"))
		else:
			sprite.play("reposo" if eje == 0 else "galope")
	mover(delta)

func en_carga() -> bool:
	return sprite.animation == &"embestida" and sprite.frame in [2,3]
