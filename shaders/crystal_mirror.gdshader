shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled, depth_test_disabled;
// The crystal seen in the water: the same block upside down, dimmer, drawn over the surface.
#include "world.gdshaderinc"
uniform vec3 low = vec3(0.20, 0.22, 0.95);
uniform vec3 high = vec3(0.62, 0.55, 1.0);
varying vec3 o;
varying vec3 n;
varying vec3 vp;
varying vec3 ed;
void vertex() { o = VERTEX; n = NORMAL; vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; ed = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; ed = (inverse(MODEL_MATRIX) * vec4(ed, 1.0)).xyz; }
void fragment() {
	vec3 a = abs(o) * 2.0;  // cube is 1 wide
	vec3 s = vec3(a.x, a.y, a.z);
	float m1 = max(s.x, max(s.y, s.z));
	float mid = s.x + s.y + s.z - m1 - min(s.x, min(s.y, s.z));
	float edge = smoothstep(0.975, 1.0, mid);
	vec3 dir = normalize(o - ed);
	float dust = 0.0, plane = 0.0;
	vec3 p = o;
	for (int i = 0; i < 7; i++) {
		p += dir * 0.11;
		if (max(abs(p.x), max(abs(p.y), abs(p.z))) > 0.5) { break; }
		float slab = textureLod(noise_map, vec2(p.x + p.y * 0.7, p.z - p.y * 0.6) * 0.8, 0.0).r;
		plane += smoothstep(0.46, 0.60, slab) * 0.13;
		vec3 g = floor(p * 60.0);
		dust += step(0.985, hash1(dot(g, vec3(1.0, 57.0, 113.0)))) * 0.5;
	}
	float shards = step(0.5, fract((o.x + o.y * 0.5) * 3.7 + n.x)) * 0.05 + step(0.5, fract((o.z - o.y * 0.7) * 2.9 + n.z)) * 0.05;
	vec3 c = mix(low, high, clamp(o.y + 0.5, 0.0, 1.0));
	ALBEDO = (c * (0.05 + plane + shards + edge * 0.9) + vec3(0.9, 0.8, 1.0) * dust * 0.35) * through_mist(vp) * 0.30;
}
