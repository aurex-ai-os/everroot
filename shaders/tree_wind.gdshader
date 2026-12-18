shader_type canvas_item;

// Smooth ground-locked foliage wind sway shader with normal-mapped diffuse lighting
// and matching shadow-pass mode so canopies and ground shadows sway in lockstep.
uniform float sway_speed : hint_range(0.0, 6.0) = 1.65;
uniform float sway_strength : hint_range(0.0, 18.0) = 6.0;
uniform float phase_offset : hint_range(0.0, 6.28318) = 0.0;
uniform vec3 outline_warm_tint : source_color = vec3(0.18, 0.16, 0.14);
uniform bool is_shadow = false;
uniform vec4 shadow_color : source_color = vec4(0.05, 0.08, 0.14, 0.38);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
	// Anchor UV.y near 1.0 firmly at the trunk/ground contact point (0 sway)
	// and apply smooth progressive horizontal wind sway toward the upper canopy (UV.y -> 0.0).
	float canopy_t = clamp((0.92 - UV.y) / 0.92, 0.0, 1.0);
	float sway_weight = canopy_t * canopy_t;
	float wave = sin(TIME * sway_speed + phase_offset)
		+ 0.35 * sin(TIME * sway_speed * 2.13 + phase_offset * 1.7);
	VERTEX.x += wave * sway_strength * sway_weight;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * v_modulate;
	if (is_shadow) {
		float tip_soft = clamp(UV.y * 1.45 + 0.35, 0.35, 1.0);
		COLOR = vec4(shadow_color.rgb, tex.a * shadow_color.a * tip_soft);
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	} else {
		if (tex.a > 0.01) {
			float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
			if (lum < 0.13) {
				tex.rgb = mix(tex.rgb, outline_warm_tint, 0.45);
			}
		}
		COLOR = tex;
		vec4 raw_n = texture(NORMAL_TEXTURE, UV);
		NORMAL_MAP = raw_n.a > 0.05 ? raw_n.rgb : vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 1.0;
	}
}

void light() {
	if (is_shadow) {
		LIGHT = vec4(0.0);
	} else {
		vec3 n = normalize(NORMAL);
		float ndotl = max(dot(n, LIGHT_DIRECTION), 0.0);
		float lambert = clamp(ndotl * 0.88 + 0.12, 0.0, 1.0);
		LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * lambert, LIGHT_COLOR.a);
	}
}
