shader_type canvas_item;

// Seamless animated isometric water shader with continuous world-space ripples,
// bobbing sunlight caustics, normal-mapped specular shimmer, and interactive player wake rings.

uniform vec2 player_world_pos = vec2(-9999.0, -9999.0);
uniform float player_in_water = 0.0;
uniform float player_speed_norm = 0.0;
uniform float rain_strength = 0.0;

uniform vec3 shallow_tint : source_color = vec3(0.42, 0.78, 0.74);
uniform vec3 deep_tint : source_color = vec3(0.10, 0.34, 0.40);
uniform vec3 foam_tint : source_color = vec3(0.86, 0.96, 0.93);

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	// Project world position cleanly onto continuous isometric water surface UVs
	vec2 w = v_world_pos * 0.055;
	float t = TIME;

	float n1 = smooth_noise(w + vec2(t * 0.45, t * 0.28));
	float n2 = smooth_noise(w * 1.85 - vec2(t * 0.35, -t * 0.42));
	float caustic = smoothstep(0.56, 0.88, n1 * 0.55 + n2 * 0.45);

	// Water depth gradient passed in COLOR.g (0.0 shallow bank cyan -> 1.0 deep center teal-blue)
	float depth_t = clamp(COLOR.g, 0.0, 1.0);
	float swell = 0.5 + 0.5 * sin(v_world_pos.x * 0.14 + v_world_pos.y * 0.22 + t * 2.1);

	vec3 base_col = mix(shallow_tint, deep_tint, smoothstep(0.08, 0.88, depth_t));
	base_col = mix(base_col, shallow_tint, 0.18 * swell + 0.18 * n1 * (1.0 - depth_t * 0.6));
	base_col += vec3(0.22, 0.34, 0.36) * caustic * mix(0.85, 0.45, depth_t);

	// Specular sky/sun glints
	float glint = smoothstep(0.84, 0.96, n1 * n2 * 2.2) * (1.0 - rain_strength * 0.75);
	base_col = mix(base_col, foam_tint, glint * 0.55);

	// Soft edge foam using pond shore proximity passed in COLOR.r
	float shore_factor = COLOR.r;
	float edge_wave = 0.5 + 0.5 * sin(t * 3.0 + v_world_pos.x * 0.2 + v_world_pos.y * 0.2);
	float edge_foam = smoothstep(0.28, 0.0, shore_factor) * (0.45 + 0.55 * edge_wave);
	base_col = mix(base_col, foam_tint, edge_foam * 0.48);

	// Interactive concentric ripple wake around wading / floating player (2:1 isometric ellipse)
	float ripple_norm_dx = 0.0;
	float ripple_norm_dy = 0.0;
	if (player_in_water > 0.01) {
		vec2 rel = v_world_pos - player_world_pos;
		rel.y *= 2.0; // Isometric foreshortening compensation
		float dist = length(rel);
		if (dist < 44.0) {
			float fade = (1.0 - smoothstep(4.0, 44.0, dist)) * player_in_water;
			float freq = 0.62;
			float phase = dist * freq - t * (4.4 + 3.2 * player_speed_norm);
			float ring = pow(max(0.0, sin(phase)), 3.0) * fade;
			float inner_collar = (1.0 - smoothstep(6.0, 14.0, dist)) * player_in_water;
			base_col = mix(base_col, foam_tint, clamp(ring * (0.45 + 0.40 * player_speed_norm) + inner_collar * 0.45, 0.0, 0.85));
			vec2 dir = dist > 0.1 ? (rel / dist) : vec2(0.0);
			float dr = cos(phase) * fade * 0.45;
			ripple_norm_dx += dir.x * dr;
			ripple_norm_dy += dir.y * dr;
		}
	}

	// Random procedural raindrop splash rings on the pond surface when Rain Mode is active
	if (rain_strength > 0.02) {
		vec2 drop_grid = vec2(v_world_pos.x, v_world_pos.y * 2.0) * 0.085;
		vec2 cell = floor(drop_grid);
		vec2 local = fract(drop_grid) - 0.5;
		float h = hash21(cell);
		float cycle = fract(t * 1.45 + h * 7.3);
		float radius = cycle * 0.42;
		float ring_d = abs(length(local - (vec2(hash21(cell + 3.1), hash21(cell + 9.7)) - 0.5) * 0.35) - radius);
		float splash = (1.0 - smoothstep(0.02, 0.075, ring_d)) * (1.0 - cycle) * rain_strength;
		base_col = mix(base_col, foam_tint, clamp(splash * 0.72, 0.0, 0.75));
	}

	// Dynamic normal map so DirectionalLight2D and Lantern/Shrine shimmer across waves
	float wave_dx = (n1 - n2) * 0.22 + cos(v_world_pos.x * 0.16 + t * 2.4) * 0.08 + ripple_norm_dx;
	float wave_dy = (n2 - 0.5) * 0.20 + sin(v_world_pos.y * 0.24 - t * 1.9) * 0.08 + ripple_norm_dy;
	vec3 nrm = normalize(vec3(wave_dx, wave_dy, 1.0));

	float wave_alpha = clamp(0.24 + depth_t * 0.38 + caustic * 0.10 + glint * 0.14, 0.0, 0.72);
	COLOR = vec4(base_col, wave_alpha);
	NORMAL_MAP = nrm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;
}
