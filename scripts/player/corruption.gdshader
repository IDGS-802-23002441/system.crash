shader_type canvas_item;
// Corrupción progresiva sobre el sprite existente: piezas que desaparecen,
// tinte rojo y líneas de escaneo. No necesita sprites nuevos.

uniform float corruption : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = hash21(UV * 54.0);
	float threshold = corruption * 0.40;
	if (n < threshold) {
		discard;
	}
	float edge = smoothstep(threshold, threshold + 0.05, n);
	vec3 tint = mix(c.rgb, vec3(1.0, 0.10, 0.30), corruption * 0.55);
	float scan = step(0.965, fract(UV.y * 70.0 + TIME * 2.4));
	COLOR = vec4(tint + scan * corruption * 0.25, c.a * edge);
}
