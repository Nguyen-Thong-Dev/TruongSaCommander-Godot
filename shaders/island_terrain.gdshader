shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// V8.5.0 -- Truong Sa Island Terrain PBR Texture Splatting Shader (Metal iOS 30/60 FPS, explicit textureGrad)
// Blends tileable tropical_grass, seawall_stone, coral_sand, and glossy wet shoreline sand
// with dual-scale anti-tiling macro variation and real tangent-space Normal maps.

uniform sampler2D u_grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D u_stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D u_sand_albedo  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_sand_normal  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_uv_scale = 1.0;

varying vec3 v_world_pos;
varying vec4 v_splat;

highp float hash21(highp vec2 p) {
	uvec2 q = uvec2(ivec2(round(p)) + ivec2(32768));
	q = 1103515245U * ((q >> 1U) ^ q.yx);
	uint n = 1103515245U * (q.x ^ (q.y >> 3U));
	return float(n) * (1.0 / 4294967295.0);
}

highp float vnoise(highp vec2 p) {
	highp vec2 i = floor(p);
	highp vec2 f = p - i;
	highp vec2 u = f * f * (3.0 - 2.0 * f);
	highp float a = hash21(i);
	highp float b = hash21(i + vec2(1.0, 0.0));
	highp float c = hash21(i + vec2(0.0, 1.0));
	highp float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_splat = COLOR;
}

void fragment() {
	vec2 uv = UV * u_uv_scale;
	// Rotated macro UV to break up repetition across large 600m island expanse
	mat2 rot_m = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	vec2 uv_macro = rot_m * (uv * 0.27) + vec2(0.37, 0.61);

	float macro_var = vnoise(v_world_pos.xz * 0.022) * 0.65 + vnoise(v_world_pos.xz * 0.075) * 0.35;

	// Normalize splat weights with subtle organic noise perturbation along biome boundaries
	float w_grass = max(v_splat.r + (macro_var - 0.5) * 0.14 * step(0.02, v_splat.r) * step(v_splat.r, 0.98), 0.0);
	float w_stone = max(v_splat.g + (macro_var - 0.5) * 0.12 * step(0.02, v_splat.g) * step(v_splat.g, 0.98), 0.0);
	float w_sand  = max(v_splat.b + (macro_var - 0.5) * 0.14 * step(0.02, v_splat.b) * step(v_splat.b, 0.98), 0.0);
	float w_sum = max(w_grass + w_stone + w_sand, 0.0001);
	w_grass /= w_sum;
	w_stone /= w_sum;
	w_sand  /= w_sum;

	// Compute wet/underwater band early so sand branch knows when underwater coral-sand tint is needed
	float wet_band = 1.0 - smoothstep(-0.20, 0.72, v_world_pos.y + (macro_var - 0.5) * 0.28);
	float underwater_sand = 1.0 - smoothstep(-2.4, -0.15, v_world_pos.y);

	// Uniform-control-flow UV gradients computed BEFORE biome branches (eliminates Metal quad-derivative artifacts!)
	vec2 uv_dx = dFdx(uv);
	vec2 uv_dy = dFdy(uv);
	vec2 uvm_dx = dFdx(uv_macro);
	vec2 uvm_dy = dFdy(uv_macro);

	// Branch-guarded PBR texture sampling using explicit textureGrad (skips unused biomes with zero quad-derivative seams!)
	vec3 col = vec3(0.0);
	vec3 nrm = vec3(0.0);

	if (w_grass > 0.005) {
		vec2 uv_g = uv * 1.15;
		vec2 uv_g_dx = uv_dx * 1.15;
		vec2 uv_g_dy = uv_dy * 1.15;
		vec3 g_alb = mix(
			textureGrad(u_grass_albedo, uv_g, uv_g_dx, uv_g_dy).rgb,
			textureGrad(u_grass_albedo, uv_macro, uvm_dx, uvm_dy).rgb,
			0.30
		);
		// V4.0 Wave 1: Desaturate neon turf ~22% into natural coastal sea-moss green
		float g_luma = dot(g_alb, vec3(0.299, 0.587, 0.114));
		g_alb = mix(g_alb, vec3(g_luma), 0.22) * vec3(0.95, 0.91, 0.87);
		// Organic turf sunlight & moisture tinting (zero repetitive grid!)
		g_alb *= mix(vec3(0.85, 0.89, 0.83), vec3(1.03, 1.00, 0.88), macro_var);
		col += g_alb * w_grass;
		nrm += textureGrad(u_grass_normal, uv_g, uv_g_dx, uv_g_dy).rgb * w_grass;
	}

	if (w_stone > 0.005) {
		vec2 uv_st = uv * 1.45;
		vec2 uv_st_dx = uv_dx * 1.45;
		vec2 uv_st_dy = uv_dy * 1.45;
		vec3 st_alb = textureGrad(u_stone_albedo, uv_st, uv_st_dx, uv_st_dy).rgb * mix(0.84, 1.00, macro_var);
		col += st_alb * w_stone;
		nrm += textureGrad(u_stone_normal, uv_st, uv_st_dx, uv_st_dy).rgb * w_stone;
	}

	vec3 sa_alb = vec3(0.70, 0.67, 0.58);
	if (w_sand > 0.005 || underwater_sand > 0.005) {
		vec2 uv_sa = uv * 0.95;
		vec2 uv_sa_dx = uv_dx * 0.95;
		vec2 uv_sa_dy = uv_dy * 0.95;
		sa_alb = mix(
			textureGrad(u_sand_albedo, uv_sa, uv_sa_dx, uv_sa_dy).rgb,
			textureGrad(u_sand_albedo, uv_macro * 1.2, uvm_dx * 1.2, uvm_dy * 1.2).rgb,
			0.28
		) * 0.86;
		if (w_sand > 0.005) {
			col += sa_alb * w_sand;
			nrm += textureGrad(u_sand_normal, uv_sa, uv_sa_dx, uv_sa_dy).rgb * w_sand;
		}
	}

	// Wet exposed beach sand is darker & slightly damp; submerged seabed stays natural ivory coral sand so crystal water shows it!
	float exposed_wet = wet_band * (1.0 - underwater_sand * 0.65);
	col = mix(col, col * vec3(0.64, 0.62, 0.58), exposed_wet * 0.78);
	// Slight sunlit coral-sand brightness on shallow submerged seabed
	col = mix(col, sa_alb * vec3(1.04, 1.05, 0.98), underwater_sand * 0.65);

	float sand_mask = clamp(w_sand, 0.0, 1.0);
	float dry_r = mix(0.93, 0.96, sand_mask);
	float final_r = mix(dry_r, 0.34, exposed_wet * 0.82);

	ALBEDO = col;
	NORMAL_MAP = normalize(nrm * 2.0 - 1.0) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = w_grass * 0.26 + w_sand * 0.42 + w_stone * 0.88;
	ROUGHNESS = clamp(final_r, 0.30, 0.98);
	METALLIC = 0.0;
	SPECULAR = mix(0.16, 0.40, exposed_wet);
}
