shader_type canvas_item;

// Smooth painterly normal-mapped lighting and subtle ink softening for entities & characters.
uniform vec3 outline_warm_tint : source_color = vec3(0.20, 0.17, 0.15);
uniform float outline_softness : hint_range(0.0, 1.0) = 0.45;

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

	COLOR = tex;
	NORMAL_MAP = texture(NORMAL_TEXTURE, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}
