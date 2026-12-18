shader_type canvas_item;

// Perceptual Oklab cube-terrain shader inspired by tommyettinger/isonomicon (ShaderUtils).
// Preserves crisp Nearest pixels, deepens mossy shadows cleanly without chalky highlights,
// warms sunlit bevel edges, and outputs calibrated normal maps for 2.5D DirectionalLight2D.

uniform float chroma_boost : hint_range(0.8, 1.35) = 1.08;
uniform float highlight_compression : hint_range(0.0, 0.25) = 0.08;
uniform float crevice_coolness : hint_range(0.0, 0.12) = 0.028;
uniform vec3 crevice_warm_ink : source_color = vec3(0.16, 0.14, 0.11);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

vec3 srgb_to_oklab(vec3 c) {
	vec3 lin = c * c;
	mat3 m1 = mat3(
		vec3(0.4121656120, 0.2118591070, 0.0883097947),
		vec3(0.5362752080, 0.6807189584, 0.2818474174),
		vec3(0.0514575653, 0.1074065790, 0.6302613616)
	);
	vec3 lms = pow(max(m1 * lin, vec3(0.0)), vec3(1.0 / 3.0));
	mat3 m2 = mat3(
		vec3(+0.2104542553, +1.9779984951, +0.0259040371),
		vec3(+0.7936177850, -2.4285922050, +0.7827717662),
		vec3(-0.0040720468, +0.4505937099, -0.8086757660)
	);
	return m2 * lms;
}

vec3 oklab_to_srgb(vec3 lab) {
	mat3 m3 = mat3(
		vec3(1.0, 1.0, 1.0),
		vec3(+0.3963377774, -0.1055613458, -0.0894841775),
		vec3(+0.2158037573, -0.0638541728, -1.2914855480)
	);
	vec3 lms = m3 * lab;
	vec3 lms3 = lms * lms * lms;
	mat3 m4 = mat3(
		vec3(+4.0767245293, -1.2681437731, -0.0041119885),
		vec3(-3.3072168827, +2.6093323231, -0.7034763098),
		vec3(+0.2307590544, -0.3411344290, +1.7068625689)
	);
	return sqrt(clamp(m4 * lms3, vec3(0.0), vec3(1.0)));
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 snapped_uv = (floor(UV * tex_size) + 0.5) * TEXTURE_PIXEL_SIZE;
	vec4 tex = texture(TEXTURE, snapped_uv) * v_modulate;

	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		vec3 lab = srgb_to_oklab(clamp(tex.rgb, 0.0, 1.0));
		// Perceptual tonal curve: keep lush midtones deep and natural, tame bright highlights
		float mid_l = lab.x;
		lab.x = clamp(mid_l - highlight_compression * smoothstep(0.55, 0.95, mid_l) * mid_l, 0.0, 1.0);
		// Subtle warm golden lift in sunlit areas, cool slate shift in shadow creases
		float shadow_w = 1.0 - smoothstep(0.20, 0.55, lab.x);
		float sun_w = smoothstep(0.50, 0.85, lab.x);
		lab.z = clamp(lab.z - crevice_coolness * shadow_w + (crevice_coolness * 0.55) * sun_w, -0.5, 0.5);
		lab.yz *= chroma_boost;

		vec3 graded = oklab_to_srgb(lab);
		// Soften deepest black outline pixels subtly to warm organic charcoal-ink
		float lum = dot(graded, vec3(0.299, 0.587, 0.114));
		if (lum < 0.11) {
			graded = mix(graded, crevice_warm_ink, 0.35);
		}

		COLOR = vec4(graded, tex.a);
		NORMAL_MAP = texture(NORMAL_TEXTURE, snapped_uv).rgb;
		NORMAL_MAP_DEPTH = 1.0;
	}
}
