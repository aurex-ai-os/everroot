shader_type canvas_item;

// Smooth fluid wind sway with tangent-space normal-map Lambertian lighting and fallback.
uniform float sway_speed : hint_range(0.0, 5.0) = 1.6;
uniform float sway_pixels : hint_range(0.0, 3.0) = 1.4;
uniform float phase_offset : hint_range(0.0, 6.28318) = 0.0;
uniform vec3 outline_warm_tint : source_color = vec3(0.18, 0.16, 0.14);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	float canopy_mask = clamp((0.76 - UV.y) / 0.76, 0.0, 1.0);
	float wave = sin(TIME * sway_speed + phase_offset + UV.y * 3.1)
		+ 0.35 * sin(TIME * sway_speed * 1.7 + phase_offset * 1.3 + UV.x * 4.0);
	vec2 shifted_uv = UV + vec2(wave * sway_pixels * 3.0 * TEXTURE_PIXEL_SIZE.x * canopy_mask, 0.0);

	if (shifted_uv.x < 0.0 || shifted_uv.x > 1.0) {
		COLOR = vec4(0.0);
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	} else {
		vec4 tex = texture(TEXTURE, shifted_uv) * v_modulate;
		if (tex.a > 0.01) {
			float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
			if (lum < 0.13) {
				tex.rgb = mix(tex.rgb, outline_warm_tint, 0.45);
			}
		}
		COLOR = tex;
		vec4 raw_n = texture(NORMAL_TEXTURE, shifted_uv);
		NORMAL_MAP = raw_n.a > 0.05 ? raw_n.rgb : vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 1.0;
	}
}

void light() {
	vec3 n = normalize(NORMAL);
	float ndotl = max(dot(n, LIGHT_DIRECTION), 0.0);
	float lambert = clamp(ndotl * 0.88 + 0.12, 0.0, 1.0);
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * lambert, LIGHT_COLOR.a);
}
