shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, cull_disabled;
// The long soft shadow a person or a trunk throws away from the light. INSTANCE_CUSTOM = half width, height.
#include "world.gdshaderinc"
uniform float strength = 0.8;
varying vec2 q;
varying flat float a;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 to_hero = hero.xz - o.xz;
	float far = length(to_hero);
	o.xz -= to_hero / max(far, 0.01) * smoothstep(1.5, 0.2, far) * 0.9 * INSTANCE_CUSTOM.z;
	vec2 d = light_dir(o.xz, 1.2);
	float s = length(d);
	vec2 dir = s > 0.001 ? d / s : vec2(0.0, 1.0);
	float len = INSTANCE_CUSTOM.y * mix(0.25, 2.4, s);
	float t = VERTEX.z;
	vec2 p = o.xz - dir * (t * len - INSTANCE_CUSTOM.x * 0.9) + vec2(-dir.y, dir.x) * VERTEX.x * INSTANCE_CUSTOM.x * (1.0 + 1.5 * t * s) * 1.7;
	q = vec2(VERTEX.x, t);
	a = mix(0.45, 1.0, s) * strength;
	VERTEX = (VIEW_MATRIX * vec4(p.x, floor_at(p) + 0.05, p.y, 1.0)).xyz;
	VERTEX.z += 0.04;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float side = 1.0 - smoothstep(0.35, 1.0, abs(q.x));
	float along = smoothstep(0.0, 0.05, q.y) * pow(clamp(1.0 - q.y, 0.0, 1.0), 1.3);
	ALBEDO = vec3(0.0);
	ALPHA = side * along * a;
}
