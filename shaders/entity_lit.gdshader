shader_type canvas_item;

// Normal-mapped Lambertian 2.5D lighting with soft umber outline & missing-normal fallback.
uniform vec3 outline_warm_tint : source_color = vec3(0.20, 0.17, 0.15);
uniform float outline_softness : hint_range(0.0, 1.0) = 0.45;
uniform vec3 fallback_normal = vec3(0.5, 0.5, 1.0);
uniform float water_submerge : hint_range(0.0, 1.0) = 0.0;
uniform float water_clip_uv_y : hint_range(0.5, 1.0) = 0.77;
uniform vec3 water_submerge_tint : source_color = vec3(0.24, 0.56, 0.58);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * v_modulate;
	if (tex.a > 0.01) {
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		if (lum < 0.13) {
			tex.rgb = mix(tex.rgb, outline_warm_tint, outline_softness);
		}
	}
	if (water_submerge > 0.01) {
		float sub_mask = smoothstep(water_clip_uv_y - 0.04, water_clip_uv_y + 0.03, UV.y);
		tex.rgb = mix(tex.rgb, water_submerge_tint, sub_mask * water_submerge * 0.65);
		tex.a *= mix(1.0, 0.0, sub_mask * water_submerge);
	}
	COLOR = tex;

	vec4 raw_n = texture(NORMAL_TEXTURE, UV);
	NORMAL_MAP = raw_n.a > 0.05 ? raw_n.rgb : fallback_normal;
	NORMAL_MAP_DEPTH = 1.0;
}

void light() {
	vec3 n = normalize(NORMAL);
	float ndotl = max(dot(n, LIGHT_DIRECTION), 0.0);
	float lambert = clamp(ndotl * 0.88 + 0.12, 0.0, 1.0);
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * lambert, LIGHT_COLOR.a);
}
