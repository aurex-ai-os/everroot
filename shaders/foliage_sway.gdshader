shader_type canvas_item;

// Pixel-snapped wind sway with normal-map lighting support for painted trees & foliage.
uniform float sway_speed : hint_range(0.0, 5.0) = 1.6;
uniform float sway_pixels : hint_range(0.0, 2.0) = 1.0;
uniform float phase_offset : hint_range(0.0, 6.28318) = 0.0;
uniform vec3 outline_warm_tint : source_color = vec3(0.18, 0.16, 0.14);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	// Strongest near top (UV.y = 0), zero at trunk base (UV.y >= 0.72)
	float canopy_mask = clamp((0.72 - UV.y) / 0.72, 0.0, 1.0);
	float wave = sin(TIME * sway_speed + phase_offset + UV.y * 3.0);
	float pixel_shift = round(wave * sway_pixels * canopy_mask);
	vec2 shifted_uv = UV + vec2(pixel_shift * TEXTURE_PIXEL_SIZE.x, 0.0);

	if (shifted_uv.x < 0.0 || shifted_uv.x > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 snapped_uv = (floor(shifted_uv * tex_size) + 0.5) * TEXTURE_PIXEL_SIZE;
		vec4 tex = texture(TEXTURE, snapped_uv) * v_modulate;
		if (tex.a > 0.01) {
			float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
			if (lum < 0.13) {
				tex.rgb = mix(tex.rgb, outline_warm_tint, 0.45);
			}
		}
		COLOR = tex;
		NORMAL_MAP = texture(NORMAL_TEXTURE, snapped_uv).rgb;
		NORMAL_MAP_DEPTH = 1.0;
	}
}
