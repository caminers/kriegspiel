shader_type spatial;
render_mode cull_disabled;
// A tree near enough for its leaves to be seen: cards painted with leaves, lit as parts of one
// crown whichever side of them is seen, with the sun coming through them a little.

uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;

varying float bark;

void vertex() {
	bark = 1.0 - step(0.5, COLOR.a);
	float up = max(VERTEX.y, 0.0);
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX.xz += vec2(sin(TIME * 0.9 + at.x * 1.7), cos(TIME * 0.7 + at.z * 1.3)) * 0.012 * up * up;
}

void fragment() {
	vec4 t = texture(leaves, UV);
	// smaller copies of the picture lose their leaves to the average: give the lost cover back
	vec2 px = UV * vec2(textureSize(leaves, 0));
	float level = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	float cover = t.a * (1.0 + level * 0.30);
	ALBEDO = COLOR.rgb * mix(t.rgb * 1.25, vec3(1.0), bark);
	ALPHA = mix(cover, 1.0, bark);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = COLOR.rgb * 0.45 * (1.0 - bark);
}
