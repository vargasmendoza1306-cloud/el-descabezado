extends Node

const DURACION := 0.15
const CODIGO_SHADER := """
shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 original = COLOR;
    vec3 rojo_chillon = vec3(1.0, 0.05, 0.05);
    COLOR = vec4(mix(original.rgb, rojo_chillon, intensidad), original.a);
}
"""

var material_destello := ShaderMaterial.new()
var desvanecimiento: Tween


func _ready() -> void:
	var sprite := get_parent().get_node_or_null("personaje") as AnimatedSprite2D
	if sprite == null:
		sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		push_warning("DestelloDano requiere un AnimatedSprite2D hermano.")
		return

	var shader := Shader.new()
	shader.code = CODIGO_SHADER
	material_destello.shader = shader
	sprite.material = material_destello


func activar() -> void:
	if material_destello.shader == null:
		return
	if desvanecimiento != null and desvanecimiento.is_valid():
		desvanecimiento.kill()

	_cambiar_intensidad(1.0)
	desvanecimiento = create_tween()
	desvanecimiento.tween_method(_cambiar_intensidad, 1.0, 0.0, DURACION)


func _cambiar_intensidad(valor: float) -> void:
	material_destello.set_shader_parameter(&"intensidad", valor)
