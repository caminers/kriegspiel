shader_type spatial;
render_mode cull_disabled;
// Walls and roofs near the eye. UV runs in metres along and up each face, UV2.x says what the
// face is made of (scripts/houses.gd). Every pattern fades out where a pixel is wider than it.

varying flat float kind;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// a dark joint every `step_m` metres, `wide` of it across
float joint(float x, float step_m, float wide) {
	float d = abs(fract(x / step_m) - 0.5) * 2.0;                  // 1 at the joint
	float px = fwidth(x) / step_m;
	return smoothstep(1.0 - wide - px, 1.0 - wide + px, d) * clamp(1.2 - px * 2.5, 0.0, 1.0);
}

void vertex() {
	kind = UV2.x;
}

void fragment() {
	vec2 at = UV;
	float px = max(fwidth(at.x), fwidth(at.y));
	float fine = clamp(1.0 - px * 1.6, 0.0, 1.0);
	float tone = 1.0;
	float rough = 0.95;
	vec3 col = COLOR.rgb;
	int k = int(kind + 0.5);
	if (k == 1 || k == 2) {                       // limewash: weathered in patches, dirty at the foot
		tone = 0.90 + 0.14 * noise(at * 0.7) + 0.07 * (noise(at * 5.0) - 0.5) * fine;
		tone *= mix(0.72, 1.0, smoothstep(0.0, 1.3, at.y + 0.5 * noise(at * 1.7)));
		if (k == 2) {                             // over logs
			float j = joint(at.y, 0.30, 0.16);
			tone *= 1.0 - 0.42 * j;
			col = mix(col, col * vec3(0.92, 0.86, 0.76), noise(vec2(at.x * 0.4, floor(at.y / 0.30) * 7.1)));
		}
	} else if (k == 3) {                          // upright boards
		tone = (0.82 + 0.32 * hash(vec2(floor(at.x / 0.24), 3.0)) * fine + 0.16 * (1.0 - fine)) * (1.0 - 0.5 * joint(at.x, 0.24, 0.12));
		tone *= 0.92 + 0.16 * noise(at * vec2(9.0, 0.8));
	} else if (k == 4) {                          // thatch: straw running down the slope, in courses
		float straw = noise(at * vec2(14.0, 1.1)) * 0.6 + noise(at * vec2(31.0, 2.3)) * 0.4;
		float course = fract(at.y / 0.9 + 0.12 * noise(vec2(at.x * 1.3, 0.0)));
		tone = mix(0.95, 0.66 + 0.50 * straw + 0.12 * course, fine) * (0.84 + 0.30 * noise(at * 0.45));
		col = mix(col, vec3(0.24, 0.27, 0.13), 0.45 * smoothstep(0.62, 0.85, noise(at * 0.55 + 9.0)));     // moss
	} else if (k == 5) {                          // tiles
		float row = floor(at.y / 0.32);
		tone = (0.86 + 0.28 * mix(0.5, hash(vec2(floor(at.x / 0.20 + 0.5 * mod(row, 2.0)), row)), fine)) * (0.88 + 0.22 * noise(at * 0.5));
		tone *= 1.0 - 0.45 * joint(at.y, 0.32, 0.20);
		tone *= 1.0 - 0.22 * joint(at.x + 0.10 * mod(row, 2.0), 0.20, 0.16);
	} else if (k == 6) {                          // shingles, grey with age
		float row = floor(at.y / 0.42);
		tone = (0.78 + 0.40 * mix(0.5, hash(vec2(floor(at.x / 0.13), row)), fine)) * (0.88 + 0.22 * noise(at * 0.6));
		tone *= 1.0 - 0.5 * joint(at.y, 0.42, 0.14);
	} else if (k == 7) {                          // rubble stone
		vec2 q = at / vec2(0.55, 0.32);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		tone = 0.80 + 0.35 * mix(0.5, hash(floor(q)), fine);
		tone *= 1.0 - 0.35 * max(joint(at.y, 0.32, 0.16), 0.0);
	} else if (k == 8) {                          // window glass
		rough = 0.18;
	}
	ALBEDO = col * tone;
	ROUGHNESS = rough;
	SPECULAR = k == 8 ? 0.6 : 0.12;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
