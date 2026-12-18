shader_type canvas_item;

// Smooth 4-tap bilinear Oklab palette decoder ported from tommyettinger/isonomicon.
// Looks up individual texels by integer index before smoothly interpolating decoded RGBA colors.

uniform sampler2D palette_tex : filter_nearest, repeat_disable;
uniform float palette_row : hint_range(0.0, 1.0) = 0.03137;
uniform float lightness_offset : hint_range(0.0, 1.0) = 0.44;
uniform float chroma_scale : hint_range(0.0, 1.0) = 0.72;
uniform float anim_speed : hint_range(0.0, 16.0) = 8.0;
uniform int frame_count : hint_range(1, 16) = 4;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

vec4 decode_oklab_data(vec4 data, vec3 tgt) {
	if (data.a < 0.01) {
		return vec4(0.0);
	}
	vec3 tgt2 = tgt * tgt;

	mat3 m1 = mat3(
		vec3(0.4121656120, 0.2118591070, 0.0883097947),
		vec3(0.5362752080, 0.6807189584, 0.2818474174),
		vec3(0.0514575653, 0.1074065790, 0.6302613616)
	);
	vec3 lms = pow(max(m1 * tgt2, vec3(0.0)), vec3(1.0 / 3.0));

	mat3 m2 = mat3(
		vec3(+0.2104542553, +1.9779984951, +0.0259040371),
		vec3(+0.7936177850, -2.4285922050, +0.7827717662),
		vec3(-0.0040720468, +0.4505937099, -0.8086757660)
	);
	vec3 lab = m2 * lms;

	float index_y = data.g * (254.0 / 255.0);
	lab.x = clamp(lab.x + index_y + lightness_offset - 0.75, 0.0, 1.0);
	lab.yz = clamp(lab.yz * (2.0 * data.b) * (0.5 + chroma_scale), -1.0, 1.0);

	mat3 m3 = mat3(
		vec3(1.0, 1.0, 1.0),
		vec3(+0.3963377774, -0.1055613458, -0.0894841775),
		vec3(+0.2158037573, -0.0638541728, -1.2914855480)
	);
	vec3 lms2 = m3 * lab;
	vec3 lms3 = lms2 * lms2 * lms2;

	mat3 m4 = mat3(
		vec3(+4.0767245293, -1.2681437731, -0.0041119885),
		vec3(-3.3072168827, +2.6093323231, -0.7034763098),
		vec3(+0.2307590544, -0.3411344290, +1.7068625689)
	);
	vec3 out_srgb = sqrt(clamp(m4 * lms3, vec3(0.0), vec3(1.0)));
	return vec4(out_srgb, data.a);
}

void fragment() {
	float count_f = float(max(frame_count, 1));
	int frame_idx = int(floor(mod(TIME * anim_speed, count_f)));
	vec2 frame_uv = vec2((UV.x + float(frame_idx)) / count_f, UV.y);

	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 coord = frame_uv * tex_size - 0.5;
	vec2 base = floor(coord);
	vec2 f = coord - base;

	vec2 uv00 = (base + vec2(0.5, 0.5)) * TEXTURE_PIXEL_SIZE;
	vec2 uv10 = (base + vec2(1.5, 0.5)) * TEXTURE_PIXEL_SIZE;
	vec2 uv01 = (base + vec2(0.5, 1.5)) * TEXTURE_PIXEL_SIZE;
	vec2 uv11 = (base + vec2(1.5, 1.5)) * TEXTURE_PIXEL_SIZE;

	vec4 d00 = textureLod(TEXTURE, uv00, 0.0);
	vec4 d10 = textureLod(TEXTURE, uv10, 0.0);
	vec4 d01 = textureLod(TEXTURE, uv01, 0.0);
	vec4 d11 = textureLod(TEXTURE, uv11, 0.0);

	vec4 c00 = decode_oklab_data(d00, textureLod(palette_tex, vec2(d00.r * (254.0 / 255.0), palette_row), 0.0).rgb);
	vec4 c10 = decode_oklab_data(d10, textureLod(palette_tex, vec2(d10.r * (254.0 / 255.0), palette_row), 0.0).rgb);
	vec4 c01 = decode_oklab_data(d01, textureLod(palette_tex, vec2(d01.r * (254.0 / 255.0), palette_row), 0.0).rgb);
	vec4 c11 = decode_oklab_data(d11, textureLod(palette_tex, vec2(d11.r * (254.0 / 255.0), palette_row), 0.0).rgb);

	vec4 smooth_col = mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
	if (smooth_col.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		COLOR = vec4(smooth_col.rgb * v_modulate.rgb, smooth_col.a * v_modulate.a);
		NORMAL_MAP = texture(NORMAL_TEXTURE, frame_uv).rgb;
		NORMAL_MAP_DEPTH = 0.85;
	}
}
