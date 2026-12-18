shader_type canvas_item;

// Gentle warm flame shimmer and normal-map lighting for hand-drawn campfire sprites.
uniform float flicker_speed : hint_range(1.0, 14.0) = 6.5;
uniform float sway_strength : hint_range(0.0, 0.03) = 0.008;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	// Detect warm luminous flame pixels (high red, lower blue, upper-middle region)
	float fire_mask = smoothstep(0.62, 0.92, base.r)
		* (1.0 - smoothstep(0.35, 0.72, base.b))
		* clamp((0.68 - UV.y) / 0.55, 0.0, 1.0);

	float wave = sin(TIME * flicker_speed + UV.y * 14.0) * 0.65
		+ cos(TIME * flicker_speed * 1.6 + UV.x * 18.0) * 0.35;
	vec2 shimmer_uv = UV + vec2(wave * sway_strength * fire_mask, -abs(wave) * sway_strength * 0.5 * fire_mask);

	vec4 tex = texture(TEXTURE, clamp(shimmer_uv, vec2(0.0), vec2(1.0))) * v_modulate;
	float pulse = 0.95 + 0.09 * sin(TIME * (flicker_speed * 1.25));
	tex.rgb = mix(tex.rgb, tex.rgb * vec3(1.12, 1.04, 0.88) * pulse, fire_mask);

	COLOR = tex;
	NORMAL_MAP = texture(NORMAL_TEXTURE, clamp(shimmer_uv, vec2(0.0), vec2(1.0))).rgb;
	NORMAL_MAP_DEPTH = 0.9;
}
