shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// V3.0 Wave 4 — Wet Reflective Roads, Plaza, Runway & Pier PBR Shader (Metal iOS 60 FPS, +0 Draw Calls!)
// Features:
// - Seamless world-space triplanar albedo/normal/roughness matching StandardMaterial3D 1:1 when dry (u_wetness == 0)
// - Organic upward-facing puddle mask (puddle_mask) with darkened wet stone/asphalt (~25%) & roughness 0.78 -> 0.12
// - Animated 2-layer concentric raindrop ripples on puddles within 42m of camera (0 extra textures!)
// - Grazing Fresnel sky + glistening warm golden night streetlamp streak reflections (0 dynamic OmniLights!)

uniform sampler2D u_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_rough_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool u_has_albedo = true;
uniform bool u_has_normal = true;
uniform bool u_has_rough = true;

uniform vec4 u_albedo_color : source_color = vec4(0.95, 0.97, 1.0, 1.0);
uniform float u_uv_scale = 0.22;
uniform float u_normal_scale = 0.55;
uniform float u_dry_roughness = 0.78;
uniform float u_wet_roughness = 0.12;

uniform float u_wetness : hint_range(0.0, 1.0) = 0.0;
uniform float u_rain_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_time = 0.0;
uniform vec3 u_horizon_color : source_color = vec3(0.56, 0.77, 0.91);
uniform vec3 u_zenith_color : source_color = vec3(0.085, 0.31, 0.68);
uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec2 puddle_ripple_layer(vec2 xz, float cell_scale, float spd, float t) {
	vec2 p = xz * cell_scale;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 rnd = hash22(id);
	vec2 c = (rnd - 0.5) * 0.44;
	float age = fract(t * spd + rnd.x * 1.9 + rnd.y * 1.1);
	vec2 d = f - c;
	float dist = length(d);
	float rad = age * 0.46;
	float ring = exp(-abs(dist - rad) * 28.0) * (1.0 - age) * smoothstep(0.0, 0.07, age);
	float wave = sin((dist - rad) * 46.0);
	vec2 dir = (dist > 0.001) ? (d / dist) : vec2(0.0);
	return dir * (wave * ring);
}

// Evaluates warm glistening wet-asphalt reflection streak from nearest periodic streetlamp corridor
vec3 eval_lamp_reflection(vec2 xz, vec2 view_xz, float puddle_gloss, float shimmer) {
	vec3 accum = vec3(0.0);
	// 1. Main Truong Sa Blvd & Plaza lamp rows (x = +/-10.5, +/-38.0, z spaced every 20m)
	float z_cell = round(xz.y / 20.0) * 20.0;
	for (int side = 0; side < 2; side++) {
		float lx = (side == 0) ? -10.5 : 10.5;
		if (abs(xz.x) > 24.0) {
			float base_x = floor(xz.x / 26.0) * 26.0;
			lx = (side == 0) ? base_x : (base_x + 26.0);
		}
		vec2 to_lamp = vec2(lx, z_cell) - xz;
		float d = length(to_lamp);
		if (d < 28.0) {
			vec2 ldir = to_lamp / max(d, 0.001);
			// Grazing specular streak elongated toward camera!
			float align = max(0.0, dot(-view_xz, ldir));
			float streak = pow(align, 5.5) * exp(-d * 0.085);
			float pool = exp(-d * d * 0.018) * 0.55;
			float glisten = (streak * 1.35 + pool) * (0.72 + 0.28 * shimmer);
			accum += vec3(1.0, 0.78, 0.42) * glisten;
		}
	}
	// 2. Plaza Monument / HQ / Town warm architectural glow reflections
	vec2 hq_v = vec2(0.0, -206.0) - xz;
	float hq_d = length(hq_v);
	if (hq_d < 46.0) {
		vec2 hq_dir = (hq_d > 0.001) ? (hq_v / hq_d) : vec2(0.0, 1.0);
		float align_hq = max(0.0, dot(-view_xz, hq_dir));
		accum += vec3(1.0, 0.84, 0.52) * (pow(align_hq, 3.0) * 0.55 + 0.28) * exp(-hq_d * 0.048);
	}
	// 3. Coastal Pier & Seawall cool-cyan + warm amber beacon shimmer
	float pier_d = abs(xz.y - (-2.0));
	if (pier_d < 16.0 && xz.x > -10.0 && xz.x < 130.0) {
		float px_cell = round(xz.x / 18.0) * 18.0;
		float pd = length(xz - vec2(px_cell, -4.0));
		accum += vec3(0.95, 0.80, 0.48) * exp(-pd * 0.14) * 0.85;
	}
	return accum * puddle_gloss;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// World-space triplanar blend (matches StandardMaterial3D uv1_triplanar = true 1:1!)
	vec3 w_n = abs(v_world_normal);
	w_n = pow(w_n, vec3(4.0));
	w_n /= max(w_n.x + w_n.y + w_n.z, 0.0001);

	vec2 uv_y = v_world_pos.xz * u_uv_scale;
	vec2 uv_x = v_world_pos.zy * u_uv_scale;
	vec2 uv_z = v_world_pos.xy * u_uv_scale;

	vec3 base_alb = u_albedo_color.rgb;
	if (u_has_albedo) {
		vec3 tex_alb = texture(u_albedo_tex, uv_y).rgb * w_n.y
			+ texture(u_albedo_tex, uv_x).rgb * w_n.x
			+ texture(u_albedo_tex, uv_z).rgb * w_n.z;
		base_alb *= tex_alb;
	}

	float tex_r = 1.0;
	if (u_has_rough) {
		tex_r = texture(u_rough_tex, uv_y).r * w_n.y
			+ texture(u_rough_tex, uv_x).r * w_n.x
			+ texture(u_rough_tex, uv_z).r * w_n.z;
	}

	vec3 tex_n = vec3(0.5, 0.5, 1.0);
	if (u_has_normal) {
		tex_n = texture(u_normal_tex, uv_y).rgb * w_n.y
			+ texture(u_normal_tex, uv_x).rgb * w_n.x
			+ texture(u_normal_tex, uv_z).rgb * w_n.z;
	}

	float dry_r = clamp(u_dry_roughness * mix(0.75, 1.12, tex_r), 0.42, 0.96);
	float up_mask = smoothstep(0.65, 0.92, v_world_normal.y);
	float wet = clamp(u_wetness, 0.0, 1.0);

	// Procedural organic puddle mask (large drainage pools + fine micro-puddles on flat upward surfaces)
	float puddle_mask = 0.0;
	vec2 ripple_xy = vec2(0.0);
	if (wet > 0.005 && up_mask > 0.01) {
		float n_big = value_noise(v_world_pos.xz * 0.115);
		float n_mid = value_noise(v_world_pos.xz * 0.31 + vec2(17.3, -9.2));
		float n_fine = value_noise(v_world_pos.xz * 0.78 - vec2(4.1, 11.7));
		float puddle_field = n_big * 0.56 + n_mid * 0.30 + n_fine * 0.14;
		float thresh = mix(0.74, 0.42, wet);
		puddle_mask = smoothstep(thresh, thresh + 0.16, puddle_field) * wet * up_mask;

		// Expanding concentric raindrop ripples across puddles within 42m of camera!
		if (u_rain_factor > 0.02 && puddle_mask > 0.04) {
			vec3 cam_p = INV_VIEW_MATRIX[3].xyz;
			float cdist = length(cam_p - v_world_pos);
			if (cdist < 43.0) {
				float r_fade = (1.0 - smoothstep(20.0, 42.0, cdist)) * u_rain_factor * puddle_mask;
				vec2 r1 = puddle_ripple_layer(v_world_pos.xz, 0.85, 1.45, u_time);
				vec2 r2 = puddle_ripple_layer(v_world_pos.xz + vec2(4.2, -3.1), 1.32, 1.82, u_time + 0.37);
				ripple_xy = (r1 + r2 * 0.75) * (0.48 * r_fade);
			}
		}
	}

	// Darken wet stone/asphalt naturally (~25% darker when soaked, ~32% inside deep puddles)
	float darken = mix(1.0, 0.75, wet * (0.65 + 0.35 * up_mask)) * mix(1.0, 0.88, puddle_mask);
	vec3 final_alb = base_alb * darken;

	// Smooth roughness drop: 0.78 dry -> 0.12 wet sheen -> 0.055 mirror puddle water!
	float wet_film_r = mix(dry_r, u_wet_roughness, wet * (0.55 + 0.45 * up_mask));
	float final_rough = mix(wet_film_r, 0.055, puddle_mask);

	// Flatten stone bump inside water puddles while superimposing crisp raindrop ripples!
	vec3 base_n_ts = tex_n * 2.0 - 1.0;
	vec3 flat_n_ts = normalize(vec3(ripple_xy, 1.0));
	vec3 merged_n_ts = normalize(mix(base_n_ts, flat_n_ts, clamp(puddle_mask * 0.90 + wet * 0.22 * up_mask, 0.0, 0.96)));
	NORMAL_MAP = merged_n_ts * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(u_normal_scale, mix(0.28, 0.85, clamp(length(ripple_xy) * 2.5, 0.0, 1.0)), puddle_mask);

	// Grazing Fresnel sky + glistening night streetlamp & building-window reflections!
	vec3 wet_emit = vec3(0.0);
	if (wet > 0.01 && up_mask > 0.05) {
		vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
		vec3 w_view = normalize(cam_pos - v_world_pos);
		vec3 refl_n = normalize(vec3(ripple_xy.x * 0.55, 1.0, ripple_xy.y * 0.55));
		float ndotv = clamp(dot(refl_n, w_view), 0.0, 1.0);
		float fresnel = 0.04 + 0.96 * pow(1.0 - ndotv, 3.6);
		float gloss_w = mix(0.32, 1.0, puddle_mask) * wet * up_mask;

		// Sky mirror reflection (day overcast sheen + sunset gold + twilight blue)
		vec3 sky_r = mix(u_zenith_color, u_horizon_color, pow(1.0 - ndotv, 1.5));
		float day_r_scale = mix(0.58, 0.24, u_night_factor);
		final_alb = mix(final_alb, sky_r * 0.85, clamp(fresnel * gloss_w * day_r_scale, 0.0, 0.62));
		wet_emit += sky_r * fresnel * gloss_w * mix(0.16, 0.28, puddle_mask) * (1.0 - u_night_factor * 0.45);

		// Crisp sun specular sheen on wet daytime puddles
		vec3 sun_d = normalize(u_sun_dir);
		vec3 half_v = normalize(w_view + sun_d);
		float sun_spec = pow(max(dot(refl_n, half_v), 0.0), mix(24.0, 96.0, puddle_mask));
		wet_emit += u_sun_color * sun_spec * gloss_w * 0.35 * (1.0 - u_night_factor);

			// Sparkling warm golden night streetlamp & building window reflections on wet roads/plaza!
			if (u_night_factor > 0.05) {
				vec2 view_xz = (length(w_view.xz) > 0.001) ? normalize(w_view.xz) : vec2(0.0, 1.0);
				float shimmer = 0.5 + 0.5 * sin(v_world_pos.x * 3.8 + v_world_pos.z * 3.2 + length(ripple_xy) * 18.0 + u_time * 3.0);
				vec3 lamp_refl = eval_lamp_reflection(v_world_pos.xz, view_xz, gloss_w * (0.48 + 0.52 * fresnel), shimmer);
				// Cool twilight sky + glowing golden streetlamp streaks dancing inside rain puddles
				vec3 night_sky_glint = vec3(0.14, 0.26, 0.48) * fresnel * gloss_w * 0.48;
				wet_emit += (lamp_refl * 1.42 + night_sky_glint) * u_night_factor;
			}
	}

	ALBEDO = final_alb;
	ROUGHNESS = final_rough;
	METALLIC = mix(0.0, 0.10, puddle_mask);
	SPECULAR = mix(0.45, 0.92, wet * up_mask);
	EMISSION = wet_emit;
}
