extends Node2D

const ANCHO := 28.0
const ALTO := 5.0
const BORDE := Color("#14111e")
const FONDO := Color("#4b3545")
const RELLENO := Color("#da6573")

var vida_actual := 0
var vida_maxima := 1


func _ready() -> void:
    z_index = 2
    hide()


func actualizar(actual: int, maxima: int) -> void:
    vida_maxima = maxi(1, maxima)
    vida_actual = clampi(actual, 0, vida_maxima)
    visible = vida_actual > 0 and vida_actual < vida_maxima
    queue_redraw()


func _draw() -> void:
    var exterior := Rect2(-ANCHO * 0.5, -ALTO * 0.5, ANCHO, ALTO)
    var interior := exterior.grow(-1.0)
    draw_rect(exterior, BORDE)
    draw_rect(interior, FONDO)

    var proporcion := float(vida_actual) / float(vida_maxima)
    draw_rect(Rect2(interior.position, Vector2(roundf(interior.size.x * proporcion), interior.size.y)), RELLENO)

    if vida_maxima <= 6:
        for punto in range(1, vida_maxima):
            var x := roundf(interior.position.x + interior.size.x * punto / vida_maxima)
            draw_rect(Rect2(x, interior.position.y, 1.0, interior.size.y), BORDE)
