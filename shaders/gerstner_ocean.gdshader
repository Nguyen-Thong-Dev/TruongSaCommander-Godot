shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 6-Wave Gerstner Ocean Shader for Truong Sa: Chi Huy Truong (Metal 60 FPS)
// Exact mathematical parity with autoload/OceanPhysics.gd + Early-Z island cutout (no discard!)

uniform float u_time = 0.0;
uniform float u_wave_height : hint_range(0.0, 3.5) = 0.62;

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

uniform vec3 u_deep_color : source_color = vec3(0.016, 0.112, 0.235);
uniform vec3 u_shallow_color : source_color = vec3(0.042, 0.495, 0.565);
uniform vec3 u_sss_color : source_color = vec3(0.06, 0.66, 0.62);
uniform vec3 u_foam_color : source_color = vec3(0.92, 0.96, 0.99);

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
	// Classic Kelvin half-angle ~19.47 deg (tan = 0.353)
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

	// Depress ocean surface -4.5m inside solid island core (zero fragment discard, full TBDR Early-Z)
	float island_depress = 1.0 - smoothstep(ts_shore * 0.88, ts_shore * 0.955, ts_dist);
	disp.y -= 4.5 * island_depress;

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest_foam = foam_acc;
	v_wave_y = disp.y;
	v_shore_ratio = ts_dist / max(ts_shore, 1.0);
	v_cam_dist = cam_dist;
}

void fragment() {
	// High-frequency analytical capillary ripples (fade cleanly with distance)
	float detail_fade = 1.0 - smoothstep(140.0, 750.0, v_cam_dist);
	float r1 = sin(v_world_pos.x * 0.58 + u_time * 1.85) * cos(v_world_pos.z * 0.52 - u_time * 1.4);
	float r2 = sin((v_world_pos.x * 0.82 - v_world_pos.z * 0.68) * 0.92 + u_time * 2.35);
	float r3 = cos((v_world_pos.x * 0.45 + v_world_pos.z * 0.95) * 1.45 - u_time * 2.9);
	float ripple = (r1 + r2 * 0.7 + r3 * 0.4) * 0.5 * detail_fade;

	// Shallow turquoise lagoons: Truong Sa coastal shelf + Bai San Ho Can (-1275, -1515)
	float ts_shallow = 1.0 - smoothstep(0.98, 1.52, v_shore_ratio);
	float coral_dist = length(v_world_pos.xz - vec2(-1275.0, -1515.0));
	float coral_shallow = 1.0 - smoothstep(110.0, 320.0, coral_dist);
	float shallow_mask = clamp(max(ts_shallow, coral_shallow * 0.92), 0.0, 1.0);

	// Schlick Fresnel reflection blending sky zenith & horizon across 24h cycle
	vec3 view_dir = normalize(VIEW);
	vec3 norm = normalize(NORMAL);
	float ndotv = clamp(dot(norm, view_dir), 0.0, 1.0);
	float fresnel = 0.03 + 0.97 * pow(1.0 - ndotv, 4.6);

	vec3 day_scale = vec3(max(0.18, u_day_factor));
	vec3 base_deep = u_deep_color * day_scale;
	vec3 base_shallow = u_shallow_color * mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.42);
	vec3 water_col = mix(base_deep, base_shallow, shallow_mask * 0.88);

	// Subsurface emerald scattering through thin sunlit wave crests
	vec3 sun_d = normalize(u_sun_dir);
	vec3 world_view = normalize(INV_VIEW_MATRIX[3].xyz - v_world_pos);
	float back_lit = pow(clamp(dot(world_view, -sun_d), 0.0, 1.0), 3.0);
	float crest_thin = smoothstep(0.08, 0.85, v_wave_y + 0.15) * (0.45 + 0.55 * shallow_mask);
	water_col += u_sss_color * crest_thin * (0.28 + back_lit * 0.65) * u_day_factor * (1.0 - u_storm_factor * 0.6);

	// Sky reflection tint
	vec3 sky_refl = mix(u_zenith_color, u_horizon_color, pow(1.0 - ndotv, 2.0));
	water_col = mix(water_col, sky_refl, clamp(fresnel * 0.78, 0.0, 0.85));

	// Shoreline breaking surf rings around Truong Sa superellipse
	float shore_band = 1.0 - smoothstep(0.0, 0.068, abs(v_shore_ratio - 1.045));
	float surf_wave = smoothstep(-0.12, 0.58, sin((v_shore_ratio - 1.0) * 82.0 - u_time * 2.5 + ripple * 2.4));
	float shore_foam = shore_band * (0.38 + 0.62 * surf_wave);

	// Wind-driven wave crest whitecaps
	float whitecap = smoothstep(0.32, 0.78, v_crest_foam + ripple * 0.18 + u_storm_factor * 0.24)
		* (0.45 + 0.55 * u_storm_factor);

	// Kelvin V-wakes trailing SSN-189 & auxiliary boat
	float sub_wake = eval_kelvin_wake(v_world_pos.xz, u_sub_pos, u_sub_dir, u_sub_speed, 165.0, 12.0) * u_sub_surf;
	float aux_wake = eval_kelvin_wake(v_world_pos.xz, u_aux_pos, u_aux_dir, u_aux_speed, 65.0, 4.5);
	// Subtle waterline lapping halo around moored SSN-189 hull
	float hull_dist = length((v_world_pos.xz - u_sub_pos) * vec2(0.22, 1.0));
	float hull_lap = (1.0 - smoothstep(4.0, 8.8, hull_dist)) * (0.22 + 0.18 * sin(u_time * 2.2 + v_world_pos.x * 0.4)) * u_sub_surf;

	float total_foam = clamp(shore_foam * 0.82 + whitecap * 0.65 + sub_wake * 0.88 + aux_wake * 0.82 + hull_lap, 0.0, 0.92);
	vec3 foam_lit = u_foam_color * mix(0.26, 1.0, u_day_factor);

	ALBEDO = mix(water_col, foam_lit, total_foam);
	ROUGHNESS = mix(clamp(0.075 + abs(ripple) * 0.065 + u_storm_factor * 0.12, 0.05, 0.45), 0.72, total_foam);
	METALLIC = mix(0.06, 0.0, total_foam);
	SPECULAR = mix(0.78, 0.25, total_foam);
}
