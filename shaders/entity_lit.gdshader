shader_type canvas_item;

// Pixel-crisp normal-mapped lighting support and softened ink outlines for entities.
uniform vec3 outline_warm_tint : source_color = vec3(0.20, 0.17, 0.15);
uniform float outline_softness : hint_range(0.0, 1.0) = 0.45;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 snapped_uv = (floor(UV * tex_size) + 0.5) * TEXTURE_PIXEL_SIZE;
	vec4 tex = texture(TEXTURE, snapped_uv) * v_modulate;

	if (tex.a > 0.01) {
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		if (lum < 0.13) {
			tex.rgb = mix(tex.rgb, outline_warm_tint, outline_softness);
		}
	}

	COLOR = tex;
	NORMAL_MAP = texture(NORMAL_TEXTURE, snapped_uv).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
