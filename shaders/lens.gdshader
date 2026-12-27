shader_type canvas_item;
render_mode unshaded;
// The last touch: a soft dark border, film grain, and a faint stipple in the half-dark like the reference pictures.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float vignette = 0.75;
uniform float grain = 0.035;
uniform float stipple = 0.18;
uniform float crush = 0.012;
uniform float fade = 0.0;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec2 v = (SCREEN_UV - 0.5) * vec2(1.0, 0.92);
	c *= 1.0 - vignette * smoothstep(0.22, 0.78, length(v) * 1.25);
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec2 px = FRAGCOORD.xy;
	vec2 cell = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * px / max(2.6, 3.0 / SCREEN_PIXEL_SIZE.y / 1080.0);
	float dotty = length(fract(cell) - 0.5);
	float mid = smoothstep(0.015, 0.08, l) * smoothstep(0.55, 0.2, l);
	c *= 1.0 + stipple * mid * (0.42 - dotty) * 1.4;
	c += (h(px + fract(TIME) * 91.0) - 0.5) * grain * (0.35 + l);
	c = max(c - crush, 0.0) / (1.0 - crush);
	COLOR = vec4(c * (1.0 - fade), 1.0);
}
