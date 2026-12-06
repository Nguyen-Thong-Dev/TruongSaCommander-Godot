shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// V3.0 Wave 4 — Smooth Trochoidal Storm Ocean & Crystal-Clear Coral Reefs (Metal iOS 60 FPS)
// Features:
// - 1:1 CPU<->GPU Trochoidal Steepness Limiter (sum(Q_i*k_i*A_i) <= 0.72 -> zero folded triangles at 3.2m storms!)
// - 3-Octave Multi-Scale Normal Maps + Horizon Anti-Aliasing (crisp near glints, zero far pixel shimmer)
// - Wind-aligned Langmuir Foam Streaks + Breaking Crest Whitecaps + Backlit Emerald Subsurface Scattering
// - Procedural Raindrop Ripple Rings within 45m around camera during rain/storm (zero extra texture fetches)
// - Seamless Horizon Fog Blend + Crystal-clear Beer-Lambert Coral Shallows + Underwater Snell's Window

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D u_ocean_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_time = 0.0;
uniform float u_wave_height : hint_range(0.0, 9.5) = 0.62;
uniform float u_battery_saver : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_sat_islands[8];

uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform vec3 u_zenith_color : source_color = vec3(0.075, 0.25, 0.56);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_rain_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_wind_strength : hint_range(0.0, 2.5) = 0.35;
uniform vec2 u_wind_dir = vec2(0.891, 0.454);
uniform vec2 u_wind_uv_phase = vec2(0.0, 0.0);

// Kelvin V-wake vessel telemetry (SSN-189 & auxiliary craft)
uniform vec2 u_sub_pos = vec2(68.0, 18.0);
uniform vec2 u_sub_dir = vec2(1.0, 0.0);
uniform float u_sub_speed = 0.0;
uniform float u_sub_surf = 1.0;

uniform vec2 u_aux_pos = vec2(106.0, -16.5);
uniform vec2 u_aux_dir = vec2(0.7, -0.7);
uniform float u_aux_speed = 0.0;

uniform vec3 u_deep_color : source_color = vec3(0.012, 0.095, 0.215);
uniform vec3 u_shallow_color : source_color = vec3(0.036, 0.475, 0.545);
uniform vec3 u_sss_color : source_color = vec3(0.04, 0.46, 0.42);
uniform vec3 u_foam_color : source_color = vec3(0.88, 0.91, 0.94);

varying vec3 v_world_pos;
varying float v_crest_foam;
varying float v_wave_y;
varying float v_shore_ratio;
varying float v_cam_dist;

float truong_sa_shore_r(float angle) {
	float rx = 304.0;
	float c = cos(angle);
	float s = sin(angle);
	float rz = 162.0 + (0.5 - 0.5 * s) * 22.0;
	float p = 2.45;
	float base_e = 1.0 / pow(
		pow(max(abs(c) / rx, 1e-6), p) + pow(max(abs(s) / rz, 1e-6), p),
		1.0 / p
	);
	float organic =
		sin(angle * 2.0 + 0.4) * 5.2
		+ cos(angle * 3.0 - 0.8) * 3.6
		+ sin(angle * 5.0 + 1.2) * 1.8;
	float d_ang = mod(angle - 1.38 + 3.14159265, 6.2831853) - 3.14159265;
	float harbor = abs(d_ang) < 0.48 ? -cos((d_ang / 0.48) * 1.5707963) * 9.5 : 0.0;
	return base_e + organic + harbor;
}

void add_gerstner_limited(
	vec2 xz, vec2 dir, float wavelength, float base_steep, float amp, float spd,
	float storm_gain, float q_compress,
	inout vec3 disp, inout vec3 tangent, inout vec3 binormal, inout float foam_acc
) {
	float k = 6.2831853 / wavelength;
	float c = sqrt(9.81 / k) * spd;
	vec2 d = normalize(dir);
	float f = k * (dot(d, xz) - c * u_time);
	float wa = k * amp;
	float q = min((base_steep * storm_gain) / max(wa, 1e-4), 2.8) * q_compress;

	float cos_f = cos(f);
	float sin_f = sin(f);

	disp.x += d.x * (q * amp * cos_f);
	disp.y += amp * sin_f;
	disp.z += d.y * (q * amp * cos_f);

	tangent += vec3(
		-d.x * d.x * (q * wa * sin_f),
		d.x * (wa * cos_f),
		-d.x * d.y * (q * wa * sin_f)
	);
	binormal += vec3(
		-d.x * d.y * (q * wa * sin_f),
		d.y * (wa * cos_f),
		-d.y * d.y * (q * wa * sin_f)
	);

	// Accumulate smooth breaking-crest energy (peaks sharply on high crests, zero in troughs)
	foam_acc += pow(max(0.0, sin_f), 1.6) * (wa * 1.45 + q * wa * 0.65);
}

float eval_kelvin_wake(vec2 xz, vec2 ship_pos, vec2 ship_dir, float ship_speed, float max_len, float beam) {
	if (ship_speed < 0.15) {
		return 0.0;
	}
	vec2 fwd = normalize(ship_dir);
	vec2 right = vec2(-fwd.y, fwd.x);
	vec2 rel = xz - ship_pos;
	float behind = -dot(rel, fwd);
	if (behind < -beam || behind > max_len) {
		return 0.0;
	}
	float lateral = abs(dot(rel, right));
	float half_w = beam * 0.45 + max(behind, 0.0) * 0.355;
	float arm_dist = abs(lateral - half_w);
	float arm = exp(-arm_dist * arm_dist / (beam * 0.65 + max(behind, 0.0) * 0.08));
	float stern = exp(-lateral * lateral / max(beam * beam * 0.35, 1.0)) * smoothstep(max_len * 0.55, 0.0, behind);
	float fade = smoothstep(-beam, beam * 0.5, behind) * (1.0 - smoothstep(max_len * 0.35, max_len, behind));
	float ripples = 0.65 + 0.35 * sin(behind * 0.65 - u_time * 4.5 + lateral * 0.35);
	float spd_factor = clamp(ship_speed / 8.0, 0.0, 1.0);
	return clamp((arm * 0.85 + stern * 0.75) * fade * ripples * spd_factor, 0.0, 1.0);
}

// Lightweight hash & expanding concentric raindrop ring normal perturbation (0 texture reads!)
vec2 rain_hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec2 eval_rain_ripple_layer(vec2 xz, float cell_scale, float speed, float t) {
	vec2 p = xz * cell_scale;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 rnd = rain_hash22(id);
	vec2 center = (rnd - 0.5) * 0.46;
	float age = fract(t * speed + rnd.x * 1.7 + rnd.y * 0.9);
	vec2 d = f - center;
	float dist = length(d);
	float radius = age * 0.46;
	float band = exp(-abs(dist - radius) * 26.0) * (1.0 - age) * smoothstep(0.0, 0.08, age);
	float wave = sin((dist - radius) * 44.0);
	vec2 dir = (dist > 0.001) ? (d / dist) : vec2(0.0);
	return dir * (wave * band);
}

void vertex() {
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 xz = world_p.xz;

	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam_pos.xz - xz);
	float dist_atten = clamp(1.0 - smoothstep(1400.0, 5200.0, cam_dist), 0.08, 1.0);

	// Truong Sa superellipse calming & Early-Z plateau cutout (never floods y = +2.4m island!)
	vec2 ts_rel = xz - vec2(0.0, -240.0);
	float ts_dist = length(ts_rel);
	float ts_ang = (ts_dist > 0.001) ? atan(ts_rel.y, ts_rel.x) : 0.0;
	float ts_shore = truong_sa_shore_r(ts_ang);
	float island_calm = smoothstep(ts_shore * 1.04, ts_shore * 1.62, ts_dist);

	// Sheltered SW Fishing Lock basin x in [-285,-148], z in [-118,-42]
	float lock_dx = max(max(-285.0 - xz.x, xz.x - (-148.0)), 0.0);
	float lock_dz = max(max(-118.0 - xz.y, xz.y - (-42.0)), 0.0);
	float lock_calm = mix(0.10, 1.0, smoothstep(0.0, 26.0, length(vec2(lock_dx, lock_dz))));

	// V7.1.1 1:1 Harbor Shelter (Naval Harbor + Outer Frigate Pier HQ-179 berth + Mainland Civilian Port -> 0.10 inside, 1.0 outside)
	float nav_dx = max(max(4.0 - xz.x, xz.x - 415.0), 0.0);
	float nav_dz = max(max(-86.0 - xz.y, xz.y - 148.0), 0.0);
	float nav_calm = mix(0.10, 1.0, smoothstep(0.0, 48.0, length(vec2(nav_dx, nav_dz))));

	float civ_dx = max(max(-126.0 - xz.x, xz.x - 4.0), 0.0);
	float civ_dz = max(max(-92.0 - xz.y, xz.y - 12.0), 0.0);
	float civ_calm = mix(0.10, 1.0, smoothstep(0.0, 42.0, length(vec2(civ_dx, civ_dz))));

	float harbor_calm = min(nav_calm, civ_calm);

	// 8-slot Satellite Island anti-flood shelter & dry-core depression (slots 0..5 active, 6..7 reserved)
	// Tightened into dry core (el < 0.72) so landing piers, bays & Da Tay lagoon match CPU Y=0.00m 1:1!
	float sat_calm = 1.0;
	float sat_depress = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 sm = u_sat_islands[i];
		if (sm.z <= 0.001 || sm.w <= 0.001) {
			continue;
		}
		vec2 srel = (xz - sm.xy) / sm.zw;
		float el = length(srel);
		sat_calm = min(sat_calm, smoothstep(1.04, 1.68, el));
		sat_depress = max(sat_depress, 1.0 - smoothstep(0.55, 0.72, el));
	}

	float H = u_wave_height * dist_atten * island_calm * lock_calm * harbor_calm * sat_calm;

	// V7.0.0 Force-12 14m Swell Stretch: uses GLOBAL u_wave_height so k & c stay spatially uniform (zero phase ripping!)
	float swell_stretch = smoothstep(2.2, 6.6, u_wave_height);
	float len0 = mix(146.0, 245.0, swell_stretch);
	float len1 = mix( 94.0, 160.0, swell_stretch);
	float len2 = mix( 58.0,  98.0, swell_stretch);
	float len3 = 35.0;
	float len4 = 19.5;
	float len5 = 11.2;

	float a0 = H * 0.56;
	float a1 = H * 0.38;
	float a2 = H * 0.25;
	float a3 = min(H * 0.16, 0.65);
	float a4 = min(H * 0.09, 0.28);
	float a5 = min(H * 0.05, 0.14);

	// Trochoidal Steepness Limiter: sum(Q_i * k_i * A_i) <= 0.72 (exact 1:1 with OceanPhysics.gd!)
	float storm_gain = clamp(H / 1.9, 0.20, 1.35);
	float wa0 = (6.2831853 / len0) * a0;
	float wa1 = (6.2831853 / len1) * a1;
	float wa2 = (6.2831853 / len2) * a2;
	float wa3 = (6.2831853 / len3) * a3;
	float wa4 = (6.2831853 / len4) * a4;
	float wa5 = (6.2831853 / len5) * a5;
	float sum_qka = 0.0;
	sum_qka += min((0.24 * storm_gain) / max(wa0, 1e-4), 2.8) * wa0;
	sum_qka += min((0.21 * storm_gain) / max(wa1, 1e-4), 2.8) * wa1;
	sum_qka += min((0.17 * storm_gain) / max(wa2, 1e-4), 2.8) * wa2;
	sum_qka += min((0.14 * storm_gain) / max(wa3, 1e-4), 2.8) * wa3;
	sum_qka += min((0.10 * storm_gain) / max(wa4, 1e-4), 2.8) * wa4;
	sum_qka += min((0.08 * storm_gain) / max(wa5, 1e-4), 2.8) * wa5;
	float q_compress = (sum_qka > 0.72) ? (0.72 / sum_qka) : 1.0;

	vec3 disp = vec3(0.0);
	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	float foam_acc = 0.0;

	// 6 Incommensurate Gerstner Waves (1:1 synchronized with OceanPhysics.gd!)
	add_gerstner_limited(xz, vec2( 0.891,  0.454), len0, 0.24, a0, 1.05, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, vec2(-0.418,  0.908), len1, 0.21, a1, 1.24, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, vec2( 0.276, -0.961), len2, 0.17, a2, 1.48, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, vec2(-0.858, -0.514), len3, 0.14, a3, 1.82, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, vec2( 0.642, -0.767), len4, 0.10, a4, 2.25, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, vec2(-0.194,  0.981), len5, 0.08, a5, 2.75, storm_gain, q_compress, disp, tangent, binormal, foam_acc);

	float wave_y_pure = disp.y;

	// Depress ocean surface inside Truong Sa dry core (excluding SW Fishing Lock) & satellite island cores
	float lock_pit_dx = max(max(-288.0 - xz.x, xz.x - (-144.0)), 0.0);
	float lock_pit_dz = max(max(-122.0 - xz.y, xz.y - (-40.0)), 0.0);
	float lock_basin_mask = 1.0 - smoothstep(0.0, 4.0, length(vec2(lock_pit_dx, lock_pit_dz)));
	float island_depress = (1.0 - smoothstep(ts_shore * 0.90, ts_shore * 0.98, ts_dist)) * (1.0 - lock_basin_mask);
	float beach_depress = (1.0 - smoothstep(ts_shore * 0.96, ts_shore * 1.03, ts_dist)) * (1.0 - lock_basin_mask);
	disp.y -= 4.5 * island_depress + 0.35 * beach_depress + 0.85 * sat_depress;

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));
	TANGENT = normalize(tangent);
	BINORMAL = normalize(binormal);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest_foam = foam_acc;
	v_wave_y = wave_y_pure;
	v_shore_ratio = ts_dist / max(ts_shore, 1.0);
	v_cam_dist = cam_dist;
}

void fragment() {
	// 1. V3.0 3-Octave Multi-Scale Rotated Normal Maps + Smooth Horizon Anti-Aliasing
	float near_fade = 1.0 - smoothstep(26.0, 145.0, v_cam_dist);
	float mid_fade = 1.0 - smoothstep(130.0, 560.0, v_cam_dist);
	float far_aa = 1.0 - smoothstep(320.0, 1850.0, v_cam_dist);
	mat2 nrot1 = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	mat2 nrot2 = mat2(vec2(0.588, 0.809), vec2(-0.809, 0.588));
	float wind_spd_mul = 0.85 + u_wind_strength * 0.55;
	vec2 w_dir = (dot(u_wind_dir, u_wind_dir) > 1e-4) ? normalize(u_wind_dir) : vec2(0.891, 0.454);
	vec2 w_perp = vec2(-w_dir.y, w_dir.x);

	vec2 nuv1 = v_world_pos.xz * 0.019 - u_wind_uv_phase;
	vec2 nuv2 = (nrot1 * v_world_pos.xz) * 0.052 + vec2(-u_time * 0.021, u_time * 0.026) * wind_spd_mul;
	vec2 nuv3 = (nrot2 * v_world_pos.xz) * 0.138 + vec2(u_time * 0.031, -u_time * 0.025) * wind_spd_mul;

	vec3 n1 = texture(u_ocean_normal, nuv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(u_ocean_normal, nuv2).rgb * 2.0 - 1.0;
	vec3 n3 = texture(u_ocean_normal, nuv3).rgb * 2.0 - 1.0;

	vec2 n_xy = n1.xy * (0.58 * far_aa) + n2.xy * (0.62 * mid_fade) + n3.xy * (0.42 * near_fade);

	// Raindrop concentric ripple rings within 45m of camera during rain/storm
	if (u_rain_factor > 0.02 && v_cam_dist < 46.0) {
		float rain_mask = u_rain_factor * (1.0 - smoothstep(22.0, 45.0, v_cam_dist));
		vec2 rip_a = eval_rain_ripple_layer(v_world_pos.xz, 0.72, 1.35, u_time);
		vec2 rip_b = eval_rain_ripple_layer(v_world_pos.xz + vec2(3.7, -2.1), 1.12, 1.68, u_time + 0.43);
		n_xy += (rip_a + rip_b * 0.78) * (0.52 * rain_mask);
	}
	vec3 n_detail = normalize(vec3(n_xy, max(0.35, n1.z * n2.z)));

	// Scrolling cellular sea-foam lace texture
	float foam_a = texture(u_foam_tex, v_world_pos.xz * 0.052 + vec2(u_time * 0.016, -u_time * 0.010)).r;
	float foam_b = texture(u_foam_tex, v_world_pos.xz * 0.128 + vec2(-u_time * 0.021, u_time * 0.015)).r;
	float foam_lace = clamp(foam_a * 0.56 + foam_b * 0.44, 0.0, 1.0);

	vec3 sun_d = normalize(u_sun_dir);
	vec3 world_view = normalize(INV_VIEW_MATRIX[3].xyz - v_world_pos);
	vec3 view_dir = normalize(VIEW);

	// 2. Underwater Upward View (SSN-189 Submerged -> Snell's Window + Total Internal Reflection!)
	if (!FRONT_FACING) {
		vec3 under_n = normalize(-NORMAL);
		float ndotv_u = clamp(dot(under_n, view_dir), 0.0, 1.0);
		float snell_angle = ndotv_u + (n_detail.x + n_detail.y) * 0.14;
		float snell_window = smoothstep(0.56, 0.76, snell_angle);
		vec3 sky_portal = mix(u_horizon_color, u_zenith_color * 1.35 + vec3(0.08, 0.25, 0.30), smoothstep(0.68, 0.96, ndotv_u));
		float sun_burst = pow(max(dot(-world_view, sun_d), 0.0), 6.0) * 1.45 * u_day_factor;
		sky_portal += u_sun_color * sun_burst;
		vec3 tir_col = vec3(0.010, 0.075, 0.135) * max(0.25, u_day_factor);
		ALBEDO = mix(tir_col, sky_portal * max(0.18, u_day_factor), snell_window);
		EMISSION = sky_portal * snell_window * 0.28 * u_day_factor;
		NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_detail, 0.65)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.75;
		ROUGHNESS = 0.12;
		METALLIC = 0.0;
		SPECULAR = 0.65;
	} else {
		// 3. Real Reverse-Z Scene Depth & Screen-Space Refraction (NaN-safe w guard + iOS Battery-Saver bypass!)
		float depth_raw = 0.0;
		float eff_ray_d = 80.0;
		float eff_vert_d = 80.0;
		vec3 under_col = vec3(0.0);
		float ts_shallow = 1.0 - smoothstep(0.98, 1.56, v_shore_ratio);
		float coral_dist = length(v_world_pos.xz - vec2(-1275.0, -1515.0));
		float coral_shallow = 1.0 - smoothstep(95.0, 290.0, coral_dist);
		float sat_shallow = 0.0;
		float sat_foam = 0.0;
		for (int i = 0; i < 8; i++) {
			vec4 sm = u_sat_islands[i];
			if (sm.z <= 0.001 || sm.w <= 0.001) {
				continue;
			}
			float er = length((v_world_pos.xz - sm.xy) / sm.zw);
			if (er < 1.66) {
				sat_shallow = max(sat_shallow, 1.0 - smoothstep(0.96, 1.62, er));
				float band = 1.0 - smoothstep(0.0, 0.14, abs(er - 1.06));
				if (band > 0.001) {
					float pulse = smoothstep(-0.15, 0.62, sin((er - 1.0) * 54.0 - u_time * 2.3 + foam_lace * 3.2));
					sat_foam = max(sat_foam, band * (0.35 + 0.65 * pulse) * (0.55 + 0.45 * foam_lace));
				}
			}
		}

		if (u_battery_saver < 0.5) {
			depth_raw = texture(depth_tex, SCREEN_UV).r;
			vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
			vec4 view_scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
			float w_sign = (view_scene.w < 0.0) ? -1.0 : 1.0;
			view_scene.xyz /= max(abs(view_scene.w), 1e-5) * w_sign;
			vec4 world_scene = INV_VIEW_MATRIX * vec4(view_scene.xyz, 1.0);

			float ray_depth = (depth_raw > 0.000005) ? max((-view_scene.z) - (-VERTEX.z), 0.0) : 80.0;
			float vert_depth = (depth_raw > 0.000005) ? max(v_world_pos.y - world_scene.y, 0.0) : 80.0;

			float refr_amp = clamp(ray_depth * 0.006, 0.0, 0.022) * mid_fade;
			vec2 refr_uv = clamp(SCREEN_UV + n_detail.xy * refr_amp, vec2(0.002), vec2(0.998));
			float refr_depth_raw = texture(depth_tex, refr_uv).r;
			vec3 refr_ndc = vec3(refr_uv * 2.0 - 1.0, refr_depth_raw);
			vec4 refr_view = INV_PROJECTION_MATRIX * vec4(refr_ndc, 1.0);
			float rw_sign = (refr_view.w < 0.0) ? -1.0 : 1.0;
			refr_view.xyz /= max(abs(refr_view.w), 1e-5) * rw_sign;
			vec4 refr_world = INV_VIEW_MATRIX * vec4(refr_view.xyz, 1.0);

			// Reject refracted pixels above water surface so ship hulls, piers & shorelines stay razor-clean!
			bool refr_above = (refr_depth_raw > 0.000005) && (refr_world.y > v_world_pos.y + 0.06);
			vec2 sample_uv = refr_above ? SCREEN_UV : refr_uv;
			eff_ray_d = refr_above ? ray_depth : ((refr_depth_raw > 0.000005) ? max((-refr_view.z) - (-VERTEX.z), 0.0) : 80.0);
			eff_vert_d = refr_above ? vert_depth : ((refr_depth_raw > 0.000005) ? max(v_world_pos.y - refr_world.y, 0.0) : 80.0);
			vec3 seabed_world = refr_above ? world_scene.xyz : refr_world.xyz;

			under_col = texture(screen_tex, sample_uv).rgb;

			// Dancing sunlit underwater caustics on visible coral sand & corals (vert_depth < 9.5m)
			if (eff_vert_d < 9.5 && u_day_factor > 0.10) {
				float c_mask = exp(-eff_vert_d * 0.24) * u_day_factor * (1.0 - u_storm_factor * 0.72) * mid_fade;
				float c1 = texture(u_foam_tex, seabed_world.xz * 0.085 + vec2(u_time * 0.030, u_time * 0.018)).r;
				float c2 = texture(u_foam_tex, seabed_world.xz * 0.118 + vec2(-u_time * 0.022, u_time * 0.032)).r;
				float caustics = pow(clamp(c1 * c2 * 2.5, 0.0, 1.0), 1.75) * c_mask;
				under_col += vec3(0.45, 0.90, 0.85) * caustics * 0.62;
			}
		}

		// 4. Physical Beer-Lambert Depth Absorption (Crystal-clear turquoise shallows -> deep storm ocean!)
		float opt_depth = mix(eff_vert_d, eff_ray_d, 0.28);
		vec3 extinction = vec3(0.44, 0.135, 0.088) * (1.0 + u_storm_factor * 0.65);
		vec3 transmittance = (u_battery_saver < 0.5) ? exp(-opt_depth * extinction) : vec3(0.0);

		float depth_shallow = (u_battery_saver < 0.5) ? exp(-opt_depth * 0.14) : 0.0;
		float shallow_mask = clamp(max(max(depth_shallow, sat_shallow * 0.84), max(ts_shallow * 0.85, coral_shallow * 0.90)), 0.0, 1.0);

		vec3 day_scale = vec3(max(0.22, u_day_factor));
		vec3 storm_deep = vec3(0.024, 0.105, 0.175) * max(0.30, u_day_factor);
		vec3 base_deep = mix(u_deep_color * day_scale, storm_deep, u_storm_factor * 0.65);
		vec3 base_shallow = vec3(0.022, 0.445, 0.525) * mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.34);
		vec3 scatter_col = mix(base_deep, base_shallow, shallow_mask * 0.92);

		vec3 water_col = max(under_col * transmittance + scatter_col * (1.0 - transmittance), base_deep * 0.62);

		// Enhanced Backlit Emerald Subsurface Scattering across 0.2..6.65m swells (translucent 14m storm ridges!)
		vec3 w_norm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float back_lit = pow(clamp(dot(world_view, -sun_d), 0.0, 1.0), 2.6);
		float wrap_sun = clamp(dot(w_norm, sun_d) * 0.5 + 0.5, 0.0, 1.0);
		float swell_storm_t = smoothstep(1.80, 6.40, u_wave_height);
		float crest_norm = clamp(v_wave_y / max(u_wave_height, 0.45), -0.5, 1.35);
		float sss_presence = max(shallow_mask, max(u_storm_factor * 0.72, swell_storm_t * 0.92));
		float crest_thin = smoothstep(0.06, 0.78, crest_norm + 0.14 + swell_storm_t * 0.08) * (0.48 + 0.52 * sss_presence);
		float sss_energy = (0.28 + back_lit * (0.95 + swell_storm_t * 0.35) + wrap_sun * 0.26) * mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.22);
		vec3 sss_tint = mix(u_sss_color, vec3(0.06, 0.54, 0.50), swell_storm_t * 0.55);
		water_col += sss_tint * crest_thin * sss_energy * (0.55 + swell_storm_t * 0.22);

		// 5. Schlick Fresnel Reflection (clamped <= 0.48 to prevent daytime double-sky white glare!)
		vec3 perturbed_n = normalize(NORMAL + (TANGENT * n_detail.x + BINORMAL * n_detail.y) * (0.30 * far_aa));
		float ndotv = clamp(dot(perturbed_n, view_dir), 0.0, 1.0);
		float fresnel = 0.025 + 0.975 * pow(1.0 - ndotv, 4.8);
		float refl_weight = clamp(fresnel * mix(0.32, 0.56, 1.0 - depth_shallow), 0.0, 0.48);
		vec3 sky_refl = mix(u_zenith_color, u_horizon_color, pow(1.0 - ndotv, 1.85));
		water_col = mix(water_col, sky_refl, refl_weight);

		// 6. Natural Cellular Surf Foam, Langmuir Wind Streaks, Storm Whitecaps & Kelvin V-Wakes!
		float contact_band = (1.0 - smoothstep(0.06, 1.40, eff_vert_d)) * step(0.000005, depth_raw);
		float contact_wave = 0.52 + 0.48 * sin(eff_vert_d * 6.5 - u_time * 2.6 + foam_lace * 4.2);
		float contact_foam = contact_band * contact_wave * smoothstep(0.24, 0.72, foam_lace + contact_band * 0.35);

		float shore_band = 1.0 - smoothstep(0.0, 0.075, abs(v_shore_ratio - 1.045));
		float surf_wave = smoothstep(-0.10, 0.58, sin((v_shore_ratio - 1.0) * 82.0 - u_time * 2.5 + foam_lace * 3.0));
		float shore_foam = shore_band * (0.36 + 0.64 * surf_wave) * (0.45 + 0.55 * foam_lace) * (1.0 + u_storm_factor * 0.35);

		float dk1_foam = 0.0;
		vec2 dk1_rel = abs(v_world_pos.xz - vec2(1555.0, 1315.0));
		if (dk1_rel.x < 34.0 && dk1_rel.y < 34.0) {
			float leg_d = length(dk1_rel - vec2(12.8, 12.8));
			float leg_ring = 1.0 - smoothstep(1.2, 6.2, leg_d);
			float leg_pulse = 0.5 + 0.5 * sin(leg_d * 2.6 - u_time * 3.2 + foam_lace * 3.0);
			dk1_foam = leg_ring * leg_pulse * (0.5 + 0.5 * foam_lace);
		}

		// 6e. Natural Breaking Wave Crest Whitecaps expanded smoothly across 0.2..6.65m (Force-12 14m swells, deep blue troughs)
		float calm_wave_damp = smoothstep(0.20, 0.58, u_wave_height);
		float high_wave_boost = smoothstep(1.25, 6.20, u_wave_height);
		float super_storm_boost = smoothstep(3.20, 6.50, u_wave_height);
		float h_norm = v_wave_y / max(u_wave_height, 0.65);
		float crest_band = smoothstep(mix(0.58, 0.42, super_storm_boost), mix(1.26, 1.05, super_storm_boost), h_norm);
		float steep_crest = clamp(v_crest_foam * 0.68, 0.0, 0.68) * smoothstep(0.22, 0.84, h_norm);
		float crest_signal = crest_band * (0.72 + high_wave_boost * 0.24) + steep_crest + max(u_storm_factor * 0.12, super_storm_boost * 0.16) * crest_band;
		float whitecap_intensity = 0.42 + 0.44 * max(u_storm_factor, smoothstep(0.85, 5.40, u_wave_height));
		float whitecap = clamp(
			smoothstep(0.44, 0.90, crest_signal + (foam_lace - 0.50) * 0.38)
			* calm_wave_damp
			* whitecap_intensity
			* (0.44 + 0.56 * foam_lace),
			0.0,
			0.84
		);

		// 6f. Wind-Driven Langmuir Foam Streaks (elongated wind ribbons across Force-12 swells without spiderweb noise)
		float langmuir_enable = max(smoothstep(0.30, 0.90, u_storm_factor), smoothstep(1.35, 5.20, u_wave_height));
		float langmuir_foam = 0.0;
		if (langmuir_enable > 0.01) {
			float along = dot(v_world_pos.xz, w_dir);
			float across = dot(v_world_pos.xz, w_perp);
			float meander = sin(along * 0.018 + u_time * 0.25) * 1.8;
			vec2 l_uv1 = vec2(along * 0.0065 - u_time * 0.022, (across + meander) * 0.056);
			vec2 l_uv2 = vec2(along * 0.0110 - u_time * 0.032, (across - meander * 0.7) * 0.088);
			float l1 = texture(u_foam_tex, l_uv1).r;
			float l2 = texture(u_foam_tex, l_uv2).r;
			float lane_wave = smoothstep(0.56, 0.94, sin((across + meander) * 0.28) * 0.5 + 0.5);
			float slope_mask = smoothstep(-0.25, 0.65, h_norm);
			langmuir_foam = clamp(
				smoothstep(0.54, 0.86, l1 * 0.62 + l2 * 0.38)
				* lane_wave * slope_mask * langmuir_enable * (0.42 + 0.58 * mid_fade) * (0.38 + super_storm_boost * 0.10),
				0.0,
				0.44
			);
		}

		float sub_wake = eval_kelvin_wake(v_world_pos.xz, u_sub_pos, u_sub_dir, u_sub_speed, 165.0, 12.0) * u_sub_surf * (0.55 + 0.45 * foam_lace);
		float aux_wake = eval_kelvin_wake(v_world_pos.xz, u_aux_pos, u_aux_dir, u_aux_speed, 65.0, 4.5) * (0.55 + 0.45 * foam_lace);
		float hull_dist = length((v_world_pos.xz - u_sub_pos) * vec2(0.22, 1.0));
		float hull_lap = (1.0 - smoothstep(4.0, 8.6, hull_dist)) * (0.20 + 0.16 * sin(u_time * 2.2 + v_world_pos.x * 0.4)) * u_sub_surf * (0.5 + 0.5 * foam_lace);

		float total_foam = clamp(
			max(max(contact_foam * 0.90, shore_foam * 0.86), max(sat_foam * 0.84, dk1_foam * 0.90))
			+ whitecap * 0.88 + langmuir_foam * 0.65
			+ sub_wake * 0.88 + aux_wake * 0.84 + hull_lap,
			0.0,
			0.92
		);
		vec3 foam_lit = u_foam_color * mix(0.28, 1.0, u_day_factor) * mix(vec3(1.0), vec3(0.86, 0.91, 0.96), u_storm_factor * 0.5);

		vec3 final_col = mix(water_col, foam_lit, total_foam);

		// 7. Smooth Horizon Atmospheric Fog Blend (11 km visibility, seamless ocean <-> sky merge in sun, sunset, night & storm!)
		float horizon_fog = smoothstep(2600.0, 10800.0, v_cam_dist);
		float storm_haze = smoothstep(700.0, 4200.0, v_cam_dist) * u_storm_factor * 0.52;
		float total_haze = clamp(max(horizon_fog, storm_haze), 0.0, 0.96);
		final_col = mix(final_col, u_horizon_color, total_haze);

		ALBEDO = final_col;
		NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_detail, 0.78 * far_aa * (1.0 - total_foam * 0.65))) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = (mix(0.42, 0.68, calm_wave_damp) + u_storm_factor * 0.22 + high_wave_boost * 0.10) * (0.18 + 0.82 * far_aa);
		float base_rough = mix(0.055, 0.095, calm_wave_damp);
		float far_rough = mix(base_rough + u_storm_factor * 0.10 + high_wave_boost * 0.04, 0.38, 1.0 - far_aa);
		ROUGHNESS = mix(clamp(far_rough, 0.055, 0.40), 0.82, total_foam);
		METALLIC = 0.0;
		SPECULAR = mix(0.30, 0.14, max(total_foam, total_haze * 0.85));
	}
}
