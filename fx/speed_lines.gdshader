shader_type canvas_item;
// Линии скорости (spec-007 G2, скилл shader-programming): радиальные штрихи
// от центра к краям, альфа управляется uniform strength (0 выкл).

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.72, 0.88, 1.0, 1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;
	float ang = atan(p.y, p.x);
	// Штрихи по углу + сдвиг вдоль радиуса, чтобы не «дышали» синусом.
	float streaks = pow(abs(sin(ang * 26.0 + r * 5.0)), 22.0);
	float edge = smoothstep(0.42, 1.05, r);   // центр чистым (HUD)
	float a = strength * streaks * edge;
	COLOR = vec4(tint.rgb, a * tint.a);
}
