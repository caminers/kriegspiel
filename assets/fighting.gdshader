shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
// Gunfire, shells and their bursts, and the dust of a hand-to-hand fight. Everything moves here, by the clock,
// so the game only says once a pulse who fires on whom (scripts/fighting.gd).
//
// Each instance's matrix is not a place but a set of numbers:
//   column 0: where the fire comes from (x, z) and half the width of the firing front
//   column 1: where it goes (x, z) and half the width of the target
//   column 2: seconds from one shot to the next, share of them spent in flight, share of the flight hidden
//   column 3: what is drawn (see below), its size, and a number that sets this shot off from the others

const int RIBBON = 0;      // the line of fire on the ground, with a head at the target
const int BULLET = 1;      // a streak of rifle fire
const int SHELL = 2;       // a shell on its way, trailing smoke
const int BURST = 3;       // and bursting where it lands
const int MUZZLE = 4;      // the flash and smoke of the piece that fired it
const int CLASH = 5;       // dust and glints where two bodies are at close quarters

uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float cell = 0.25;
uniform float base_m = 200.0;
uniform float k = 0.05;
uniform float pull = 0.0;            // drawn this much nearer the eye, to lie over counters
uniform float lift = 0.05;

varying flat int what;
varying flat float age;
varying flat float odd;
varying vec4 tint;

float sample_m(ivec2 t) {
	ivec2 top = textureSize(height_tex, 0) - ivec2(1);
	return texelFetch(height_tex, clamp(t, ivec2(0), top), 0).r;
}

float ground(vec2 xz) {
	vec2 g = clamp(xz, vec2(0.0), map_size) / cell;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - vec2(i);
	float m = mix(mix(sample_m(i), sample_m(i + ivec2(1, 0)), f.x),
		mix(sample_m(i + ivec2(0, 1)), sample_m(i + ivec2(1, 1)), f.x), f.y);
	return (m - base_m) * k;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 c0 = MODEL_MATRIX[0].xyz;
	vec3 c1 = MODEL_MATRIX[1].xyz;
	vec3 c2 = MODEL_MATRIX[2].xyz;
	vec3 c3 = MODEL_MATRIX[3].xyz;
	vec2 a = c0.xy;
	vec2 b = c1.xy;
	what = int(c3.x + 0.5);
	float size = c3.y;
	odd = c3.z;
	tint = COLOR;
	float beat = TIME / max(c2.x, 0.01) + hash(vec2(odd, 1.7));
	float turn = mod(floor(beat), 977.0);
	float now = fract(beat);
	float flight = c2.y;
	age = 0.0;

	vec2 way = b - a;
	float far = max(length(way), 0.001);
	vec2 on = way / far;
	vec2 by = vec2(-on.y, on.x);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 screen_right = INV_VIEW_MATRIX[0].xyz;
	vec3 world = vec3(0.0, -50.0, 0.0);
	bool shown = true;

	// this shot's own places in the firing front and on the target
	vec2 start = a + by * (hash(vec2(odd, 3.1)) * 2.0 - 1.0) * c0.z;
	vec2 end = b + by * (hash(vec2(odd, turn)) * 2.0 - 1.0) * c1.z + on * (hash(vec2(turn, odd)) * 2.0 - 1.0) * c1.z * 0.4;

	if (what == RIBBON) {
		float head = min(size * 3.2, far * 0.4) / far;
		float u = UV.x;
		float wide = u < 1.0 - head ? mix(0.35, 1.0, u) : 2.3 * (1.0 - u) / head;
		vec2 p = mix(a, b, u) + by * (UV.y - 0.5) * size * wide;
		world = vec3(p.x, ground(p) + lift, p.y);
		tint.a *= mix(0.25, 1.0, smoothstep(0.0, 0.8, u));
	} else if (what == BULLET || what == SHELL) {
		float t = what == BULLET ? now : now / flight;
		shown = t < 1.0 && t >= c2.z;
		float len = what == BULLET ? size * 16.0 : size * 7.0;
		float s = clamp(t - (1.0 - UV.x) * len / far, c2.z, 1.0);
		vec2 p = mix(start, end, s);
		float arc = what == SHELL ? far * 0.16 * 4.0 * s * (1.0 - s) : 0.0;
		world = vec3(p.x, max(ground(p), mix(ground(start), ground(end), s)) + lift + arc, p.y);
		// a strip along the path, turned to face the eye
		float s2 = min(s + 0.01, 1.0);
		float s1 = s2 - 0.01;
		vec3 path = vec3(way.x * 0.01, (mix(ground(start), ground(end), s2) - mix(ground(start), ground(end), s1))
			+ (what == SHELL ? far * 0.64 * (s2 * (1.0 - s2) - s1 * (1.0 - s1)) : 0.0), way.y * 0.01);
		vec3 side = cross(normalize(path), normalize(eye - world));
		world += normalize(side) * (UV.y - 0.5) * size * (what == BULLET ? 1.0 : 1.6);
		age = t;
	} else {
		vec2 at = what == MUZZLE ? start : (what == BURST ? end : b);
		float grown = size;
		if (what == BURST) {
			age = (now - flight) / (1.0 - flight);
			shown = age >= 0.0;
			grown *= 0.8 + 0.5 * hash(vec2(turn, odd + 5.0));
		} else if (what == MUZZLE) {
			age = now / 0.45;
			shown = age < 1.0;
		} else {
			age = now;
			at += (vec2(hash(vec2(odd, turn + 0.5)), hash(vec2(turn, odd + 9.0))) * 2.0 - 1.0) * c1.z;
		}
		vec2 q = UV - vec2(0.5);
		world = vec3(at.x, ground(at) + lift, at.y) + screen_right * q.x * grown * 2.0
			+ INV_VIEW_MATRIX[1].xyz * (0.42 - q.y) * grown * 2.0;
	}
	vec3 seen = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	if (pull > 0.0) {
		// toward the eye along the line of sight, so that it stays where it is on the screen
		if (PROJECTION_MATRIX[3][3] > 0.5) {
			seen.z += pull;
		} else {
			seen *= max(0.2, 1.0 - pull / max(length(seen), 0.01));
		}
	}
	VERTEX = shown ? seen : vec3(0.0, 0.0, 1.0e6);
}

void fragment() {
	vec3 col = tint.rgb;
	float alpha = tint.a;
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;      // -1..1, up is up
	float r = length(p);
	if (what == RIBBON) {
		float edge = 1.0 - abs(UV.y - 0.5) * 2.0;
		alpha *= smoothstep(0.0, 0.25, edge);
	} else if (what == BULLET) {
		alpha *= UV.x * UV.x * smoothstep(1.0, 0.3, abs(p.y));
	} else if (what == SHELL) {
		float hot = smoothstep(0.86, 0.97, UV.x);
		alpha = mix(0.5 * UV.x, 1.0, hot) * smoothstep(1.0, 0.4, abs(p.y) / mix(0.5, 1.0, hot));
		col = mix(vec3(0.62, 0.61, 0.58), vec3(0.05, 0.04, 0.03), hot);
	} else if (what == BURST) {
		float n = noise(p * 3.0 + vec2(odd, -age * 1.5)) * 0.65 + noise(p * 7.0 + vec2(odd * 2.0, age)) * 0.35;
		float reach = mix(0.35, 0.95, sqrt(age));
		vec2 q = p - vec2(0.0, -0.25 + 0.2 * age);
		float cloud = smoothstep(reach, reach * 0.25, length(q) + n * 0.55) * pow(1.0 - age, 1.3);
		// earth thrown up in spikes
		float spokes = noise(vec2(atan(p.x, p.y + 0.8) * 5.0 + odd * 3.0, 0.5));
		float thrown = step(age, 0.5) * smoothstep(0.0, 0.08, age) * smoothstep(spokes * 1.7 * smoothstep(0.0, 0.3, age), 0.0, length(p + vec2(0.0, 0.8)))
			* (1.0 - age * 2.0) * smoothstep(0.75, 0.3, abs(p.x));
		float fire = smoothstep(0.22, 0.0, age) * smoothstep(0.6, 0.05, length(p + vec2(0.0, 0.3)) + n * 0.2);
		col = mix(vec3(0.17, 0.14, 0.11), vec3(0.62, 0.60, 0.56), clamp(age * 1.6 + p.y * 0.25 + n * 0.3 - 0.1, 0.0, 1.0));
		col = mix(col, vec3(0.10, 0.07, 0.04), clamp(thrown, 0.0, 1.0));
		col = mix(col, vec3(1.0, 0.55, 0.12) + fire * vec3(0.0, 0.35, 0.45), clamp(fire * 1.4, 0.0, 1.0));
		alpha = clamp(max(max(cloud, thrown), fire * 1.5), 0.0, 1.0) * tint.a;
	} else if (what == MUZZLE) {
		float n = noise(p * 4.0 + vec2(odd, 0.0));
		float fire = smoothstep(0.25, 0.0, age) * smoothstep(0.55, 0.0, r);
		float smoke = smoothstep(mix(0.3, 0.9, age), 0.1, r + n * 0.4) * (1.0 - age) * 0.6;
		col = mix(vec3(0.80, 0.79, 0.76), vec3(1.0, 0.75, 0.30), clamp(fire * 2.0, 0.0, 1.0));
		alpha = clamp(max(smoke, fire * 1.6), 0.0, 1.0) * tint.a;
	} else {
		float n = noise(p * 3.5 + vec2(odd, -age));
		float dust = smoothstep(0.9, 0.2, r + n * 0.5) * sin(age * PI) * 0.55;
		float glint = smoothstep(0.10, 0.0, abs(p.x * p.y) * 14.0 + r * 0.25) * smoothstep(0.12, 0.0, abs(age - 0.3)) * smoothstep(0.5, 0.1, r);
		col = mix(vec3(0.62, 0.55, 0.44), vec3(1.0, 0.97, 0.85), clamp(glint * 2.0, 0.0, 1.0));
		alpha = clamp(max(dust, glint), 0.0, 1.0) * tint.a;
	}
	if (alpha < 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
