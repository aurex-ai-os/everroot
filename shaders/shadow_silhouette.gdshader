shader_type canvas_item;

// Converts a mirrored sprite-copy into a solid cool dark silhouette with smooth alpha
// and slight distance fade near the shadow tip for grounded 2.5D depth.
uniform vec4 shadow_color : source_color = vec4(0.05, 0.08, 0.14, 0.38);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float tip_soft = mix(0.84, 1.0, smoothstep(0.0, 0.75, UV.y));
	COLOR = vec4(shadow_color.rgb, tex.a * shadow_color.a * tip_soft);
}
