shader_type spatial;
// Мокрый ночной асфальт (этап 2, тяжёлый визуальный случай AA.3):
// локальная шероховатость + предвычисленные маски намокания (шум), без
// полноэкранных планарных отражений. Разметка — бело-янтарная (AB.1).
// Блики от фонарей даёт низкий ROUGHNESS во влажных пятнах (specular).

uniform vec4 dry_color : source_color = vec4(0.055, 0.06, 0.065, 1.0);
uniform vec4 wet_color : source_color = vec4(0.02, 0.026, 0.032, 1.0);
uniform vec4 line_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float patch_scale = 0.05;
uniform float wet_amount : hint_range(0.0, 1.0) = 0.8;
uniform float dash_density = 0.42;

varying vec2 v_uv;
varying vec3 v_world;

void vertex() {
	v_uv = UV;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// Две октавы шума — маска намокания (по мировым координатам, без проходов).
	float n = vnoise(v_world.xz * patch_scale) * 0.65 + vnoise(v_world.xz * patch_scale * 4.3) * 0.35;
	float wet = smoothstep(0.42, 0.68, n) * wet_amount;

	// Разметка по UV: краевые линии и центральный пунктир (v — поперёк полотна).
	float across = abs(v_uv.y - 0.5);
	float edge_line = step(0.945, across);
	float dash = step(fract(v_uv.x * dash_density), 0.55) * step(across, 0.03);
	float marking = clamp(edge_line + dash, 0.0, 1.0);

	vec3 base = mix(dry_color.rgb, wet_color.rgb, wet);
	ALBEDO = mix(base, line_color.rgb, marking);
	ROUGHNESS = mix(mix(0.92, 0.16, wet), 0.5, marking);
	METALLIC = 0.0;
	SPECULAR = mix(0.35, 0.9, wet);
}
