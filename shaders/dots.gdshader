shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
// Clouds of light points. One small mesh of numbered squares; where each point goes is worked out here,
// so ten thousand points cost the processor nothing.
// COLOR = colour and brightness. INSTANCE_CUSTOM = shape, radius, height, seed. The transform's place is the foot.
#include "world.gdshaderinc"
uniform float size_gain = 1.0;
uniform float bright = 1.0;
uniform float stands_for = 1.0;   // far away one point does the work of several
uniform vec3 other_colour = vec3(0.15, 0.85, 1.0);
varying flat vec3 tint;
varying flat float soft;

void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float shape = floor(k.x + 0.5);
	float R = k.y;
	float H = k.z;
	float id = UV2.x + k.w * 977.0;
	vec3 h = hash31(id + 1.0);
	vec3 g = hash31(id * 1.7 + 31.0);
	vec3 p = vec3(0.0);
	float size = 0.018;
	float tall = 1.0;
	float b = 0.35;
	vec3 c = COLOR.rgb;
	float t = world_clock;
	float tw = 0.6 + 0.4 * sin(t * (0.8 + 2.0 * g.x) + g.y * 40.0);
	if (shape < 0.5) {               // a cone of hanging strands
		float strand = floor(h.x * 64.0);
		float a = strand * 2.399 + k.w * 9.0;
		float rr = sqrt(hash1(strand + k.w * 13.0));
		float y = pow(h.y, 0.8);
		float open = pow(1.0 - y, 1.35) * mix(0.55, 1.0, rr) + 0.015;
		float sway = sin(t * 0.5 + strand) * 0.03 * (1.0 - y);
		p = vec3(cos(a + sway) * R * open * rr, y * H, sin(a + sway) * R * open * rr);
		b = 0.22 + 0.5 * h.z * h.z * h.z;
		if (g.z > 0.991) { size = 0.05 + 0.05 * g.x; b = 2.4 * tw; p.y = H * (0.20 + 0.24 * g.y); p.xz *= 1.05; c = mix(c, vec3(1.0, 0.86, 0.74) * lum(c) * 1.6, step(0.5, g.x)); }
		if (g.z <= 0.991) { tall = 5.0; size = 0.011; b *= 1.3; }
		b *= smoothstep(0.0, 0.07, y) ;
	} else if (shape < 1.5) {        // a tall pillar of rising sparks
		float y = fract(h.y + t * (0.006 + 0.012 * g.x));
		float a = h.x * 6.2832 + t * 0.05 * (g.y - 0.5);
		float rr = pow(h.z, 1.9);
		p = vec3(cos(a) * rr * R, y * H, sin(a) * rr * R);
		p.x += sin(y * 9.0 + k.w * 6.0) * R * 0.16;
		c = mix(c, other_colour * lum(c) * 2.2, step(0.62, fract(g.z + y * 0.5)));
		b = (0.5 + 1.5 * pow(1.0 - rr, 3.0)) * tw * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.75, y);
		size = 0.03 + 0.03 * g.x + 0.07 * step(0.985, g.y);
	} else if (shape < 2.5) {        // a round curtain of falling threads
		float strand = floor(h.x * 150.0);
		float a = strand / 150.0 * 6.2832 + 0.03 * sin(strand * 7.0);
		float drop = hash1(strand + k.w);
		float y = fract(h.y - t * (0.02 + 0.03 * drop));
		float reach = mix(0.35, 1.0, drop);
		p = vec3(cos(a), 0.0, sin(a)) * R * (1.0 + 0.035 * hash1(strand * 3.1));
		p.y = H * (1.0 - y * reach);
		b = (0.35 + 0.9 * drop) * pow(1.0 - y, 0.8) * (0.55 + 0.45 * sin(a * 3.0 + t * 0.4));
		b = max(b, 0.03);
		tall = 6.0; size = 0.013;
		if (g.z > 0.985) { b *= 5.0; size = 0.06; tall = 1.0; }
	} else if (shape < 3.5) {        // a flat stippled cloud
		float a = h.x * 6.2832; float u = h.y * 2.0 - 1.0;
		float rr = pow(h.z, 0.42);
		vec3 q = vec3(sqrt(1.0 - u * u) * cos(a), u, sqrt(1.0 - u * u) * sin(a));
		p = q * rr * vec3(R, H, R);
		p.y += sin(t * 0.4 + k.w * 20.0) * 0.12;
		b = 0.10 + 0.22 * g.x * g.x + 0.8 * step(0.985, g.y) * tw;
		b *= 0.55 + 0.6 * (1.0 - (q.y * rr * 0.5 + 0.5));
		size = 0.030;
	} else if (shape < 4.5) {        // a slow wheel of stars, lying flat
		float arm = floor(h.x * 3.0);
		float rr = pow(h.y, 0.65);
		float a = arm * 2.0944 + rr * 3.6 + (g.x - 0.5) * 1.4 * (1.2 - rr) + t * 0.03;
		p = vec3(cos(a) * rr * R, (g.y - 0.5) * H * (1.1 - rr), sin(a) * rr * R);
		b = (0.25 + 1.6 * pow(1.0 - rr, 2.0)) * tw;
		c = mix(c, c.bgr, step(0.6, g.z) * 0.7);
		size = 0.03 + 0.07 * step(0.975, h.z);
	} else if (shape < 5.5) {        // embers going up
		float y = fract(h.y + t * (0.03 + 0.05 * g.x));
		float a = h.x * 6.2832;
		p = vec3(cos(a) * R * sqrt(h.z), y * H, sin(a) * R * sqrt(h.z));
		p.xz += vec2(sin(y * 7.0 + g.y * 20.0 + t * 0.3), cos(y * 6.0 + g.z * 20.0)) * R * 0.12 * (0.3 + y);
		b = 1.1 * tw * (1.0 - y) * smoothstep(0.0, 0.04, y);
		size = 0.035;
	} else if (shape < 6.5) {        // petals coming down
		float y = fract(h.y - t * (0.012 + 0.014 * g.x));
		float a = h.x * 6.2832;
		p = vec3(cos(a) * R * sqrt(h.z), y * H, sin(a) * R * sqrt(h.z));
		p.xz += vec2(sin(t * 0.5 + g.y * 20.0), cos(t * 0.4 + g.z * 20.0)) * 0.6;
		b = 0.34 * smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.85, y) * (0.5 + 0.5 * abs(sin(t * 1.3 + g.x * 30.0)));
		size = 0.045;
	} else {                         // small lights that swim in a ring
		float rr = sqrt(h.y);
		float a = h.x * 6.2832 + t * mix(0.16, 0.05, rr) * (g.x > 0.25 ? 1.0 : -0.6);
		p = vec3(cos(a) * rr * R, 0.0, sin(a) * rr * R);
		p.y = H * (g.y + 0.06 * sin(t * 0.7 + g.z * 30.0));
		b = 0.9 * tw * (0.3 + g.z);
		c = mix(c, vec3(1.0, 0.45, 0.25) * lum(c), step(0.72, g.z));
		size = 0.04 + 0.06 * step(0.95, h.z);
	}
	vec3 world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 view = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	// never smaller than a pixel or so: shrink the brightness and not the point
	float px = -view.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5);
	float want = size * size_gain * sqrt(stands_for);
	float real = max(want, px * 0.85);
	b *= clamp(want / real, 0.12, 1.0) * (stands_for > 1.5 ? 1.5 : 1.0);
	view.xy += (UV * 2.0 - 1.0) * real * 1.6 * vec2(1.0, tall);
	VERTEX = view;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	tint = c * b * bright * through_mist(view) * smoothstep(0.4, 1.8, -view.z);
	soft = clamp(real / px * 0.25, 0.0, 1.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.25, d);
	ALBEDO = tint * mix(core, core * core * 1.4, soft);
}
