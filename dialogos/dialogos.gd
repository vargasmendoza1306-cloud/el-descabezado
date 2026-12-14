extends CanvasLayer

# Nombre, altura, primera amenaza y recuerdo al vencer.
const VOCES = {
	"sombra": ["Sombra", 76, "¡Es él! ¡El que cabalga sin cabeza!", "Esa voz… La oí detrás de una ventana."],
	"vigia": ["Vigía", 98, "¡Cierren las puertas! ¡Ya viene!", "Las cerraban al oír los cascos. Antes de verme."],
	"farolero": ["Farolero", 104, "Esta vez voy a verte la cara.", "Pasaba por aquí cuando se apagaba el último farol."],
	"guardian": ["Guardián", 174, "¿Otra vez por este camino, a estas horas?", "Santa Rosa… Ya sé qué camino tomaba."],
	"sereno": ["Sereno", 105, "¡Despierten! ¡Ha vuelto el jinete!", "Al sonar esa campana, ella se asomaba."],
	"eco": ["Eco del Jinete", 180, "¿Todavía no recuerdas por quién cabalgabas?", "Era el párroco. Me ocultaba para ir a verla."]
}

var cola := []
var actual := {}
var tiempo := 0.0
@onready var caja := $Burbuja as Panel

func _ready() -> void:
	caja.hide()

func combate(actor: Node2D, quien: String) -> void:
	var voz: Array = VOCES[quien]
	decir(quien, actor, voz[0], voz[1], voz[2])

func recuerdo(quien: String) -> void:
	recordar(quien + "_fin", VOCES[quien][3])

func recordar(clave: String, frase: String) -> void:
	decir(clave, null, "Descabezado", 0, frase)

func decir(clave: String, actor: Node2D, nombre: String, altura: int, frase: String) -> void:
	if clave in GameState.frases or actual.get("id") == clave:
		return
	for linea in cola:
		if linea.id == clave:
			return
	cola.append({"id":clave,"actor":weakref(actor) if actor else null,"nombre":nombre,"altura":altura,"texto":frase})

func limpiar() -> void:
	cola.clear()
	actual = {}
	caja.hide()

func _process(delta: float) -> void:
	if GameState.hp <= 0:
		limpiar()
		return
	tiempo -= delta
	if tiempo <= 0:
		actual = {}
	if actual.is_empty():
		caja.hide()
		if cola.is_empty():
			return
		actual = cola.pop_front()
		tiempo = clampf(actual.texto.length() * 0.065, 2.3, 4.2)
		$Burbuja/Nombre.text = actual.nombre
		$Burbuja/Nombre.modulate = Color("dfbbff") if actual.actor == null else Color("ffd292")
		$Burbuja/Texto.text = actual.texto
	var actor: Node2D = actual.actor.get_ref() if actual.actor else get_tree().get_first_node_in_group("jugador")
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.is_visible_in_tree():
		actual = {}
		caja.hide()
		return
	var alto: float = actual.altura
	if actual.actor == null:
		alto = 89 if actor.has_node("Carga") else 44
	var punto := actor.get_global_transform_with_canvas() * Vector2(0,-alto)
	var vista := get_viewport().get_visible_rect().size
	if punto.x < 0 or punto.x > vista.x:
		caja.hide()
		return
	GameState.frases[actual.id] = true
	caja.size.y = maxf(76, $Burbuja/Texto.get_minimum_size().y + 34)
	caja.position = Vector2(clampf(punto.x-147,5,vista.x-299),clampf(punto.y-caja.size.y-12,5,vista.y-caja.size.y-12)).round()
	$Burbuja/Punta.position = Vector2(clampf(punto.x-caja.position.x,13,281),caja.size.y)
	caja.show()
