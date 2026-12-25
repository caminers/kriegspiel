shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The ground some units can see, painted once into a picture of the whole map: white seen, black not.
// The test is the umpire's own (Combat.line_of_sight, and Combat.looks for where a unit looks from), so
// what is shown as unseen is what the rules treat as unseen.

const int MOST = 24;

uniform sampler2D height_tex : filter_nearest, repeat_disable;   // metres above sea level
uniform sampler2D tall_tex : filter_nearest, repeat_disable;     // what stands on the ground: metres / 255
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float cell = 0.25;
uniform float reach = 50.0;          // map units a man can see at all
uniform float always = 3.0;          // nearer than this nothing is hidden
uniform float end_clear = 2.5;       // woods and houses this near either end hide nothing
uniform float eye_m = 2.0;
uniform int count = 0;
uniform vec4 body[MOST];             // middle (x, z), half its frontage, half its depth
uniform vec4 facing[MOST];           // its right (x, z) and its front (x, z)

float metres(vec2 p) {
	vec2 g = clamp(p / cell, vec2(0.0), vec2(textureSize(height_tex, 0)) - 1.001);
	ivec2 i = ivec2(g);
	vec2 f = g - vec2(i);
	return mix(mix(texelFetch(height_tex, i, 0).r, texelFetch(height_tex, i + ivec2(1, 0), 0).r, f.x),
		mix(texelFetch(height_tex, i + ivec2(0, 1), 0).r, texelFetch(height_tex, i + ivec2(1, 1), 0).r, f.x), f.y);
}

bool clear_line(vec2 p, vec2 q, float hq) {
	float d = distance(p, q);
	if (d > reach) {
		return false;
	}
	if (d <= always) {
		return true;
	}
	float hp = metres(p) + eye_m;
	int steps = int(ceil(d));
	for (int i = 1; i < steps; i++) {
		float t = float(i) / float(steps);
		vec2 s = mix(p, q, t);
		float ground = metres(s);
		float along = t * d;
		if (along > end_clear && d - along > end_clear) {
			ground += texture(tall_tex, s / map_size).r * 255.0;
		}
		if (ground > mix(hp, hq, t)) {
			return false;
		}
	}
	return true;
}

void fragment() {
	vec2 q = UV * map_size;
	float hq = metres(q) + eye_m;
	bool seen = false;
	for (int i = 0; i < count && !seen; i++) {
		vec2 off = q - body[i].xy;
		vec2 edge = body[i].xy + facing[i].xy * clamp(dot(off, facing[i].xy), -body[i].z, body[i].z)
			+ facing[i].zw * clamp(dot(off, facing[i].zw), -body[i].w, body[i].w);
		seen = clear_line(body[i].xy, q, hq) || clear_line(edge, q, hq);
	}
	COLOR = vec4(vec3(seen ? 1.0 : 0.0), 1.0);
}
