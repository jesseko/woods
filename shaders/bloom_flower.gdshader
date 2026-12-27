shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
// A great flower of light lying on the ground, drawn as petals of dotted threads. UV2 = position, -1 to 1.
#include "world.gdshaderinc"
uniform float petals = 11.0;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform vec3 a_colour = vec3(0.05, 0.62, 0.90);
uniform vec3 b_colour = vec3(0.95, 0.16, 0.42);
varying vec3 vp;
void vertex() { vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 ring_of_petals(vec2 p, float count, float r0, float r1, float wide, float spin, float s) {
	float a = atan(p.y, p.x) / 6.2832 + spin;
	float r = length(p);
	float id = floor(a * count);
	float x = (fract(a * count) - 0.5) * 2.0;                 // across one petal
	float u = (r - r0) / (r1 - r0);                            // along it
	if (u < 0.0 || u > 1.0) { return vec3(0.0); }
	float w = wide * pow(sin(3.1416 * pow(u, 0.75)), 0.6);
	float e = abs(x) / max(w, 0.001);
	if (e > 1.0) { return vec3(0.0); }
	float h = hash1(mod(id, count) + s * 17.0 + seed);
	vec3 c = mix(a_colour, b_colour, smoothstep(0.55, 0.7, h));
	c = mix(c, vec3(0.75, 0.85, 1.0), smoothstep(0.8, 0.9, fract(h * 7.3)) * 0.8);
	// threads that follow the outline, broken into dots
	float level = max(e, abs(u * 2.0 - 0.9) * 0.85);
	float th = level * 13.0;
	float px = clamp(fwidth(th), 0.0, 1.0);
	float line = mix(smoothstep(0.30, 0.05, abs(fract(th) - 0.5)), 0.4, px);
	float along = (u * 62.0 + e * 14.0) + world_clock * 0.25 * (h - 0.3);
	float px2 = clamp(fwidth(along), 0.0, 1.0);
	line *= mix(smoothstep(0.5, 0.2, abs(fract(along) - 0.5)), 0.6, px2);
	float breathe = 0.65 + 0.35 * sin(world_clock * 0.6 + h * 30.0) + pulse * 0.5;
	return c * (0.03 + 1.9 * line * (0.25 + 0.9 * (1.0 - level)) + 0.8 * exp(-level * 4.0) + 0.25 * smoothstep(0.93, 0.99, e)) * breathe;
}

void fragment() {
	vec2 p = UV2;
	float r = length(p);
	float spin = world_clock * 0.0015;
	vec3 c = ring_of_petals(p, petals, 0.46, 1.0, 0.94, spin, 1.0);
	c += ring_of_petals(p, 7.0, 0.05, 0.50, 0.98, -spin * 2.0 + 0.04, 2.0) * 1.2;
	c += mix(a_colour, vec3(1.0), 0.6) * (exp(-r * r * 420.0) * 6.0 + exp(-r * r * 60.0) * 0.35);
	c += a_colour * smoothstep(0.010, 0.0, abs(r - 0.48)) * 0.6;
	ALBEDO = c * power * through_mist(vp);
}
