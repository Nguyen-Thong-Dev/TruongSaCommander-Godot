shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Tropical Truong Sa ocean colors
uniform vec3 deep_color : source_color = vec3(0.024, 0.145, 0.285);
uniform vec3 shallow_color : source_color = vec3(0.045, 0.445, 0.560);
uniform vec3 foam_color : source_color = vec3(0.88, 0.95, 0.98);
uniform vec3 sky_tint : source_color = vec3(0.56, 0.78, 0.94);

uniform float wave_speed : hint_range(0.1, 3.0) = 1.0;
uniform float wave_scale : hint_range(0.2, 2.5) = 1.0;
uniform float roughness_base : hint_range(0.02, 0.6) = 0.12;
uniform float metallic_base : hint_range(0.0, 0.5) = 0.06;

// Island shallow lagoon approximation center (X, Z) and radius
uniform vec2 island_center = vec2(0.0, -145.0);
uniform float island_radius = 155.0;

varying vec3 v_world_pos;
varying float v_crest;

// Computes single Gerstner wave offset and accumulates partial derivatives
vec3 gerstner_wave(vec4 wave_dir_steep_len, vec2 pos_xz, float t, inout vec3 tangent, inout vec3 binormal) {
	float steepness = wave_dir_steep_len.z;
	float wavelength = wave_dir_steep_len.w;
	float k = 6.28318530718 / wavelength;
	float c = sqrt(9.8 / k);
	vec2 d = normalize(wave_dir_steep_len.xy);
	float f = k * (dot(d, pos_xz) - c * t);
	float a = (steepness / k) * wave_scale;

	float cos_f = cos(f);
	float sin_f = sin(f);

	tangent += vec3(
		-d.x * d.x * (steepness * sin_f),
		d.x * (steepness * cos_f),
		-d.x * d.y * (steepness * sin_f)
	);
	binormal += vec3(
		-d.x * d.y * (steepness * sin_f),
		d.y * (steepness * cos_f),
		-d.y * d.y * (steepness * sin_f)
	);

	return vec3(
		d.x * (a * cos_f),
		a * sin_f,
		d.y * (a * cos_f)
	);
}

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;

	// Calm waves slightly right around the harbor/island footprint
	float dist_to_island = length(world_pos.xz - island_center);
	float harbor_calm = smoothstep(island_radius * 0.72, island_radius * 1.45, dist_to_island);
	float local_amp = mix(0.45, 1.0, harbor_calm);

	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	vec3 disp = vec3(0.0);

	// 4 layered Gerstner swells (fast ALU-only math for 60 FPS on Apple Metal)
	disp += gerstner_wave(vec4(0.86, 0.51, 0.11 * local_amp, 34.0), world_pos.xz, t, tangent, binormal);
	disp += gerstner_wave(vec4(-0.42, 0.91, 0.09 * local_amp, 21.0), world_pos.xz, t * 1.08, tangent, binormal);
	disp += gerstner_wave(vec4(0.28, -0.96, 0.06 * local_amp, 12.5), world_pos.xz, t * 1.15, tangent, binormal);
	disp += gerstner_wave(vec4(-0.92, -0.39, 0.04 * local_amp, 7.2), world_pos.xz, t * 1.25, tangent, binormal);

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest = clamp(disp.y * 1.45, 0.0, 1.0);
}

void fragment() {
	// Fine procedural ripple normal modulation (0 texture lookups)
	float t = TIME * wave_speed;
	float r1 = sin(v_world_pos.x * 0.55 + t * 1.8) * cos(v_world_pos.z * 0.48 - t * 1.3);
	float r2 = sin((v_world_pos.x * 0.8 - v_world_pos.z * 0.7) * 0.65 + t * 2.2);
	float ripple = (r1 + r2) * 0.5;

	// Shallow turquoise reef halo around Truong Sa Island
	float dist_to_island = length(v_world_pos.xz - island_center);
	float shallow_factor = 1.0 - smoothstep(island_radius * 0.85, island_radius * 1.65, dist_to_island);

	// Schlick Fresnel reflection approximation
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 4.0);

	vec3 water_col = mix(deep_color, shallow_color, clamp(shallow_factor * 0.85 + v_crest * 0.25, 0.0, 1.0));
	water_col = mix(water_col, sky_tint, fresnel * 0.55);

	// White seafoam on steep crests & shoreline edge
	float crest_foam = smoothstep(0.55, 0.92, v_crest + ripple * 0.18) * 0.55;
	float shore_band = 1.0 - smoothstep(0.0, 9.0, abs(dist_to_island - (island_radius * 0.94)));
	float shore_foam = shore_band * smoothstep(-0.2, 0.5, sin(dist_to_island * 1.1 - t * 2.6 + ripple * 2.0)) * 0.65;
	float total_foam = clamp(crest_foam + shore_foam, 0.0, 0.85);

	ALBEDO = mix(water_col, foam_color, total_foam);
	ROUGHNESS = mix(roughness_base + abs(ripple) * 0.04, 0.68, total_foam);
	METALLIC = mix(metallic_base, 0.0, total_foam);
	SPECULAR = 0.65;
}
