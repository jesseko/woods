// Shared by every shader in the world. The whole place is lit from three pictures seen from above:
//   light_map   coloured light lying on the ground, redrawn live from every lamp
//   glow_map    softer, wider light that hangs in the high mist
//   height_map  how high the walkable floor is, in metres (r), and how trodden it is (g)
global uniform sampler2D light_map : filter_linear, repeat_disable;
global uniform sampler2D glow_map : filter_linear, repeat_disable;
global uniform sampler2D height_map : filter_linear, repeat_disable;
global uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
global uniform float world_size;
global uniform float world_clock;
global uniform float pulse;        // 0 to 1, jumps on the beat and fades
global uniform vec4 hero;          // where the player stands, w = how much light they hold up
global uniform vec4 ripple;        // x, z, radius, strength: a wave of raised arms going outward
global uniform vec3 ambient_light;
global uniform float light_gain;
global uniform float mist_thickness;
global uniform float under_top;    // below 0 while we are under the lake: the height of the water's roof
global uniform vec4 open_view;     // how near the camera leaves (x to y) and trunks (z to w) melt away, metres

vec2 map_uv(vec2 xz) { return xz / world_size + 0.5; }
vec3 light_at(vec2 xz) { return textureLod(light_map, map_uv(xz), 0.0).rgb * light_gain; }
vec3 glow_at(vec2 xz) { return textureLod(glow_map, map_uv(xz), 0.0).rgb * light_gain; }
float floor_at(vec2 xz) { return textureLod(height_map, map_uv(xz), 0.0).r; }
float lum(vec3 c) { return dot(c, vec3(0.3, 0.55, 0.15)); }

float hash1(float n) { return fract(sin(n * 127.1 + 11.7) * 43758.5453); }
float hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 hash31(float p) { vec3 q = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }

// Which way the light comes from: the slope of the light on the ground. Length 0 to 1 says how clear the direction is.
vec2 light_dir(vec2 xz, float reach) {
	float a = lum(light_at(xz + vec2(reach, 0.0))) - lum(light_at(xz - vec2(reach, 0.0)));
	float b = lum(light_at(xz + vec2(0.0, reach))) - lum(light_at(xz - vec2(0.0, reach)));
	float here = lum(light_at(xz));
	vec2 g = vec2(a, b);
	float l = length(g);
	return g / max(l, 1e-5) * clamp(l / (here * 0.5 + 0.012), 0.0, 1.0);
}

// How much of a far, see-through thing survives the mist. Solid things get theirs from mist.gdshader.
float through_mist(vec3 view_pos) { return exp(-length(view_pos) * mist_thickness * 0.35); }
