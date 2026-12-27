shader_type spatial;
render_mode unshaded, fog_disabled;
// Pale ground: snow and trodden earth. Everything dark in this world is dark because it stands on this.
#include "world.gdshaderinc"
uniform float sparkle = 0.6;
uniform vec3 hole = vec3(0.0);       // x, z, radius of the Star Well
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; NORMAL = NORMAL; }
void fragment() {
	if (distance(w.xz, hole.xy) < hole.z) { discard; }
	vec2 uv = map_uv(w.xz);
	float worn = texture(height_map, uv).g;
	float n = texture(noise_map, w.xz * 0.021).r;
	float m = texture(noise_map, w.xz * 0.17).r;
	float f = texture(noise_map, w.xz * 0.83 + 0.3).r;
	vec3 snow = mix(vec3(0.50, 0.54, 0.60), vec3(0.72, 0.74, 0.77), n);
	vec3 trod = mix(vec3(0.40, 0.40, 0.41), vec3(0.58, 0.58, 0.58), m) ;
	float t = smoothstep(0.25, 0.75, worn + (m - 0.5) * 0.7);
	vec3 c = mix(snow, trod, t) * mix(0.82, 1.12, f);
	// relief: light raking over small drifts and footprints
	vec2 d = light_dir(w.xz, 1.3);
	float e = 0.35;
	float bump = texture(noise_map, (w.xz + d * e) * 0.17).r - m + (texture(noise_map, (w.xz + d * 0.08) * 0.83 + 0.3).r - f) * mix(0.35, 1.0, t);
	c *= clamp(1.0 - bump * 0.55, 0.55, 1.45);
	vec3 lit = light_at(w.xz);
	vec3 col = c * (ambient_light + lit);
	// frost glints
	vec2 cell = floor(w.xz * 9.0);
	float g = hash2(cell);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float tw = 0.5 + 0.5 * sin(world_clock * 1.6 + g * 60.0 + dot(eye.xz, vec2(1.7, 2.3)));
	float dotty = smoothstep(0.32, 0.1, length(fract(w.xz * 9.0) - 0.5));
	col += (lit * 2.2 + ambient_light) * step(0.988, g) * tw * tw * dotty * sparkle * (1.0 - t * 0.8);
	ALBEDO = col;
}
