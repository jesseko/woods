shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
// Ribbed glass and hanging gauze: only its light is drawn. UV2 = across, up. COLOR = low colour.
#include "world.gdshaderinc"
uniform vec3 top_colour = vec3(0.25, 0.75, 0.95);
uniform float ribs = 60.0;
uniform float power = 0.35;
varying vec3 vp;
void vertex() { vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = 0.5 + 0.5 * sin(UV2.x * ribs * 6.2832);
	float r2 = 0.5 + 0.5 * sin(UV2.x * ribs * 2.1 + 1.0);
	float px = clamp(fwidth(UV2.x) * ribs, 0.0, 1.0);
	r = mix(pow(r, 3.0), 0.3, px);
	float n = textureLod(noise_map, vec2(UV2.x * 2.3, UV2.y * 0.08), 0.0).r;
	vec3 c = mix(COLOR.rgb, top_colour, smoothstep(0.15, 0.95, UV2.y));
	float edge = smoothstep(0.985, 1.0, UV2.y) + smoothstep(0.012, 0.0, UV2.x) + smoothstep(0.988, 1.0, UV2.x);
	float a = (0.25 + 0.75 * r) * (0.35 + 0.9 * n) * (0.4 + 0.8 * r2) * mix(0.55, 1.0, abs(UV2.y - 0.4) * 1.6);
	ALBEDO = c * (a * power + edge * 0.35) * through_mist(vp);
}
