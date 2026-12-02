shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lightweight GPU Wind Foliage & Night-Blooming Bang Vuong Shader (Apple Metal 60 FPS)
// Works seamlessly with MultiMeshInstance3D (supports per-instance COLOR variation).

uniform float u_time = 0.0;
uniform float u_wind_strength : hint_range(0.0, 3.0) = 0.45;
uniform float u_sway_amp : hint_range(0.0, 1.0) = 0.16;
uniform float u_sway_freq : hint_range(0.2, 6.0) = 1.65;

uniform vec3 u_base_color : source_color = vec3(0.20, 0.52, 0.22);
uniform vec3 u_under_bounce_color : source_color = vec3(0.30, 0.62, 0.26);
uniform float u_under_bounce_amount : hint_range(0.0, 0.6) = 0.22;
uniform float u_roughness : hint_range(0.1, 1.0) = 0.68;

// Night bloom controls (used by Hoa Bang Vuong 18:30 - 05:30)
uniform float u_night_bloom : hint_range(0.0, 1.0) = 0.0;
uniform float u_bloom_scale_boost : hint_range(0.0, 1.5) = 0.0;
uniform vec3 u_bloom_color : source_color = vec3(1.0, 0.90, 0.94);
uniform float u_bloom_emission : hint_range(0.0, 4.0) = 0.0;

varying vec3 v_local_normal;
varying vec4 v_inst_color;

void vertex() {
	v_inst_color = COLOR;
	v_local_normal = NORMAL;

	// Optional night petal opening boost (Hoa Bang Vuong)
	if (u_bloom_scale_boost > 0.001) {
		float scale_k = 0.48 + u_night_bloom * (0.52 + u_bloom_scale_boost);
		VERTEX *= scale_k;
	}

	// Deterministic world-space phase per tree/cluster so foliage never moves in robotic lockstep
	vec3 inst_origin = MODEL_MATRIX[3].xyz;
	float phase = inst_origin.x * 0.21 + inst_origin.z * 0.17 + VERTEX.y * 0.6;
	float height_weight = clamp((VERTEX.y + 0.5) * 0.45, 0.15, 1.6);

	float gust = sin(u_time * u_sway_freq + phase) * 0.72
		+ cos(u_time * (u_sway_freq * 1.85) + phase * 1.4) * 0.28;
	float flutter = sin(u_time * 3.8 + VERTEX.x * 2.4 + VERTEX.z * 2.1 + phase) * 0.14;

	float wind_k = (0.35 + u_wind_strength * 0.95) * u_sway_amp * height_weight;
	VERTEX.x += (gust + flutter) * wind_k;
	VERTEX.z += (gust * 0.62 - flutter * 0.75) * wind_k;
	VERTEX.y -= abs(gust) * wind_k * 0.12;
}

void fragment() {
	vec3 tint = u_base_color * v_inst_color.rgb;
	// Brighten underside of broad glossy Bang Vuong / coastal leaves so canopies stay vibrant
	float under_mask = clamp(-v_local_normal.y * 0.65 + 0.35, 0.0, 1.0);
	ALBEDO = mix(tint, u_under_bounce_color * v_inst_color.rgb, under_mask * u_under_bounce_amount);
	ROUGHNESS = u_roughness;
	METALLIC = 0.0;
	SPECULAR = 0.35;

	if (u_bloom_emission > 0.001 && u_night_bloom > 0.005) {
		EMISSION = u_bloom_color * (u_night_bloom * u_bloom_emission);
	}
}
