shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
// Big made petals: dark metal with cut-out scrolls that let light through, or plain sailcloth.
// UV2 = across (0 to 1) and along (0 at the root) the petal. COLOR = metal; COLOR.a = 1 cut metal, 0 cloth.
#include "world.gdshaderinc"
uniform vec3 glow_colour = vec3(0.12, 0.75, 0.95);
uniform float glow = 1.0;
varying vec3 w;
varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 q = vec2(abs(UV2.x - 0.5) * 2.0, UV2.y);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 nn = normalize(n);
	if (dot(nn, eye - w) < 0.0) { nn = -nn; }
	float edge = max(smoothstep(0.86, 0.90, q.x), smoothstep(0.965, 0.98, q.y));
	vec3 lit = light_at(w.xz) * exp(-max(w.y - floor_at(w.xz), 0.0) / 7.0) * clamp(0.35 - nn.y * 0.65, 0.0, 1.0) + glow_at(w.xz) * 0.5;
	vec3 col;
	if (COLOR.a > 0.5) {
		// scrolls: rings folded about the middle rib, thickened into bars
		vec2 c1 = vec2(0.0, 0.62), c2 = vec2(0.46, 0.34), c3 = vec2(0.36, 0.80);
		float d1 = length((q - c1) * vec2(1.0, 1.5)), d2 = length((q - c2) * vec2(1.0, 1.7)), d3 = length((q - c3) * vec2(1.2, 2.0));
		float near = min(d1, min(d2, d3));
		float ring = sin(near * 46.0 - 1.0);
		float vein = sin(q.y * 38.0 + q.x * q.x * 16.0);
		float cut = near < 0.27 ? ring : vein * 0.8;
		float px = fwidth(cut);
		cut = smoothstep(0.05 - px, 0.05 + px, cut) * (1.0 - edge) * smoothstep(0.02, 0.05, q.x) * smoothstep(0.04, 0.1, q.y);
		float heart = exp(-dot(q - vec2(0.0, 0.42), q - vec2(0.0, 0.42)) * 3.0);
		// from inside, the petal is a lit screen; from outside, black iron with thin light in the cuts
		bool inside = FRONT_FACING;
		vec3 line_light = glow_colour * glow * cut * (inside ? 0.45 + 1.9 * heart : 0.05 + 0.75 * heart * heart);
		vec3 wash = glow_colour * glow * (inside ? 0.10 + 0.55 * heart : 0.004);
		col = COLOR.rgb * (ambient_light + lit) + line_light + wash;
		col += glow_colour * edge * (inside ? 0.30 : 0.10);
	} else {
		float fold = 0.75 + 0.25 * sin(q.x * 17.0 + q.y * 3.0);
		float ribs = smoothstep(0.02, 0.0, abs(fract(q.x * 2.5) - 0.5) - 0.47);
		col = COLOR.rgb * (ambient_light + lit * 1.5) * fold + COLOR.rgb * glow_colour * glow * (0.10 + 0.55 * exp(-q.y * 2.4)) * fold;
		col = mix(col, col * 0.12, max(edge, ribs * 0.6));
	}
	ALBEDO = col;
}
