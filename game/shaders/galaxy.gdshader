// 2D spiral galaxy for the star-map datapad (canvas_item).
shader_type canvas_item;
#include "res://shaders/common.gdshaderinc"

uniform float rot = 0.0;
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 arm : source_color = vec3(0.45, 0.75, 1.0);
uniform float tilt = 0.55;

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q.y /= tilt;
	float r = length(q);
	float a = atan(q.y, q.x) + rot + TIME * 0.02;
	float spiral = sin(a * 2.0 - log(r + 0.02) * 5.5);
	float n = fbm2(q * 6.0 + vec2(TIME * 0.01, 0.0), 5);
	float arms = smoothstep(0.1, 1.0, spiral * 0.5 + 0.5) * (0.6 + 0.6 * n);
	float fall = exp(-r * 2.6);
	vec3 c = arm * arms * fall * 1.4 + core * exp(-r * 9.0) * 2.2;
	vec2 sc = floor(UV * 260.0);
	float star = step(0.985, hash12(sc)) * fall * 3.0 * hash12(sc + 3.0);
	c += vec3(0.9, 0.95, 1.0) * star;
	float al = clamp(max(max(c.r, c.g), c.b), 0.0, 1.0) * smoothstep(1.0, 0.7, r);
	COLOR = vec4(c, al);
}
