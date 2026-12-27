shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
// A block of clear crystal: bright edges, inner planes, dust inside.
#include "world.gdshaderinc"
uniform vec3 low = vec3(0.10, 0.16, 0.95);
uniform vec3 high = vec3(0.55, 0.38, 1.0);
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
	float side = 0.55 + 0.45 * abs(n.x) + 0.5 * step(0.5, n.y);
	ALBEDO = (c * (0.20 + 0.75 * plane + 2.6 * shards * side + edge * 1.6) * side + vec3(0.9, 0.8, 1.0) * dust * 0.10) * through_mist(vp);
}
