shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// V2.0 Phase 2 — Truong Sa Island Terrain PBR Texture Splatting Shader (Metal iOS 60 FPS)
// Blends tileable tropical_grass, seawall_stone, coral_sand, and glossy wet shoreline sand
// with dual-scale anti-tiling macro variation and real tangent-space Normal + Roughness maps.

uniform sampler2D u_grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_grass_rough  : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D u_stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_stone_rough  : filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D u_sand_albedo  : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_sand_normal  : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_sand_rough   : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_uv_scale = 1.0;

varying vec3 v_world_pos;
varying vec4 v_splat;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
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

	// Branch-guarded PBR texture sampling (skips unused biome textures per pixel on Apple Metal!)
	vec3 col = vec3(0.0);
	vec3 nrm = vec3(0.0);
	float rgh = 0.0;

	if (w_grass > 0.005) {
		vec3 g_alb = mix(texture(u_grass_albedo, uv * 1.15).rgb, texture(u_grass_albedo, uv_macro).rgb, 0.30);
		// V4.0 Wave 1: Desaturate neon turf ~22% into natural coastal sea-moss green
		float g_luma = dot(g_alb, vec3(0.299, 0.587, 0.114));
		g_alb = mix(g_alb, vec3(g_luma), 0.22) * vec3(0.95, 0.91, 0.87);
		// Organic turf sunlight & moisture tinting (zero repetitive grid!)
		g_alb *= mix(vec3(0.85, 0.89, 0.83), vec3(1.03, 1.00, 0.88), macro_var);
		col += g_alb * w_grass;
		nrm += texture(u_grass_normal, uv * 1.15).rgb * w_grass;
		rgh += texture(u_grass_rough, uv * 1.15).r * w_grass;
	}

	if (w_stone > 0.005) {
		vec3 st_alb = texture(u_stone_albedo, uv * 1.45).rgb * mix(0.84, 1.00, macro_var);
		col += st_alb * w_stone;
		nrm += texture(u_stone_normal, uv * 1.45).rgb * w_stone;
		rgh += texture(u_stone_rough, uv * 1.45).r * w_stone;
	}

	vec3 sa_alb = vec3(0.70, 0.67, 0.58);
	if (w_sand > 0.005 || underwater_sand > 0.005) {
		sa_alb = mix(texture(u_sand_albedo, uv * 0.95).rgb, texture(u_sand_albedo, uv_macro * 1.2).rgb, 0.28) * 0.86;
		if (w_sand > 0.005) {
			col += sa_alb * w_sand;
			nrm += texture(u_sand_normal, uv * 0.95).rgb * w_sand;
			rgh += texture(u_sand_rough, uv * 0.95).r * w_sand;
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
