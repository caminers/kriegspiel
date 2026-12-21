shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
// A figure (soldier, horseman, gun, flag) standing on the ground. The node it belongs to is
// stretched to its unit's footprint; the figure keeps its own size, takes its place and facing
// from the node, and its height from the same height picture as the ground.

uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float cell = 0.25;
uniform float base_m = 200.0;
uniform float k = 0.05;
uniform float size = 1.0;            // how much larger than life the figures stand
uniform float tall = 1.0;            // extra height with the relief exaggeration
uniform sampler2D art_tex : source_color, filter_linear_mipmap;   // the painted skin of a figure made as artwork
uniform bool has_art = false;
uniform vec4 coat : source_color = vec4(0.0);   // if alpha is set, the coat colour for every figure

float sample_m(ivec2 t) {
	ivec2 top = textureSize(height_tex, 0) - ivec2(1);
	return texelFetch(height_tex, clamp(t, ivec2(0), top), 0).r;
}

float ground_m(vec2 xz) {
	vec2 g = clamp(xz, vec2(0.0), map_size) / cell;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - vec2(i);
	return mix(mix(sample_m(i), sample_m(i + ivec2(1, 0)), f.x),
		mix(sample_m(i + ivec2(0, 1)), sample_m(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 ax = normalize(MODEL_MATRIX[0].xyz);
	vec3 az = normalize(MODEL_MATRIX[2].xyz);
	vec3 local = VERTEX * size * vec3(1.0, tall, 1.0);
	vec3 world = origin + ax * local.x + az * local.z;
	world.y = (ground_m(origin.xz) - base_m) * k + local.y;
	vec3 n = ax * NORMAL.x + vec3(0.0, 1.0, 0.0) * NORMAL.y + az * NORMAL.z;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// vertex alpha below a half marks the cloth that takes the unit's colour
	vec3 cloth = coat.a > 0.5 ? coat.rgb : INSTANCE_CUSTOM.rgb;
	COLOR.rgb = COLOR.a < 0.5 ? cloth * COLOR.rgb : COLOR.rgb;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = has_art ? texture(art_tex, UV).rgb : COLOR.rgb;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
