shader_type canvas_item;

// Pixel-crisp directional warm lighting and softened ink-outline tint for entities and terrain.
uniform vec3 outline_warm_tint : source_color = vec3(0.17, 0.14, 0.13);
uniform vec3 sun_rim_tint : source_color = vec3(1.06, 1.03, 0.90);
uniform float outline_softness : hint_range(0.0, 1.0) = 0.55;
uniform float sun_lift : hint_range(0.0, 0.25) = 0.08;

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
		// Soften harsh pure-black outlines into rich warm umber-charcoal
		if (lum < 0.14) {
			tex.rgb = mix(tex.rgb, outline_warm_tint, outline_softness);
		} else {
			// Gentle top-left warm sunlight gradient across sprite surface
			float dir_light = clamp((1.0 - UV.x * 0.55 - UV.y * 0.65), 0.0, 1.0);
			tex.rgb *= mix(vec3(1.0), sun_rim_tint, dir_light * sun_lift * 2.5);
		}
	}

	COLOR = tex;
}
