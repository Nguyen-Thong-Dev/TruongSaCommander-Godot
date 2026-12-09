shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lightweight GPU Wind Foliage, Alpha-Cutout Leaf Cards, Rooted 3D Grass & Night-Blooming Bang Vuong Shader
// Apple Metal iOS 60 FPS safe: highp phase math (zero FP16 jitter), fast alpha-scissor cutout (zero sorting bugs).
// Backward-compatible with both textured alpha-cutout cards (u_use_texture = true) and untextured meshes.

uniform float u_wind_strength : hint_range(0.0, 3.0) = 0.45;
uniform vec2 u_wind_dir = vec2(-0.7071, 0.7071);
uniform float u_sway_amp : hint_range(0.0, 1.0) = 0.16;
uniform float u_sway_freq : hint_range(0.2, 6.0) = 1.65;
uniform float u_foliage_phase = 0.0;
uniform float u_foliage_flutter_phase = 0.0;

uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool u_use_texture = false;
uniform float u_alpha_scissor : hint_range(0.0, 1.0) = 0.45;
uniform bool u_pin_bottom_uv = false;

uniform vec3 u_base_color : source_color = vec3(0.20, 0.52, 0.22);
uniform vec3 u_under_bounce_color : source_color = vec3(0.30, 0.62, 0.26);
uniform float u_under_bounce_amount : hint_range(0.0, 0.8) = 0.22;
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

	// Deterministic highp world-space phase per tree/tuft so foliage never moves in robotic lockstep
	highp vec3 inst_origin = MODEL_MATRIX[3].xyz;
	highp float phase = inst_origin.x * 0.21 + inst_origin.z * 0.17 + VERTEX.y * 0.6;

	float height_weight = 1.0;
	if (u_pin_bottom_uv) {
		// Pin bottom edge (UV.y >= 0.92) rigidly to ground so 3D grass tufts stay rooted while tips sway
		float tip_t = clamp((0.92 - UV.y) / 0.92, 0.0, 1.0);
		height_weight = pow(tip_t, 1.35) * 1.25;
	} else {
		height_weight = clamp((VERTEX.y + 0.5) * 0.45, 0.15, 1.6);
	}

	highp float t_f = u_foliage_phase * u_sway_freq;
	float gust = sin(t_f + phase) * 0.72
		+ cos(t_f * 1.85 + phase * 1.4) * 0.28;
	float flutter = sin(u_foliage_flutter_phase + VERTEX.x * 2.4 + VERTEX.z * 2.1 + phase) * 0.16;

	// V3.0 Wave 4 + Global Wind: Persistent downwind lean in storm gusts aligned to world u_wind_dir
	vec2 w_world = (dot(u_wind_dir, u_wind_dir) > 1e-4) ? normalize(u_wind_dir) : vec2(-0.7071, 0.7071);
	vec2 w_local_raw = vec2(
		dot(MODEL_MATRIX[0].xz, w_world),
		dot(MODEL_MATRIX[2].xz, w_world)
	);
	vec2 w_local = (dot(w_local_raw, w_local_raw) > 1e-4) ? normalize(w_local_raw) : w_world;
	vec2 w_local_perp = vec2(-w_local.y, w_local.x);

	float wind_k = (0.35 + u_wind_strength * 1.05) * u_sway_amp * height_weight;
	float lean = pow(max(0.0, u_wind_strength - 0.35), 1.28) * u_sway_amp * 1.45 * height_weight;
	vec2 sway_xz = w_local * ((gust * 0.95 + flutter * 0.55) * wind_k + lean)
		+ w_local_perp * ((gust * 0.25 - flutter * 0.72) * wind_k);
	VERTEX.x += sway_xz.x;
	VERTEX.z += sway_xz.y;
	VERTEX.y -= (abs(gust) * wind_k * 0.12 + lean * 0.18);
}

void fragment() {
	vec3 surf_rgb = u_base_color * v_inst_color.rgb;
	if (u_use_texture) {
		vec4 tex = texture(u_albedo_tex, UV);
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = u_alpha_scissor;
		surf_rgb *= tex.rgb;
	}

	// V4.0 Wave 1: Tame neon-green foliage saturation ~18% into natural coastal botanical greens (preserve night blossom glow!)
	vec3 under_rgb = u_under_bounce_color * v_inst_color.rgb;
	if (u_bloom_emission < 0.001) {
		float luma = dot(surf_rgb, vec3(0.299, 0.587, 0.114));
		surf_rgb = mix(surf_rgb, vec3(luma), 0.18) * vec3(0.94, 0.91, 0.89);
		float u_luma = dot(under_rgb, vec3(0.299, 0.587, 0.114));
		under_rgb = mix(under_rgb, vec3(u_luma), 0.18) * vec3(0.94, 0.91, 0.88);
	}

	// Natural leaf underside bounce + subtle sun transmission without plastic sheen
	float under_mask = clamp(-v_local_normal.y * 0.65 + 0.35, 0.0, 1.0);
	float bounce_mix = u_use_texture ? (u_under_bounce_amount * 0.25) : u_under_bounce_amount;
	ALBEDO = mix(surf_rgb, under_rgb, under_mask * bounce_mix);
	BACKLIGHT = under_rgb * u_under_bounce_amount;
	ROUGHNESS = u_roughness;
	METALLIC = 0.0;
	SPECULAR = 0.16;

	if (u_bloom_emission > 0.001 && u_night_bloom > 0.005) {
		vec3 emit_base = u_use_texture ? (surf_rgb * 0.45 + u_bloom_color * 0.55) : u_bloom_color;
		EMISSION = emit_base * (u_night_bloom * u_bloom_emission);
	}
}
