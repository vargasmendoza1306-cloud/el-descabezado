shader_type canvas_item;

// --- Paleta nocturna "El Descabezado" (igual que antes) ---
uniform vec3 c0 : source_color = vec3(0.0235, 0.0275, 0.0510); // sombras
uniform vec3 c1 : source_color = vec3(0.0627, 0.0784, 0.1255);
uniform vec3 c2 : source_color = vec3(0.1176, 0.1647, 0.1647);
uniform vec3 c3 : source_color = vec3(0.2039, 0.2588, 0.2431);
uniform vec3 c4 : source_color = vec3(0.3608, 0.4078, 0.4078);
uniform vec3 c5 : source_color = vec3(0.5882, 0.6275, 0.6745); // brillos

uniform float stop_l1 = 0.2157;
uniform float stop_l2 = 0.4314;
uniform float stop_l3 = 0.6667;
uniform float stop_l4 = 0.8824;

// 0 = sprites originales, 1 = paleta nocturna completa
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

// --- Luz de luna, ahora FIJA en el mundo (no sigue a la cámara/jugador) ---
// Pon aquí las coordenadas globales del nivel donde quieres el punto de luz
// (por ejemplo, mira la posición de algún nodo en el Inspector y cópiala).
uniform vec2 moon_world_pos = vec2(1000.0, -150.0);
uniform vec3 moon_color : source_color = vec3(0.75, 0.80, 0.95);
uniform float moon_radius : hint_range(50.0, 3000.0) = 600.0; // en píxeles del mundo
uniform float moon_strength : hint_range(0.0, 2.0) = 0.6;

varying vec2 world_pos;

void vertex() {
	// Posición global (de mundo) de este vértice del tile, no la de pantalla.
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 night_ramp(float l) {
	if (l < stop_l1) return mix(c0, c1, l / stop_l1);
	if (l < stop_l2) return mix(c1, c2, (l - stop_l1) / (stop_l2 - stop_l1));
	if (l < stop_l3) return mix(c2, c3, (l - stop_l2) / (stop_l3 - stop_l2));
	if (l < stop_l4) return mix(c3, c4, (l - stop_l3) / (stop_l4 - stop_l3));
	return mix(c4, c5, (l - stop_l4) / (1.0 - stop_l4));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 night = night_ramp(clamp(lum, 0.0, 1.0));
	vec3 base = mix(tex.rgb, night, intensity);

	float d = distance(world_pos, moon_world_pos);
	float glow = smoothstep(moon_radius, 0.0, d) * moon_strength;
	vec3 lit = base + moon_color * glow * (0.35 + 0.65 * lum);

	COLOR = vec4(lit, tex.a);
}
