shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// V2.0 Phase 2 — Crystal-Clear Beer-Lambert 6-Wave Gerstner Ocean (Metal iOS 60 FPS)
// Features:
// - Real depth & screen refraction (hint_depth_texture + hint_screen_texture) with Reverse-Z & above-water anti-bleed guard
// - Shallow emerald-turquoise coral reef transparency (Truong Sa beaches, Satellite Islands & Bai San Ho Can (-1275,-1515))
// - Dual counter-scrolling capillary normal maps (ocean_normal.png) for realistic sparkling sunlight glints
// - Underwater Snell's window & total internal reflection when SSN-189 dives (!FRONT_FACING)
// - Organic cellular surf foam (ocean_foam.png) around Truong Sa, 3 Satellite Islands, Fishing Lock breakwaters & DK1/15 legs

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D u_ocean_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_time = 0.0;
uniform float u_wave_height : hint_range(0.0, 3.5) = 0.62;
uniform float u_battery_saver : hint_range(0.0, 1.0) = 0.0;

uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform vec3 u_horizon_color : source_color = vec3(0.56, 0.77, 0.91);
uniform vec3 u_zenith_color : source_color = vec3(0.085, 0.31, 0.68);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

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
uniform vec3 u_sss_color : source_color = vec3(0.055, 0.68, 0.62);
uniform vec3 u_foam_color : source_color = vec3(0.93, 0.97, 0.99);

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

float eval_oval_surf(vec2 xz, vec2 center, float rx, float rz, float foam_tex, float t) {
	vec2 rel = (xz - center) / vec2(rx, rz);
	float er = length(rel);
	float band = 1.0 - smoothstep(0.0, 0.14, abs(er - 1.06));
	if (band <= 0.001) {
		return 0.0;
	}
	float pulse = smoothstep(-0.15, 0.62, sin((er - 1.0) * 54.0 - t * 2.3 + foam_tex * 3.2));
	return band * (0.35 + 0.65 * pulse) * (0.55 + 0.45 * foam_tex);
}

void add_gerstner(
	vec2 xz, vec2 dir, float wavelength, float steepness, float amp, float spd,
	inout vec3 disp, inout vec3 tangent, inout vec3 binormal, inout float foam_acc
) {
	float k = 6.2831853 / wavelength;
	float c = sqrt(9.81 / k) * spd;
	vec2 d = normalize(dir);
	float f = k * (dot(d, xz) - c * u_time);
	float q = clamp(steepness, 0.0, 0.35);

	float cos_f = cos(f);
	float sin_f = sin(f);

	disp.x += d.x * (q * amp * cos_f);
	disp.y += amp * sin_f;
	disp.z += d.y * (q * amp * cos_f);

	float wa = k * amp;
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

	foam_acc += max(0.0, sin_f) * wa * q;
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

void vertex() {
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 xz = world_p.xz;

	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(cam_pos.xz - xz);
	float dist_atten = clamp(1.0 - smoothstep(1400.0, 4800.0, cam_dist), 0.10, 1.0);

	// Truong Sa superellipse calming & Early-Z plateau cutout (never floods y = +2.4m island!)
	vec2 ts_rel = xz - vec2(0.0, -240.0);
	float ts_dist = length(ts_rel);
	float ts_shore = truong_sa_shore_r(atan(ts_rel.y, ts_rel.x));
	float island_calm = smoothstep(ts_shore * 0.92, ts_shore * 1.18, ts_dist);

	// Sheltered SW Fishing Lock basin x in [-285,-148], z in [-118,-42]
	float lock_dx = max(max(-285.0 - xz.x, xz.x - (-148.0)), 0.0);
	float lock_dz = max(max(-118.0 - xz.y, xz.y - (-42.0)), 0.0);
	float lock_calm = mix(0.22, 1.0, smoothstep(0.0, 26.0, length(vec2(lock_dx, lock_dz))));

	float H = u_wave_height * dist_atten * island_calm * lock_calm;

	vec3 disp = vec3(0.0);
	vec3 tangent = vec3(1.0, 0.0, 0.0);
	vec3 binormal = vec3(0.0, 0.0, 1.0);
	float foam_acc = 0.0;

	// 6 Incommensurate Gerstner Waves (identical to OceanPhysics.gd)
	add_gerstner(xz, vec2( 0.891,  0.454), 146.0, 0.24, H * 0.56, 1.05, disp, tangent, binormal, foam_acc);
	add_gerstner(xz, vec2(-0.418,  0.908),  94.0, 0.21, H * 0.38, 1.24, disp, tangent, binormal, foam_acc);
	add_gerstner(xz, vec2( 0.276, -0.961),  58.0, 0.17, H * 0.25, 1.48, disp, tangent, binormal, foam_acc);
	add_gerstner(xz, vec2(-0.858, -0.514),  35.0, 0.14, H * 0.16, 1.82, disp, tangent, binormal, foam_acc);
	add_gerstner(xz, vec2( 0.642, -0.767),  19.5, 0.10, H * 0.09, 2.25, disp, tangent, binormal, foam_acc);
	add_gerstner(xz, vec2(-0.194,  0.981),  11.2, 0.08, H * 0.05, 2.75, disp, tangent, binormal, foam_acc);

	// Depress ocean surface -4.5m inside solid island core, EXCLUDING SW Fishing Lock basin x in [-288,-144], z in [-122,-40]
	float lock_pit_dx = max(max(-288.0 - xz.x, xz.x - (-144.0)), 0.0);
	float lock_pit_dz = max(max(-122.0 - xz.y, xz.y - (-40.0)), 0.0);
	float lock_basin_mask = 1.0 - smoothstep(0.0, 4.0, length(vec2(lock_pit_dx, lock_pit_dz)));
	float island_depress = (1.0 - smoothstep(ts_shore * 0.88, ts_shore * 0.955, ts_dist)) * (1.0 - lock_basin_mask);
	disp.y -= 4.5 * island_depress;

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));
	TANGENT = normalize(tangent);
	BINORMAL = normalize(binormal);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest_foam = foam_acc;
	v_wave_y = disp.y;
	v_shore_ratio = ts_dist / max(ts_shore, 1.0);
	v_cam_dist = cam_dist;
}

void fragment() {
	// 1. Dual Counter-Scrolling Rotated Incommensurate Wave Normal Maps (ZERO far-ocean tiling dots!)
	float detail_fade = 1.0 - smoothstep(140.0, 520.0, v_cam_dist);
	mat2 nrot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	vec2 nuv1 = v_world_pos.xz * 0.037 + vec2(u_time * 0.024, u_time * 0.015);
	vec2 nuv2 = (nrot * v_world_pos.xz) * 0.061 + vec2(-u_time * 0.019, u_time * 0.027);
	vec3 n1 = texture(u_ocean_normal, nuv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(u_ocean_normal, nuv2).rgb * 2.0 - 1.0;
	vec3 n_detail = normalize(vec3(n1.xy + n2.xy, n1.z * n2.z));

	// Scrolling cellular sea-foam lace texture
	float foam_a = texture(u_foam_tex, v_world_pos.xz * 0.055 + vec2(u_time * 0.015, -u_time * 0.010)).r;
	float foam_b = texture(u_foam_tex, v_world_pos.xz * 0.125 + vec2(-u_time * 0.020, u_time * 0.014)).r;
	float foam_lace = clamp(foam_a * 0.58 + foam_b * 0.42, 0.0, 1.0);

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

		if (u_battery_saver < 0.5) {
			depth_raw = texture(depth_tex, SCREEN_UV).r;
			vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
			vec4 view_scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
			float w_sign = (view_scene.w < 0.0) ? -1.0 : 1.0;
			view_scene.xyz /= max(abs(view_scene.w), 1e-5) * w_sign;
			vec4 world_scene = INV_VIEW_MATRIX * vec4(view_scene.xyz, 1.0);

			float ray_depth = (depth_raw > 0.000005) ? max((-view_scene.z) - (-VERTEX.z), 0.0) : 80.0;
			float vert_depth = (depth_raw > 0.000005) ? max(v_world_pos.y - world_scene.y, 0.0) : 80.0;

			float refr_amp = clamp(ray_depth * 0.006, 0.0, 0.022) * detail_fade;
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

			// Subtle dancing sunlit underwater caustics on visible coral sand & corals (vert_depth < 9m)
			if (eff_vert_d < 9.5 && u_day_factor > 0.10) {
				float c_mask = exp(-eff_vert_d * 0.24) * u_day_factor * (1.0 - u_storm_factor * 0.72) * detail_fade;
				float c1 = texture(u_foam_tex, seabed_world.xz * 0.085 + vec2(u_time * 0.030, u_time * 0.018)).r;
				float c2 = texture(u_foam_tex, seabed_world.xz * 0.118 + vec2(-u_time * 0.022, u_time * 0.032)).r;
				float caustics = pow(clamp(c1 * c2 * 2.5, 0.0, 1.0), 1.75) * c_mask;
				under_col += vec3(0.45, 0.90, 0.85) * caustics * 0.58;
			}
		}

		// 4. Physical Beer-Lambert Depth Absorption (Crystal-clear turquoise shallows -> deep Prussian ocean!)
		float opt_depth = mix(eff_vert_d, eff_ray_d, 0.28);
		// Tropical South China Sea clarity: Red absorbs fast, Green & Blue transmit cleanly through coral reef!
		vec3 extinction = vec3(0.44, 0.135, 0.088) * (1.0 + u_storm_factor * 0.65);
		vec3 transmittance = (u_battery_saver < 0.5) ? exp(-opt_depth * extinction) : vec3(0.0);

		// Combine real depth shallowness + broad lagoon hint (visible even from high altitude!)
		float depth_shallow = (u_battery_saver < 0.5) ? exp(-opt_depth * 0.14) : 0.0;
		float shallow_mask = clamp(max(depth_shallow, max(ts_shallow * 0.85, coral_shallow * 0.90)), 0.0, 1.0);

		vec3 day_scale = vec3(max(0.20, u_day_factor));
		vec3 base_deep = u_deep_color * day_scale;
		vec3 base_shallow = vec3(0.022, 0.425, 0.505) * mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.38);
		vec3 scatter_col = mix(base_deep, base_shallow, shallow_mask * 0.92);

		// Blend visible refracted seabed/corals/fish with Beer-Lambert scattered ocean body!
		vec3 water_col = under_col * transmittance + scatter_col * (1.0 - transmittance);

		// Subsurface emerald scattering through thin sunlit wave crests
		float back_lit = pow(clamp(dot(world_view, -sun_d), 0.0, 1.0), 3.0);
		float crest_thin = smoothstep(0.08, 0.85, v_wave_y + 0.15) * (0.45 + 0.55 * shallow_mask);
		water_col += u_sss_color * crest_thin * (0.24 + back_lit * 0.62) * u_day_factor * (1.0 - u_storm_factor * 0.6);

		// 5. Schlick Fresnel Reflection (perturbed by capillary wave normal so grazing reflections shimmer!)
		vec3 perturbed_n = normalize(NORMAL + (TANGENT * n_detail.x + BINORMAL * n_detail.y) * (0.28 * detail_fade));
		float ndotv = clamp(dot(perturbed_n, view_dir), 0.0, 1.0);
		float fresnel = 0.025 + 0.975 * pow(1.0 - ndotv, 4.8);
		// Keep shallow coral-reef views extra clear looking downward
		float refl_weight = clamp(fresnel * mix(0.55, 0.80, 1.0 - depth_shallow), 0.0, 0.84);
		vec3 sky_refl = mix(u_zenith_color, u_horizon_color, pow(1.0 - ndotv, 2.0));
		water_col = mix(water_col, sky_refl, refl_weight);

		// 6. Natural Cellular Surf Foam around Truong Sa, 3 Satellite Islands, Breakwaters & DK1/15 Pilings!
		// 6a. Real Depth-Buffer Contact Foam (automatically hugs beaches, piers, Fishing Lock breakwaters & DK1 legs!)
		float contact_band = (1.0 - smoothstep(0.06, 1.35, eff_vert_d)) * step(0.000005, depth_raw);
		float contact_wave = 0.52 + 0.48 * sin(eff_vert_d * 6.5 - u_time * 2.6 + foam_lace * 4.2);
		float contact_foam = contact_band * contact_wave * smoothstep(0.24, 0.72, foam_lace + contact_band * 0.35);

		// 6b. Truong Sa Superellipse Breaking Surf Rings
		float shore_band = 1.0 - smoothstep(0.0, 0.072, abs(v_shore_ratio - 1.045));
		float surf_wave = smoothstep(-0.10, 0.58, sin((v_shore_ratio - 1.0) * 82.0 - u_time * 2.5 + foam_lace * 3.0));
		float shore_foam = shore_band * (0.34 + 0.66 * surf_wave) * (0.45 + 0.55 * foam_lace);

		// 6c. 3 Satellite Islands (Song Tu Tay, Sinh Ton, Nam Yet) Analytical Surf Rings
		float sat_foam = 0.0;
		sat_foam = max(sat_foam, eval_oval_surf(v_world_pos.xz, vec2(-720.0, -1650.0), 92.0, 62.0, foam_lace, u_time));
		sat_foam = max(sat_foam, eval_oval_surf(v_world_pos.xz, vec2(1320.0, 340.0), 78.0, 50.0, foam_lace, u_time));
		sat_foam = max(sat_foam, eval_oval_surf(v_world_pos.xz, vec2(-1350.0, -280.0), 86.0, 56.0, foam_lace, u_time));

		// 6d. DK1/15 Offshore Jacket Pilings Surf Collar at (1555, 1315)
		float dk1_foam = 0.0;
		vec2 dk1_rel = abs(v_world_pos.xz - vec2(1555.0, 1315.0));
		if (dk1_rel.x < 34.0 && dk1_rel.y < 34.0) {
			float leg_d = length(dk1_rel - vec2(12.8, 12.8));
			float leg_ring = 1.0 - smoothstep(1.2, 6.2, leg_d);
			float leg_pulse = 0.5 + 0.5 * sin(leg_d * 2.6 - u_time * 3.2 + foam_lace * 3.0);
			dk1_foam = leg_ring * leg_pulse * (0.5 + 0.5 * foam_lace);
		}

		// 6e. Wind-Driven Wave Crest Whitecaps + Kelvin V-Wakes (SSN-189 & CQ-01)
		float whitecap = smoothstep(0.30, 0.74, v_crest_foam + (foam_lace - 0.45) * 0.36 + u_storm_factor * 0.28)
			* (0.42 + 0.58 * u_storm_factor) * (0.45 + 0.55 * foam_lace);
		float sub_wake = eval_kelvin_wake(v_world_pos.xz, u_sub_pos, u_sub_dir, u_sub_speed, 165.0, 12.0) * u_sub_surf * (0.55 + 0.45 * foam_lace);
		float aux_wake = eval_kelvin_wake(v_world_pos.xz, u_aux_pos, u_aux_dir, u_aux_speed, 65.0, 4.5) * (0.55 + 0.45 * foam_lace);
		float hull_dist = length((v_world_pos.xz - u_sub_pos) * vec2(0.22, 1.0));
		float hull_lap = (1.0 - smoothstep(4.0, 8.6, hull_dist)) * (0.20 + 0.16 * sin(u_time * 2.2 + v_world_pos.x * 0.4)) * u_sub_surf * (0.5 + 0.5 * foam_lace);

		float total_foam = clamp(
			max(max(contact_foam * 0.88, shore_foam * 0.82), max(sat_foam * 0.84, dk1_foam * 0.90))
			+ whitecap * 0.62 + sub_wake * 0.88 + aux_wake * 0.82 + hull_lap,
			0.0,
			0.94
		);
		vec3 foam_lit = u_foam_color * mix(0.26, 1.0, u_day_factor);

		ALBEDO = mix(water_col, foam_lit, total_foam);
		NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_detail, 0.78 * detail_fade * (1.0 - total_foam * 0.65))) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = mix(0.72, 1.18, u_storm_factor) * (0.30 + 0.70 * detail_fade);
		ROUGHNESS = mix(clamp(0.045 + u_storm_factor * 0.10, 0.035, 0.28), 0.76, total_foam);
		METALLIC = mix(0.04, 0.0, total_foam);
		SPECULAR = mix(0.86, 0.22, total_foam);
	}
}
