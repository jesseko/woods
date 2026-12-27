shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, blend_premul_alpha, shadows_disabled;
// Walks along each line of sight through the air and adds up the light hanging in it.
#include "world.gdshaderinc"
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform int steps = 18;
uniform float low_height = 2.2;    // the bright layer that lies on the ground
uniform float high_height = 15.0;  // the thin layer among the trunks
uniform float low_light = 0.5;
uniform float low_thick = 0.9;
uniform float high_light = 1.0;
uniform float wisps = 0.7;
uniform vec3 far_colour : source_color = vec3(0.05, 0.08, 0.11);
uniform float far_mist = 1.0;
uniform float focus = 0.0;         // from above: how far off the player is. The air this side of them stays clear

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(depth, 1e-6), 1.0);
	vec3 end = (INV_VIEW_MATRIX * vec4(vp.xyz / vp.w, 1.0)).xyz;
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ray = end - eye;
	float len = length(ray);
	ray /= len;
	len = min(len, 260.0);
	vec3 sum = vec3(0.0);
	float clear = 1.0;
	if (under_top < 0.0) {
		// under water: light falls from the roof in slanting shafts and dies away with depth
		len = min(len, 70.0);
		float j = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec3 s = vec3(0.0);
		float c = 1.0;
		float dt = len / float(steps);
		for (int i = 0; i < steps; i++) {
			vec3 p = eye + ray * (float(i) + j) * dt;
			float d = under_top - p.y;
			vec2 q = p.xz + vec2(0.22, -0.30) * max(d, 0.0);
			float shaft = smoothstep(0.35, 0.75, textureLod(noise_map, q * 0.045 + world_clock * 0.004, 0.0).r);
			vec3 g = d > -1.0 ? glow_at(q) * exp(-max(d, 0.0) / 7.0) * (0.25 + 1.5 * shaft) * 0.55 + vec3(0.010, 0.026, 0.030) * exp(-max(d, 0.0) / 12.0) : light_at(p.xz) * 0.35;
			float t = exp(-0.035 * dt);
			s += c * g * (1.0 - t);
			c *= t;
		}
		sum = s;
		clear = c;
	} else {
	// skip the clear air above the mist
	float start = 0.0;
	float top = high_height * 2.6;
	if (eye.y > top) { start = ray.y < -0.001 ? (top - eye.y) / ray.y : len; }
	float span = max(len - start, 0.0);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float prev = 0.0;
	for (int i = 0; i < steps; i++) {
		float u = (float(i) + jitter) / float(steps);
		u = mix(u, u * u, 0.35);
		float next = (float(i) + 1.0) / float(steps);
		next = mix(next, next * next, 0.35);
		float dt = (next - prev) * span;
		prev = next;
		vec3 p = eye + ray * (start + u * span);
		float h = max(p.y, 0.0);
		vec2 q = p.xz * 0.013 + vec2(world_clock * 0.006, p.y * 0.012);
		float w = mix(1.0, textureLod(noise_map, q, 0.0).r * 2.0, wisps);
		float lo = exp(-h / low_height);
		float hi = exp(-h / high_height);
		float thick = mist_thickness * (hi * 0.7 + lo * low_thick) * w;
		if (p.y < -0.7) { thick *= 0.12; }   // the air in the well is clear
		if (focus > 0.0) { thick *= mix(0.22, 1.5, smoothstep(focus * 0.85, focus * 1.7, start + u * span)); }
		vec3 near_light = light_at(p.xz);
		near_light /= 1.0 + 0.4 * lum(near_light);
		vec3 glow = near_light * lo * low_light + glow_at(p.xz) * hi * high_light + far_colour * hi * far_mist;
		float t = exp(-thick * dt);
		sum += clear * glow * (1.0 - t);
		clear *= t;
	}
	}
	ALBEDO = sum;
	ALPHA = 1.0 - clear;
}
