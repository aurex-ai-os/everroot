shader_type canvas_item;

// Unified warm sunlit color-grading and atmospheric post-process shader.
// Uses filter_nearest on screen_texture to preserve crisp pixel-art edges without blur.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec3 shadow_tint : source_color = vec3(0.11, 0.14, 0.16);
uniform vec3 highlight_tint : source_color = vec3(1.04, 0.99, 0.86);
uniform float sun_wash_strength : hint_range(0.0, 0.35) = 0.11;
uniform float contrast : hint_range(0.8, 1.3) = 1.05;
uniform float saturation : hint_range(0.8, 1.4) = 1.12;
uniform float shadow_lift : hint_range(0.0, 0.12) = 0.025;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.24;
uniform float vignette_softness : hint_range(0.2, 1.0) = 0.55;
uniform float rain_overcast : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 src = textureLod(screen_texture, SCREEN_UV, 0.0);
	vec3 col = src.rgb;

	// Luminance-based split toning: cool-slate shadows, warm golden-sunlit highlights
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	// Lift deep blacks slightly into soft charcoal-slate (prevents harsh crushed ink)
	col = mix(col, max(col, shadow_tint), shadow_lift * 2.5 * (1.0 - smoothstep(0.0, 0.35, lum)));

	// Apply gentle S-curve contrast around mid-tones
	col = clamp((col - 0.5) * contrast + 0.5, 0.0, 1.0);

	// Warm highlight tint weighted toward brighter foliage/earth tones
	float hi_mask = smoothstep(0.22, 0.88, lum);
	col *= mix(vec3(1.0), highlight_tint, hi_mask);

	// Controlled vibrancy / saturation boost (softly desaturated during Rain Mode overcast)
	float new_lum = dot(col, vec3(0.299, 0.587, 0.114));
	float eff_sat = mix(saturation, max(0.84, saturation - 0.18), rain_overcast);
	col = mix(vec3(new_lum), col, eff_sat);
	col = mix(col, col * vec3(0.92, 0.96, 1.05), rain_overcast * 0.45);

	// Soft directional top-left warm sunlight wash (dimmed cleanly during rain)
	float sun_dist = distance(SCREEN_UV, vec2(0.18, 0.12));
	float sun_glow = 1.0 - smoothstep(0.0, 1.15, sun_dist);
	col += vec3(0.95, 0.82, 0.48) * (sun_glow * sun_wash_strength * (1.0 - rain_overcast * 0.85) * smoothstep(0.14, 0.65, lum));

	// Gentle dark-slate corner vignette framing the isometric island
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vig_dist = length(centered * vec2(1.0, 0.88));
	float vig = smoothstep(vignette_softness, vignette_softness + 0.42, vig_dist);
	col = mix(col, shadow_tint * 0.85, vig * vignette_strength);

	COLOR = vec4(clamp(col, 0.0, 1.0), src.a);
}
