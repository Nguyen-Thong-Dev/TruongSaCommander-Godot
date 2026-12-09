shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// V7.5.0 Wave 1 -- Full 3-Layer Trochoidal Storm Ocean & Crystal-Clear Beer-Lambert Coral Reefs
// Features:
// - 1:1 CPU<->GPU 6-Wave Gerstner + Harbor Shelter + Trochoidal Steepness Limiter (sum(Q_i*k_i*A_i) <= 0.72)
// - Exact 2x2 horizontal Jacobian crest compression + wind-axis leeward slope drag (ZERO change to VERTEX)
// - 4-Octave Non-Resonant Rotated JONSWAP Normal Maps + Screen-Space Normal-Derivative & Geometric Specular AA
// - Dielectric SPECULAR = 0.35 (F0 = 0.02) + Dual-Lobe GGX Sun & Moon Glitter (diamond + broad shimmer)
// - 3-Layer RGBA Physical Foam: subsurface aerated turquoise bubbles, crisp eroded lace, 3D raised creamy whitecaps
// - Asymmetric Multi-Beat Shoreline Surf (Truong Sa Lon & 6 satellite islands) + Real Depth Refraction & Caustics
// - Procedural Raindrop Ripple Rings (< 45m), 11km Horizon Fog Blend & Underwater Snell's Window

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D u_ocean_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_time = 0.0;
uniform float u_wave_height : hint_range(0.0, 9.5) = 0.62;
uniform float u_battery_saver : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_sat_islands[8];

// V8.3.0 Metal-safe dry-hull vertex cutout for seamless multi-deck warship interiors (ZERO discard / Early-Z clean)
uniform float u_hull_cutout_active = 0.0;
uniform vec4 u_hull_cutout_pose = vec4(433.0, 65.0, 0.0, 1.0); // xy = ship world XZ, zw = unit bow fwd XZ
uniform vec4 u_hull_cutout_box = vec4(5.4, 34.0, 44.0, -14.0); // x = midship half_w, y = fwd len (-Z), z = aft len (+Z), w = target depress Y

uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_moon_dir = vec3(-0.85, -0.28, 0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_light_energy : hint_range(0.0, 2.5) = 1.38;
uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform vec3 u_zenith_color : source_color = vec3(0.075, 0.25, 0.56);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_rain_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_wind_strength : hint_range(0.0, 2.5) = 0.35;
uniform vec2 u_wind_dir = vec2(0.891, 0.454);
uniform vec2 u_wind_uv_phase = vec2(0.0, 0.0);
uniform float u_wind_along_phase = 0.0;
uniform vec2 u_ocean_anchor_xz = vec2(0.0, 0.0);
uniform vec4 u_wdir_01 = vec4(0.891, 0.454, -0.418, 0.908);
uniform vec4 u_wdir_23 = vec4(0.276, -0.961, -0.858, -0.514);
uniform vec4 u_wdir_45 = vec4(0.642, -0.767, -0.194, 0.981);
uniform vec4 u_wphase_0123 = vec4(0.0);
uniform vec2 u_wphase_45 = vec2(0.0);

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
varying float v_jacobian;
varying float v_leeward;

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
	vec2 xz, vec2 dir, float wavelength, float base_steep, float amp, float wphase,
	float storm_gain, float q_compress,
	inout vec3 disp, inout vec3 tangent, inout vec3 binormal, inout float foam_acc
) {
	float k = 6.2831853 / wavelength;
	vec2 d = (dot(dir, dir) > 1e-6) ? normalize(dir) : vec2(0.891, 0.454);
	float ph = k * dot(d, xz) + wphase;
	float wa = k * amp;
	float q = min((base_steep * storm_gain) / max(wa, 1e-4), 2.8) * q_compress;

	float cos_f = cos(ph);
	float sin_f = sin(ph);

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

	foam_acc += pow(max(1e-5, sin_f), 1.6) * (wa * 1.45 + q * wa * 0.65);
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
	float stern = exp(-lateral * lateral / max(beam * beam * 0.35, 1.0)) * (1.0 - smoothstep(0.0, max_len * 0.55, behind));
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

	// V7.9.0 1:1 Harbor Shelter (Naval Harbor + Relocated Outer Frigate Pier HQ-179 berth (433, 65) + Mainland Civilian Port -> 0.10 inside, 1.0 outside)
	float nav_dx = max(max(4.0 - xz.x, xz.x - 460.0), 0.0);
	float nav_dz = max(max(-86.0 - xz.y, xz.y - 158.0), 0.0);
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

	// 6 Wind-Aligned Gerstner Waves (1:1 synchronized with OceanPhysics.gd continuous phase!)
	add_gerstner_limited(xz, u_wdir_01.xy, len0, 0.24, a0, u_wphase_0123.x, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, u_wdir_01.zw, len1, 0.21, a1, u_wphase_0123.y, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, u_wdir_23.xy, len2, 0.17, a2, u_wphase_0123.z, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, u_wdir_23.zw, len3, 0.14, a3, u_wphase_0123.w, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, u_wdir_45.xy, len4, 0.10, a4, u_wphase_45.x, storm_gain, q_compress, disp, tangent, binormal, foam_acc);
	add_gerstner_limited(xz, u_wdir_45.zw, len5, 0.08, a5, u_wphase_45.y, storm_gain, q_compress, disp, tangent, binormal, foam_acc);

	float wave_y_pure = disp.y;

	// Exact 2x2 horizontal Jacobian determinant & wind-axis leeward slope (ZERO change to VERTEX!)
	vec2 w_dir_v = (dot(u_wind_dir, u_wind_dir) > 1e-4) ? normalize(u_wind_dir) : vec2(0.891, 0.454);
	float jacobian_det = tangent.x * binormal.z - tangent.z * binormal.x;
	float wind_slope = dot(vec2(tangent.y, binormal.y), w_dir_v);

	// Depress ocean surface inside Truong Sa dry core (excluding SW Fishing Lock) & satellite island cores
	float lock_pit_dx = max(max(-288.0 - xz.x, xz.x - (-144.0)), 0.0);
	float lock_pit_dz = max(max(-122.0 - xz.y, xz.y - (-40.0)), 0.0);
	float lock_basin_mask = 1.0 - smoothstep(0.0, 4.0, length(vec2(lock_pit_dx, lock_pit_dz)));
	float island_depress = (1.0 - smoothstep(ts_shore * 0.90, ts_shore * 0.98, ts_dist)) * (1.0 - lock_basin_mask);
	float beach_depress = (1.0 - smoothstep(ts_shore * 0.96, ts_shore * 1.03, ts_dist)) * (1.0 - lock_basin_mask);
	disp.y -= 4.5 * island_depress + 0.35 * beach_depress + 0.85 * sat_depress;

	// V8.3.0 Metal-safe dry-hull vertex depression (ZERO discard -> preserves Apple Metal TBDR Early-Z / HSR)
	if (u_hull_cutout_active > 0.5) {
		vec2 rel = xz - u_hull_cutout_pose.xy;
		vec2 fwd_raw = u_hull_cutout_pose.zw;
		vec2 fwd = (dot(fwd_raw, fwd_raw) > 1e-4) ? normalize(fwd_raw) : vec2(0.0, 1.0);
		vec2 right = vec2(-fwd.y, fwd.x);
		float lz = -dot(rel, fwd);
		float lx = abs(dot(rel, right));
		float eff_hw = mix(u_hull_cutout_box.x, 4.1, smoothstep(18.0, 34.0, -lz));
		float m_x = 1.0 - smoothstep(eff_hw - 1.3, eff_hw, lx);
		float m_zf = smoothstep(-u_hull_cutout_box.y - 1.5, -u_hull_cutout_box.y, lz);
		float m_za = 1.0 - smoothstep(u_hull_cutout_box.z, u_hull_cutout_box.z + 1.5, lz);
		float hull_mask = m_x * m_zf * m_za * clamp(u_hull_cutout_active, 0.0, 1.0);
		disp.y = mix(disp.y, min(disp.y, u_hull_cutout_box.w), hull_mask);
	}

	VERTEX += disp;
	NORMAL = normalize(cross(binormal, tangent));
	TANGENT = normalize(tangent);
	BINORMAL = normalize(binormal);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_crest_foam = foam_acc;
	v_wave_y = wave_y_pure;
	v_shore_ratio = ts_dist / max(ts_shore, 1.0);
	v_cam_dist = cam_dist;
	v_jacobian = jacobian_det;
	v_leeward = wind_slope;
}

void fragment() {
	// Precompute world-XZ screen derivatives ONCE in uniform control flow for explicit textureGrad() inside branches
	vec2 wxz_dx = dFdx(v_world_pos.xz);
	vec2 wxz_dy = dFdy(v_world_pos.xz);

	// 1. 4-Octave Non-Resonant Rotated JONSWAP Normal Maps + Screen-Space Normal-Derivative & Geometric Specular AA
	float ultra_max_d = mix(85.0, 58.0, u_battery_saver);
	float ultra_near_fade = 1.0 - smoothstep(12.0, ultra_max_d, v_cam_dist);
	float near_fade = 1.0 - smoothstep(26.0, 145.0, v_cam_dist);
	float mid_fade = 1.0 - smoothstep(130.0, 560.0, v_cam_dist);
	float far_aa = 1.0 - smoothstep(320.0, 1850.0, v_cam_dist);

	mat2 nrot1 = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	mat2 nrot2 = mat2(vec2(0.588, 0.809), vec2(-0.809, 0.588));
	mat2 nrot3 = mat2(vec2(-0.375, 0.927), vec2(-0.927, -0.375));
	vec2 w_dir = (dot(u_wind_dir, u_wind_dir) > 1e-4) ? normalize(u_wind_dir) : vec2(0.891, 0.454);
	vec2 w_perp = vec2(-w_dir.y, w_dir.x);

	// Tier 1 Beaufort 0..12 modulation: glassy mirror calm at B0 -> wind-anisotropic ripples above B4 (u_wind_strength > 0.6)
	float wind_rip = mix(0.22, 1.0, smoothstep(0.05, 0.45, u_wind_strength));
	float wind_rip_fine = wind_rip * wind_rip;
	float wind_aniso = smoothstep(0.60, 1.80, u_wind_strength);
	vec2 aniso_xz = v_world_pos.xz + w_perp * (dot(v_world_pos.xz, w_perp) * (wind_aniso * 0.24));
	vec2 aniso_dx = wxz_dx + w_perp * (dot(wxz_dx, w_perp) * (wind_aniso * 0.24));
	vec2 aniso_dy = wxz_dy + w_perp * (dot(wxz_dy, w_perp) * (wind_aniso * 0.24));

	// P0-5: Strictly use CPU-integrated u_wind_uv_phase with exact divisors/multiples of 1024.0 (zero jump at u_time >= 600s!)
	vec2 nuv1 = v_world_pos.xz * 0.019 - u_wind_uv_phase;
	vec2 nuv2 = (nrot1 * aniso_xz) * 0.052 - (nrot1 * (u_wind_uv_phase * 2.0));
	vec2 nuv3 = (nrot2 * aniso_xz) * 0.138 - (nrot2 * (u_wind_uv_phase * 2.0));

	// 2-channel BC5/ETC2_RG11 normal reconstruction: sample ONLY .rg, flip OpenGL +Y to BINORMAL (+Z/+V) before rotation
	vec2 raw1 = texture(u_ocean_normal, nuv1).rg * 2.0 - 1.0;
	vec2 raw2 = texture(u_ocean_normal, nuv2).rg * 2.0 - 1.0;
	vec2 raw3 = texture(u_ocean_normal, nuv3).rg * 2.0 - 1.0;

	vec2 g1 = vec2(raw1.x, -raw1.y);
	vec2 g2 = vec2(raw2.x, -raw2.y);
	vec2 g3 = vec2(raw3.x, -raw3.y);

	float nz1 = sqrt(max(0.0, 1.0 - dot(g1, g1)));
	float nz2 = sqrt(max(0.0, 1.0 - dot(g2, g2)));
	float nz3 = sqrt(max(0.0, 1.0 - dot(g3, g3)));

	vec2 n_xy = g1 * (0.56 * far_aa * wind_rip)
		+ (g2 * nrot1) * (0.60 * mid_fade * wind_rip_fine)
		+ (g3 * nrot2) * (0.44 * near_fade * wind_rip_fine);
	float n_z_acc = max(0.35, mix(1.0, nz1, wind_rip) * mix(1.0, nz2, wind_rip_fine) * mix(1.0, nz3, near_fade * 0.35 * wind_rip_fine));

	// 4th ultra-fine capillary ripple octave (< 85m, respects u_battery_saver; explicit textureGrad avoids Metal quad-derivative bugs!)
	if (ultra_near_fade > 0.01) {
		vec2 nuv4 = (nrot3 * aniso_xz) * 0.32 - (nrot3 * (u_wind_uv_phase * 4.0));
		vec2 raw4 = textureGrad(u_ocean_normal, nuv4, (nrot3 * aniso_dx) * 0.32, (nrot3 * aniso_dy) * 0.32).rg * 2.0 - 1.0;
		vec2 g4 = vec2(raw4.x, -raw4.y);
		float nz4 = sqrt(max(0.0, 1.0 - dot(g4, g4)));
		n_xy += (g4 * nrot3) * (0.28 * ultra_near_fade * wind_rip_fine);
		n_z_acc = max(0.32, n_z_acc * mix(1.0, nz4, ultra_near_fade * 0.5 * wind_rip_fine));
	}

	// Raindrop concentric ripple rings within 45m of camera during rain/storm
	if (u_rain_factor > 0.02 && v_cam_dist < 46.0) {
		float rain_mask = u_rain_factor * (1.0 - smoothstep(22.0, 45.0, v_cam_dist));
		vec2 rip_a = eval_rain_ripple_layer(v_world_pos.xz, 0.72, 1.35, u_time);
		vec2 rip_b = eval_rain_ripple_layer(v_world_pos.xz + vec2(3.7, -2.1), 1.12, 1.68, u_time + 0.43);
		n_xy += (rip_a + rip_b * 0.78) * (0.52 * rain_mask);
	}
	vec3 n_detail = normalize(vec3(n_xy, n_z_acc));

	// Screen-space geometric & detail-normal derivative variance AA (strictly uniform control flow!)
	vec3 dndu = dFdx(NORMAL);
	vec3 dndv = dFdy(NORMAL);
	float geom_var = clamp(dot(dndu, dndu) + dot(dndv, dndv), 0.0, 0.35);
	vec3 dn_det_dx = dFdx(n_detail);
	vec3 dn_det_dy = dFdy(n_detail);
	float detail_var = clamp(dot(dn_det_dx, dn_det_dx) + dot(dn_det_dy, dn_det_dy), 0.0, 0.50);

	// 2 wind-drifted rotated 4-channel foam atlas samples (R=thick, G=lace, B=subsurface bubbles, A=height)
	// P0-5: CPU-integrated u_wind_uv_phase (exact 1x/2x divisors of 1024.0) + B7+ wind-streaked lace elongation along w_dir
	float foam_wind_stretch = smoothstep(0.90, 2.10, u_wind_strength);
	vec2 foam_xz = v_world_pos.xz - w_dir * (dot(v_world_pos.xz, w_dir) * (foam_wind_stretch * 0.28));
	vec2 f_uv_a = foam_xz * 0.048 - u_wind_uv_phase * 1.0;
	vec2 f_uv_b = (nrot1 * foam_xz) * 0.118 - (nrot1 * (u_wind_uv_phase * 2.0));
	vec4 f_a = texture(u_foam_tex, f_uv_a);
	vec4 f_b = texture(u_foam_tex, f_uv_b);

	float foam_thick_tex = clamp(f_a.r * 0.60 + f_b.r * 0.40, 0.0, 1.0);
	float foam_lace_tex = clamp(f_a.g * 0.56 + f_b.g * 0.44, 0.0, 1.0);
	float foam_sub_tex = clamp(f_a.b * 0.62 + f_b.b * 0.38, 0.0, 1.0);
	float foam_height_tex = clamp(f_a.a * 0.58 + f_b.a * 0.42, 0.0, 1.0);
	// Uniform-control-flow foam height derivatives (above FRONT_FACING branch -> zero waterline NaN on Metal/Vulkan)
	float df_x = dFdx(foam_height_tex);
	float df_y = dFdy(foam_height_tex);

	vec3 sun_d = (dot(u_sun_dir, u_sun_dir) > 1e-6) ? normalize(u_sun_dir) : vec3(0.85, 0.28, -0.44);
	vec3 moon_d = (dot(u_moon_dir, u_moon_dir) > 1e-6) ? normalize(u_moon_dir) : vec3(-0.85, -0.28, 0.44);
	vec3 world_view = normalize(INV_VIEW_MATRIX[3].xyz - v_world_pos);
	vec3 view_dir = normalize(VIEW);

	// 2. Underwater Upward View (SSN-189 Submerged -> Snell's Window + Total Internal Reflection!)
	if (!FRONT_FACING) {
		vec3 under_n = normalize(NORMAL);
		float ndotv_u = clamp(abs(dot(under_n, view_dir)), 0.0, 1.0);
		float snell_angle = ndotv_u + (n_detail.x + n_detail.y) * 0.14;
		float snell_window = smoothstep(0.56, 0.76, snell_angle);
		vec3 sky_portal = mix(u_horizon_color, u_zenith_color * 1.35 + vec3(0.08, 0.25, 0.30), smoothstep(0.68, 0.96, ndotv_u));
		float sun_burst = pow(max(dot(-world_view, sun_d), 1e-5), 6.0) * 1.45 * u_day_factor;
		float moon_burst = pow(max(dot(-world_view, moon_d), 1e-5), 8.0) * 0.52 * (1.0 - u_day_factor) * smoothstep(0.04, 0.20, moon_d.y);
		sky_portal += u_sun_color * sun_burst + vec3(0.72, 0.85, 1.0) * moon_burst;
		vec3 tir_col = vec3(0.010, 0.075, 0.135) * max(0.25, u_day_factor);
		ALBEDO = mix(tir_col, sky_portal * max(0.18, u_day_factor), snell_window);
		EMISSION = sky_portal * snell_window * 0.28 * max(u_day_factor, 0.22);
		NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_detail, 0.65)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = 0.75;
		ROUGHNESS = 0.12;
		METALLIC = 0.0;
		SPECULAR = 0.65;
	} else {
		// 3. Real Reverse-Z Scene Depth & Screen-Space Refraction (NaN-safe w guard + Battery-Saver bypass!)
		float depth_raw = 0.0;
		float eff_ray_d = 80.0;
		float eff_vert_d = 80.0;
		vec3 under_col = vec3(0.0);

		// Fast distance early-outs for Truong Sa Lon shore, Coral Reef, and Satellite Islands (skips trig/loops in open water!)
		float ts_inner = 0.0;
		float ts_shallow = 0.0;
		float shore_sub = 0.0;
		float shore_lace = 0.0;
		float shore_thick = 0.0;
		if (v_shore_ratio < 1.68) {
			vec2 ts_rel_f = v_world_pos.xz - vec2(0.0, -240.0);
			float ts_ang_f = (dot(ts_rel_f, ts_rel_f) > 1e-4) ? atan(ts_rel_f.y, ts_rel_f.x) : 0.0;
			float ts_warp = sin(ts_ang_f * 7.0 + 0.65 + u_time * 0.14) * 0.025
				+ cos(ts_ang_f * 13.0 - 1.10 - u_time * 0.11) * 0.014;
			float r_ts = v_shore_ratio + ts_warp;

			ts_inner = 1.0 - smoothstep(0.98, 1.22, r_ts);
			ts_shallow = 1.0 - smoothstep(0.98, 1.62, r_ts);

			// Truong Sa 2-beat surf: incoming breaking swash + receding thin backwash lace + turquoise shore glow
			if (r_ts < 1.24 && r_ts > 0.85) {
				float swash_phase = (r_ts - 1.0) * 68.0 - u_time * 2.35 + foam_lace_tex * 2.8 + sin(ts_ang_f * 5.0) * 1.4;
				float swash_band = 1.0 - smoothstep(0.0, 0.095, abs(r_ts - 1.055));
				float swash_wave = smoothstep(-0.18, 0.62, sin(swash_phase));
				float swash_env = swash_band * (0.30 + 0.70 * swash_wave) * (1.0 + u_storm_factor * 0.32);

				float backwash_phase = (r_ts - 1.0) * 92.0 + u_time * 1.55 + foam_lace_tex * 3.6 + cos(ts_ang_f * 9.0) * 1.2;
				float backwash_band = 1.0 - smoothstep(0.0, 0.052, abs(r_ts - 1.012));
				float backwash_wave = smoothstep(-0.25, 0.55, sin(backwash_phase));
				float backwash_env = backwash_band * (0.28 + 0.72 * backwash_wave);

				shore_sub = (1.0 - smoothstep(0.0, 0.15, abs(r_ts - 1.055))) * (0.42 + 0.58 * foam_sub_tex) * (0.55 + 0.45 * max(swash_wave, backwash_wave));
				float shore_lace_env = max(swash_env * 0.92, backwash_env * 0.84);
				float shore_erode = mix(0.76, 0.16, clamp(shore_lace_env, 0.0, 1.0));
				shore_lace = smoothstep(shore_erode, shore_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.25, shore_lace_env) * 0.90;
				shore_thick = smoothstep(0.36, 0.86, swash_env * 0.96 + backwash_env * 0.35) * smoothstep(0.24, 0.72, foam_thick_tex) * 0.86;
			}
		}

		// Outer Coral Reef shoal (-1275, -1515) shallows & 3-layer breaker (fast AABB early-out!)
		float coral_inner = 0.0;
		float coral_shallow = 0.0;
		float coral_sub = 0.0;
		float coral_lace = 0.0;
		float coral_thick = 0.0;
		vec2 coral_rel = v_world_pos.xz - vec2(-1275.0, -1515.0);
		if (abs(coral_rel.x) < 312.0 && abs(coral_rel.y) < 312.0) {
			float coral_dist = length(coral_rel);
			if (coral_dist < 312.0) {
				coral_inner = 1.0 - smoothstep(45.0, 150.0, coral_dist);
				coral_shallow = 1.0 - smoothstep(95.0, 310.0, coral_dist);
				if (coral_dist > 76.0 && coral_dist < 168.0) {
					float coral_band = 1.0 - smoothstep(0.0, 26.0, abs(coral_dist - 122.0));
					float coral_wave = smoothstep(-0.12, 0.65, sin(coral_dist * 0.34 - u_time * 2.0 + foam_lace_tex * 3.0));
					float coral_env = coral_band * (0.34 + 0.66 * coral_wave) * 0.54;
					float coral_erode = mix(0.76, 0.22, coral_env);
					coral_sub = (1.0 - smoothstep(0.0, 44.0, abs(coral_dist - 122.0))) * (0.40 + 0.60 * foam_sub_tex) * 0.52;
					coral_lace = smoothstep(coral_erode, coral_erode + 0.16, foam_lace_tex) * smoothstep(0.05, 0.22, coral_env) * 0.62;
					coral_thick = smoothstep(0.32, 0.78, coral_env) * smoothstep(0.28, 0.76, foam_thick_tex) * 0.44;
				}
			}
		}

		// 8-slot Satellite Island asymmetric multi-beat surf & lagoon shallows (fast regional + per-slot AABB early-out!)
		float sat_inner = 0.0;
		float sat_shallow = 0.0;
		float sat_sub = 0.0;
		float sat_lace = 0.0;
		float sat_thick = 0.0;
		if (v_shore_ratio > 3.0 && abs(v_world_pos.x) < 3500.0 && abs(v_world_pos.z) < 2800.0) {
			for (int i = 0; i < 8; i++) {
				vec4 sm = u_sat_islands[i];
				if (sm.z <= 0.001 || sm.w <= 0.001) {
					continue;
				}
				vec2 sdiff = abs(v_world_pos.xz - sm.xy);
				if (sdiff.x >= sm.z * 1.75 || sdiff.y >= sm.w * 1.75) {
					continue;
				}
				vec2 srel = (v_world_pos.xz - sm.xy) / sm.zw;
				float er = length(srel);
				if (er < 1.72) {
					float sang = (er > 1e-4) ? atan(srel.y, srel.x) : 0.0;
					float sat_warp = sin(sang * 7.0 + float(i) * 1.7 + u_time * 0.13) * 0.025
						+ cos(sang * 13.0 - float(i) * 2.3 - u_time * 0.10) * 0.014;
					float er_w = er + sat_warp;
					sat_inner = max(sat_inner, 1.0 - smoothstep(0.95, 1.24, er_w));
					sat_shallow = max(sat_shallow, 1.0 - smoothstep(0.95, 1.66, er_w));
					if (er_w < 1.32 && er_w > 0.85) {
						float s_swash_band = 1.0 - smoothstep(0.0, 0.145, abs(er_w - 1.075));
						float s_swash_wave = smoothstep(-0.18, 0.62, sin((er_w - 1.0) * 52.0 - u_time * 2.25 + foam_lace_tex * 2.8 + float(i)));
						float s_swash_env = s_swash_band * (0.30 + 0.70 * s_swash_wave) * (1.0 + u_storm_factor * 0.30);

						float s_back_band = 1.0 - smoothstep(0.0, 0.075, abs(er_w - 1.015));
						float s_back_wave = smoothstep(-0.25, 0.55, sin((er_w - 1.0) * 76.0 + u_time * 1.50 + foam_lace_tex * 3.4 - float(i)));
						float s_back_env = s_back_band * (0.28 + 0.72 * s_back_wave);

						float s_sub_band = 1.0 - smoothstep(0.0, 0.21, abs(er_w - 1.07));
						sat_sub = max(sat_sub, s_sub_band * (0.42 + 0.58 * foam_sub_tex) * (0.55 + 0.45 * max(s_swash_wave, s_back_wave)));

						float s_lace_env = max(s_swash_env * 0.90, s_back_env * 0.82);
						float s_erode = mix(0.76, 0.18, clamp(s_lace_env, 0.0, 1.0));
						sat_lace = max(sat_lace, smoothstep(s_erode, s_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.24, s_lace_env) * 0.86);
						sat_thick = max(sat_thick, smoothstep(0.38, 0.86, s_swash_env * 0.92 + s_back_env * 0.30) * smoothstep(0.24, 0.74, foam_thick_tex) * 0.82);
					}
				}
			}
		}

		if (u_battery_saver < 0.5) {
			depth_raw = textureLod(depth_tex, SCREEN_UV, 0.0).r;
			vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth_raw);
			vec4 view_scene = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
			float w_sign = (view_scene.w < 0.0) ? -1.0 : 1.0;
			view_scene.xyz /= max(abs(view_scene.w), 1e-5) * w_sign;
			vec4 world_scene = INV_VIEW_MATRIX * vec4(view_scene.xyz, 1.0);

			float ray_depth = (depth_raw > 0.000005) ? max((-view_scene.z) - (-VERTEX.z), 0.0) : 80.0;
			float vert_depth = (depth_raw > 0.000005) ? max(v_world_pos.y - world_scene.y, 0.0) : 80.0;

			float refr_amp = clamp(ray_depth * 0.006, 0.0, 0.022) * mid_fade;
			vec2 refr_uv = clamp(SCREEN_UV + n_detail.xy * refr_amp, vec2(0.002), vec2(0.998));
			float refr_depth_raw = textureLod(depth_tex, refr_uv, 0.0).r;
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

			under_col = textureLod(screen_tex, sample_uv, 0.0).rgb;

			// Dancing sunlit underwater caustics on visible coral sand & corals (vert_depth < 9.5m; explicit textureGrad!)
			if (eff_vert_d < 9.5 && u_day_factor > 0.10) {
				float c_mask = exp(-eff_vert_d * 0.24) * u_day_factor * (1.0 - u_storm_factor * 0.72) * mid_fade;
				float c1 = textureGrad(u_foam_tex, seabed_world.xz * 0.085 + vec2(u_time * 0.030, u_time * 0.018), wxz_dx * 0.085, wxz_dy * 0.085).g;
				float c2 = textureGrad(u_foam_tex, (nrot1 * seabed_world.xz) * 0.118 + vec2(-u_time * 0.022, u_time * 0.032), (nrot1 * wxz_dx) * 0.118, (nrot1 * wxz_dy) * 0.118).g;
				float caustics = pow(max(clamp(c1 * c2 * 2.5, 0.0, 1.0), 1e-5), 1.75) * c_mask;
				under_col += vec3(0.45, 0.90, 0.85) * caustics * 0.62;
			}
		}

		// 4. 3-Layer Physical Foam Masks (Contact, Multi-Beat Shore Surf, Coral Reef, DK1, Jacobian Crests, Langmuir, Wakes)
		float contact_band = (1.0 - smoothstep(0.06, 1.40, eff_vert_d)) * step(0.000005, depth_raw);
		float contact_wide = (1.0 - smoothstep(0.08, 2.80, eff_vert_d)) * step(0.000005, depth_raw);
		float contact_wave = 0.52 + 0.48 * sin(eff_vert_d * 6.5 - u_time * 2.6 + foam_lace_tex * 4.2);
		float contact_env = contact_band * contact_wave;
		float contact_erode = mix(0.74, 0.16, contact_env);
		float contact_sub = contact_wide * (0.42 + 0.58 * foam_sub_tex) * 0.75;
		float contact_lace = smoothstep(contact_erode, contact_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.25, contact_env) * 0.88;
		float contact_thick = smoothstep(0.38, 0.86, contact_env + contact_band * 0.25) * smoothstep(0.24, 0.72, foam_thick_tex) * 0.86;

		// DK1/15 Platform & Offshore Oil Rig Dai Hung-TS jacket leg aerated surf (fast southern-sector early-out!)
		float dk1_sub = 0.0;
		float dk1_lace = 0.0;
		float dk1_thick = 0.0;
		float rig_sub = 0.0;
		float rig_lace = 0.0;
		float rig_thick = 0.0;
		if (v_world_pos.z > 1250.0 && v_world_pos.x > 160.0) {
			vec2 dk1_rel = abs(v_world_pos.xz - vec2(1555.0, 1315.0));
			if (dk1_rel.x < 34.0 && dk1_rel.y < 34.0) {
				float leg_d = length(dk1_rel - vec2(12.8, 12.8));
				float leg_ring = 1.0 - smoothstep(1.2, 6.2, leg_d);
				float leg_wide = 1.0 - smoothstep(1.0, 9.2, leg_d);
				float leg_pulse = 0.5 + 0.5 * sin(leg_d * 2.6 - u_time * 3.2 + foam_lace_tex * 3.0);
				float dk_env = leg_ring * leg_pulse;
				float dk_erode = mix(0.74, 0.18, dk_env);
				dk1_sub = leg_wide * (0.45 + 0.55 * foam_sub_tex) * (0.55 + 0.45 * leg_pulse) * 0.85;
				dk1_lace = smoothstep(dk_erode, dk_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.25, dk_env) * 0.88;
				dk1_thick = smoothstep(0.38, 0.85, dk_env) * smoothstep(0.24, 0.74, foam_thick_tex) * 0.88;
			}
			vec2 rig_rel = abs(v_world_pos.xz - vec2(220.0, 2620.0));
			if (rig_rel.x < 38.0 && rig_rel.y < 36.0) {
				float rig_leg_d = length(rig_rel - vec2(15.29, 12.60));
				float rig_ring = 1.0 - smoothstep(1.4, 6.8, rig_leg_d);
				float rig_wide = 1.0 - smoothstep(1.2, 10.2, rig_leg_d);
				float rig_pulse = 0.5 + 0.5 * sin(rig_leg_d * 2.4 - u_time * 3.1 + foam_lace_tex * 3.0);
				float rig_env = rig_ring * rig_pulse;
				float rig_erode = mix(0.74, 0.18, rig_env);
				rig_sub = rig_wide * (0.45 + 0.55 * foam_sub_tex) * (0.55 + 0.45 * rig_pulse) * 0.88;
				rig_lace = smoothstep(rig_erode, rig_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.25, rig_env) * 0.90;
				rig_thick = smoothstep(0.38, 0.85, rig_env) * smoothstep(0.24, 0.74, foam_thick_tex) * 0.90;
			}
		}

		// Jacobian Breaking Wave Crest Foam + Leeward Trailing (0.2..6.65m Force-12 14m swells, deep blue troughs)
		float calm_wave_damp = smoothstep(0.18, 0.56, u_wave_height);
		float high_wave_boost = smoothstep(1.25, 6.20, u_wave_height);
		float super_storm_boost = smoothstep(3.20, 6.50, u_wave_height);
		float h_norm = v_wave_y / max(u_wave_height, 0.65);

		float jac_compress = clamp(1.0 - v_jacobian, 0.0, 1.5);
		float lee_trail = clamp(v_leeward * 2.2, 0.0, 1.0) * smoothstep(-0.22, 0.52, h_norm);
		float front_spill = clamp(-v_leeward * 1.8, 0.0, 1.0) * smoothstep(0.35, 0.95, h_norm);

		float crest_band = smoothstep(mix(0.56, 0.38, super_storm_boost), mix(1.24, 1.02, super_storm_boost), h_norm);
		float steep_crest = clamp(v_crest_foam * 0.58 + jac_compress * 0.72, 0.0, 0.95) * smoothstep(0.18, 0.80, h_norm);
		float crest_signal = crest_band * (0.64 + high_wave_boost * 0.22)
			+ steep_crest * 0.62
			+ front_spill * 0.20
			+ max(u_storm_factor * 0.12, super_storm_boost * 0.16) * crest_band;
		vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float lee_wc_bias = mix(1.0, 0.72 + 0.45 * clamp(dot(world_n.xz, w_dir) * 2.2, -0.5, 1.0), smoothstep(0.90, 1.65, u_wind_strength));
		float whitecap_intensity = (0.44 + 0.46 * max(u_storm_factor, smoothstep(0.85, 5.40, u_wave_height))) * lee_wc_bias;

		float wc_sub_env = clamp(
			(smoothstep(0.18, 0.76, crest_signal) * 0.85
				+ lee_trail * (0.48 + 0.32 * high_wave_boost)
				+ jac_compress * 0.35 * smoothstep(0.0, 0.55, h_norm))
			* calm_wave_damp * (0.50 + 0.50 * whitecap_intensity),
			0.0,
			1.0
		);
		float wc_sub = wc_sub_env * (0.38 + 0.62 * foam_sub_tex);

		float wc_lace_env = clamp(
			(smoothstep(0.34, 0.84, crest_signal) * 0.82
				+ lee_trail * (0.34 + 0.36 * high_wave_boost + 0.25 * u_storm_factor))
			* calm_wave_damp * whitecap_intensity,
			0.0,
			1.0
		);
		float wc_erode = mix(0.76, 0.18, wc_lace_env);
		float wc_lace = smoothstep(wc_erode, wc_erode + 0.16, foam_lace_tex) * smoothstep(0.06, 0.26, wc_lace_env) * 0.82;

		float wc_core_env = smoothstep(0.54, 0.98, crest_signal + (foam_thick_tex - 0.50) * 0.34)
			* calm_wave_damp * whitecap_intensity;
		float wc_thick = clamp(wc_core_env * smoothstep(0.28, 0.76, foam_thick_tex), 0.0, 0.86);

		// Wind-Driven Langmuir Foam Ribbons (camera-anchored + scalar u_wind_along_phase -> zero jump or reverse drift!)
		float langmuir_enable = max(smoothstep(0.30, 0.90, u_storm_factor), smoothstep(1.35, 5.20, u_wave_height));
		float langmuir_lace = 0.0;
		float langmuir_sub = 0.0;
		if (langmuir_enable > 0.01) {
			vec2 rel_cam = v_world_pos.xz - u_ocean_anchor_xz;
			float l_along = dot(rel_cam, w_dir);
			float l_across = dot(rel_cam, w_perp);
			float meander = sin(l_along * 0.018 - u_wind_along_phase * 12.5663706) * 1.8;
			vec2 l_uv1 = vec2(l_along * 0.0065 - u_wind_along_phase * 1.0, (l_across + meander) * 0.056);
			vec2 l_uv2 = vec2(l_along * 0.0110 - u_wind_along_phase * 2.0, (l_across - meander * 0.7) * 0.088);
			float da_dx = dot(wxz_dx, w_dir);
			float da_dy = dot(wxz_dy, w_dir);
			float dc_dx = dot(wxz_dx, w_perp);
			float dc_dy = dot(wxz_dy, w_perp);
			vec4 ls1 = textureGrad(u_foam_tex, l_uv1, vec2(da_dx * 0.0065, dc_dx * 0.056), vec2(da_dy * 0.0065, dc_dy * 0.056));
			vec4 ls2 = textureGrad(u_foam_tex, l_uv2, vec2(da_dx * 0.0110, dc_dx * 0.088), vec2(da_dy * 0.0110, dc_dy * 0.088));
			float l_lace_tex = ls1.g * 0.62 + ls2.g * 0.38;
			float l_sub_tex = ls1.b * 0.60 + ls2.b * 0.40;
			float lane_wave = smoothstep(0.54, 0.94, sin((l_across + meander) * 0.28) * 0.5 + 0.5);
			float slope_mask = smoothstep(-0.25, 0.65, h_norm);
			float l_env = lane_wave * slope_mask * langmuir_enable * (0.42 + 0.58 * mid_fade) * (0.46 + super_storm_boost * 0.14);
			float l_erode = mix(0.74, 0.30, clamp(l_env * 1.6, 0.0, 1.0));
			langmuir_lace = clamp(smoothstep(l_erode, l_erode + 0.16, l_lace_tex) * smoothstep(0.05, 0.25, l_env) * 0.48, 0.0, 0.46);
			langmuir_sub = clamp(l_env * l_sub_tex * 0.55, 0.0, 0.36);
		}

		// Kelvin V-Wakes & Hull Lap (AABB distance early-out skips open-water pixels!)
		float sub_wake_raw = 0.0;
		float hull_lap_raw = 0.0;
		if (u_sub_surf > 0.01) {
			vec2 sub_abs = abs(v_world_pos.xz - u_sub_pos);
			if (u_sub_speed >= 0.15 && sub_abs.x < 180.0 && sub_abs.y < 180.0) {
				sub_wake_raw = eval_kelvin_wake(v_world_pos.xz, u_sub_pos, u_sub_dir, u_sub_speed, 165.0, 12.0) * u_sub_surf;
			}
			if (sub_abs.x < 42.0 && sub_abs.y < 42.0) {
				vec2 d_sub = v_world_pos.xz - u_sub_pos;
				vec2 sf = (dot(u_sub_dir, u_sub_dir) > 1e-4) ? normalize(u_sub_dir) : vec2(1.0, 0.0);
				vec2 sr = vec2(-sf.y, sf.x);
				vec2 sub_local = vec2(dot(d_sub, sf), dot(d_sub, sr));
				float hull_dist = length(sub_local * vec2(0.22, 1.0));
				float hull_edge = 1.0 - smoothstep(7.2, 9.2, hull_dist);
				hull_lap_raw = clamp(exp(-hull_dist * 0.42) * (1.25 + 0.55 * sin(u_time * 2.2 + sub_local.x * 0.4)), 0.0, 1.0) * hull_edge * u_sub_surf;
			}
		}
		float aux_wake_raw = 0.0;
		if (u_aux_speed >= 0.15) {
			vec2 aux_abs = abs(v_world_pos.xz - u_aux_pos);
			if (aux_abs.x < 75.0 && aux_abs.y < 75.0) {
				aux_wake_raw = eval_kelvin_wake(v_world_pos.xz, u_aux_pos, u_aux_dir, u_aux_speed, 65.0, 4.5);
			}
		}
		float wake_raw = clamp(sub_wake_raw + aux_wake_raw * 0.92 + hull_lap_raw, 0.0, 1.0);

		float wake_sub = clamp(mix(wake_raw, sqrt(wake_raw), 0.65) * (0.45 + 0.55 * foam_sub_tex), 0.0, 0.95);
		float wake_erode = mix(0.76, 0.16, wake_raw);
		float wake_lace = smoothstep(wake_erode, wake_erode + 0.16, foam_lace_tex) * smoothstep(0.05, 0.24, wake_raw) * 0.86;
		float wake_thick = smoothstep(0.36, 0.86, wake_raw) * smoothstep(0.24, 0.74, foam_thick_tex) * 0.88;

		float platform_sub = max(dk1_sub, rig_sub);
		float platform_lace = max(dk1_lace, rig_lace);
		float platform_thick = max(dk1_thick, rig_thick);

		float total_sub_foam = clamp(
			max(max(max(contact_sub * 0.88, shore_sub * 0.92), coral_sub), max(sat_sub * 0.86, platform_sub * 0.90))
			+ wc_sub * 0.82 + langmuir_sub * 0.55 + wake_sub * 0.88,
			0.0,
			0.92
		);
		float foam_lace_mask = clamp(
			max(max(max(contact_lace * 0.90, shore_lace * 0.90), coral_lace), max(sat_lace * 0.86, platform_lace * 0.90))
			+ wc_lace * 0.86 + langmuir_lace * 0.78 + wake_lace * 0.88,
			0.0,
			0.90
		);
		float foam_thick_mask = clamp(
			max(max(max(contact_thick * 0.88, shore_thick * 0.88), coral_thick), max(sat_thick * 0.84, platform_thick * 0.88))
			+ wc_thick * 0.90 + wake_thick * 0.88,
			0.0,
			0.92
		);

		// 5. Physical Beer-Lambert Depth Absorption + Rich 3-Stop South China Sea Scatter Palette
		float opt_depth = mix(eff_vert_d, eff_ray_d, 0.28);
		vec3 extinction = vec3(0.44, 0.135, 0.088) * (1.0 + u_storm_factor * 0.65);
		vec3 transmittance = (u_battery_saver < 0.5) ? exp(-opt_depth * extinction) : vec3(0.0);

		float depth_shallow = (u_battery_saver < 0.5) ? exp(-opt_depth * 0.14) : 0.0;
		float depth_sand = (u_battery_saver < 0.5) ? exp(-opt_depth * 0.34) : 0.0;
		float shallow_mask = clamp(max(max(depth_shallow, sat_shallow * 0.86), max(ts_shallow * 0.88, coral_shallow * 0.92)), 0.0, 1.0);
		float sand_mask = clamp(max(max(depth_sand, sat_inner * 0.84), max(ts_inner * 0.86, coral_inner * 0.90)), 0.0, 1.0);

		vec3 day_scale = vec3(max(0.22, u_day_factor));
		vec3 storm_deep = vec3(0.020, 0.095, 0.165) * max(0.30, u_day_factor);
		vec3 base_deep = mix(u_deep_color * day_scale, storm_deep, u_storm_factor * 0.65);
		float shallow_lit = mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.36);
		vec3 base_emerald = mix(u_shallow_color, vec3(0.020, 0.410, 0.495), 0.48) * shallow_lit;
		vec3 base_coral_sand = vec3(0.090, 0.625, 0.620) * shallow_lit;

		vec3 scatter_col = mix(base_deep, base_emerald, smoothstep(0.02, 0.78, shallow_mask));
		scatter_col = mix(scatter_col, base_coral_sand, smoothstep(0.10, 0.92, sand_mask) * 0.72);
		vec3 water_col = max(under_col * transmittance + scatter_col * (1.0 - transmittance), base_deep * 0.62);

		// Layer 1 Foam: Subsurface Aerated Turquoise Bubble Cloud (luminous aeration below water skin!)
		vec3 sub_bubble_col = mix(vec3(0.075, 0.56, 0.58), vec3(0.16, 0.72, 0.70), 0.45 + 0.55 * shallow_mask)
			* mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.28);
		water_col = mix(water_col, max(water_col * 1.15, sub_bubble_col), total_sub_foam * 0.62);

		// Enhanced Backlit Emerald & Turquoise Crest Subsurface Scattering across 0.2..6.65m swells (translucent 14m storm ridges!)
		float back_lit = pow(clamp(dot(world_view, -sun_d), 1e-5, 1.0), 2.6);
		float wrap_sun = clamp(dot(world_n, sun_d) * 0.5 + 0.5, 0.0, 1.0);
		float swell_storm_t = smoothstep(1.80, 6.40, u_wave_height);
		float crest_norm = clamp(v_wave_y / max(u_wave_height, 0.45), -0.5, 1.35);
		float sss_presence = max(shallow_mask, max(u_storm_factor * 0.72, swell_storm_t * 0.92));
		float crest_thin = smoothstep(0.06, 0.78, crest_norm + 0.14 + swell_storm_t * 0.08) * (0.48 + 0.52 * sss_presence);
		float sss_energy = (0.28 + back_lit * (0.95 + swell_storm_t * 0.35) + wrap_sun * 0.26) * mix(0.24, 1.0, u_day_factor) * (1.0 - u_storm_factor * 0.22);
		vec3 sss_tint = mix(u_sss_color, vec3(0.06, 0.54, 0.50), swell_storm_t * 0.55);
		water_col += sss_tint * crest_thin * sss_energy * (0.55 + swell_storm_t * 0.22);
		float crest_backlit = pow(max(dot(world_view, -sun_d), 1e-5), 4.0)
			* smoothstep(0.32, 0.95, h_norm)
			* u_day_factor
			* smoothstep(0.25, 1.2, u_wave_height)
			* (1.0 - u_storm_factor * 0.35);
		water_col += vec3(0.05, 0.62, 0.58) * crest_backlit * 0.72;

		// 6. Dielectric Schlick Fresnel Sky Reflection (F0 = 0.02, clamped <= 0.46 to prevent daytime whiteout!)
		vec3 perturbed_n = normalize(NORMAL + (TANGENT * n_detail.x + BINORMAL * n_detail.y) * (0.30 * far_aa));
		float ndotv = clamp(dot(perturbed_n, view_dir), 0.0, 1.0);
		float one_minus_ndotv = max(1.0 - ndotv, 1e-5);
		float fresnel = 0.02 + 0.98 * pow(one_minus_ndotv, 5.0);
		float refl_weight = clamp(fresnel * mix(0.30, 0.54, 1.0 - depth_shallow), 0.0, 0.46);
		vec3 sky_refl = mix(u_zenith_color, u_horizon_color, pow(one_minus_ndotv, 1.85));
		water_col = mix(water_col, sky_refl, refl_weight);

		// 7. Layer 2 (Crisp Eroded Lace) + Layer 3 (Raised 3D Creamy Whitecap & Micro-Bevel Self-Shadowing)
		float foam_elev_w = foam_thick_mask * 0.85 + foam_lace_mask * 0.25;
		float bevel_fade = near_fade * (1.0 - smoothstep(18.0, 95.0, v_cam_dist));
		float df_elev_x = df_x * foam_elev_w;
		float df_elev_y = df_y * foam_elev_w;
		vec3 active_l_world = (sun_d.y >= -0.02) ? sun_d : normalize(vec3(moon_d.x, max(moon_d.y, 0.18), moon_d.z));
		vec3 active_l_view = normalize((VIEW_MATRIX * vec4(active_l_world, 0.0)).xyz);
		float bevel_dot = clamp((-df_elev_x * active_l_view.x + df_elev_y * active_l_view.y) * (16.0 * bevel_fade), -0.35, 0.35);
		float bevel_lit = clamp(0.58 + bevel_dot, 0.20, 1.0);

		float foam_ndotl = clamp(dot(world_n, active_l_world) * 0.65 + 0.35, 0.0, 1.0);
		float foam_shade = clamp(foam_ndotl * 0.68 + bevel_lit * 0.32 + (foam_height_tex - 0.5) * 0.18 * foam_thick_mask, 0.20, 1.12);

		vec3 foam_day_lit = mix(vec3(0.95, 0.95, 0.92), u_sun_color * 0.55 + vec3(0.45, 0.44, 0.41), 0.45);
		vec3 foam_lit_col = u_foam_color * mix(vec3(0.46, 0.56, 0.72), foam_day_lit, u_day_factor);
		vec3 foam_shadow_col = mix(vec3(0.10, 0.16, 0.26), vec3(0.44, 0.56, 0.68), u_day_factor);
		vec3 foam_storm_tint = mix(vec3(1.0), vec3(0.84, 0.90, 0.96), u_storm_factor * 0.52);

		vec3 lace_col = mix(foam_shadow_col, foam_lit_col, clamp(foam_shade * 0.85 + 0.15, 0.0, 1.0)) * foam_storm_tint;
		vec3 thick_col = mix(foam_shadow_col, foam_lit_col * 1.06, clamp(foam_shade, 0.0, 1.0)) * foam_storm_tint;

		vec3 final_col = mix(water_col, lace_col, foam_lace_mask * 0.76);
		final_col = mix(final_col, thick_col, foam_thick_mask);
		float total_foam = clamp(max(foam_thick_mask, foam_lace_mask * 0.78), 0.0, 0.94);

		// 8. Smooth Horizon Atmospheric Fog Blend (11 km visibility, seamless ocean <-> sky merge in sun, sunset, night & storm!)
		float horizon_fog = smoothstep(2600.0, 10800.0, v_cam_dist);
		float storm_haze = smoothstep(700.0, 4200.0, v_cam_dist) * u_storm_factor * 0.52;
		float total_haze = clamp(max(horizon_fog, storm_haze), 0.0, 0.96);
		final_col = mix(final_col, u_horizon_color, total_haze);

		// 9. Dual-Lobe GGX Specular Glitter for BOTH Sun & Moon (sharp diamond pow 220 + broad shimmer pow 24)
		float glitter_n_str = 0.45 * (0.12 + 0.88 * far_aa) * (1.0 - total_foam * 0.65);
		vec3 glitter_n_view = normalize(NORMAL + (TANGENT * n_detail.x + BINORMAL * n_detail.y) * glitter_n_str);
		vec3 w_glitter_n = normalize((INV_VIEW_MATRIX * vec4(glitter_n_view, 0.0)).xyz);

		float glitter_fresnel = mix(0.32, 1.0, pow(one_minus_ndotv, 2.2));
		float glitter_foam_damp = clamp(1.0 - foam_thick_mask * 0.95 - foam_lace_mask * 0.52, 0.0, 1.0);
		float storm_clear = clamp(1.0 - u_storm_factor * 0.84 - u_rain_factor * 0.20, 0.08, 1.0);
		float diamond_dist = 1.0 - smoothstep(260.0, 1650.0, v_cam_dist);
		float glitter_dist = (1.0 - smoothstep(1400.0, 6200.0, v_cam_dist)) * (1.0 - total_haze * 0.92);

		vec3 glitter_em = vec3(0.0);
		float sun_vis = smoothstep(-0.02, 0.10, sun_d.y) * smoothstep(0.05, 0.30, u_day_factor);
		if (sun_vis > 0.005) {
			vec3 raw_half_sun = sun_d + world_view;
			float rhs_len2 = dot(raw_half_sun, raw_half_sun);
			vec3 half_sun = (rhs_len2 > 1e-6) ? (raw_half_sun * inversesqrt(rhs_len2)) : vec3(0.0, 1.0, 0.0);
			float ndoth_sun = max(dot(w_glitter_n, half_sun), 1e-5);
			float low_sun_t = 1.0 - smoothstep(0.06, 0.42, sun_d.y);
			vec3 sun_glitter_col = mix(u_sun_color, vec3(1.0, 0.76, 0.38), low_sun_t * 0.48);
			float sun_e = clamp(u_light_energy * 0.65, 0.15, 1.15);
			float sun_diamond = pow(ndoth_sun, 220.0) * (0.28 + 0.72 * diamond_dist) * (1.0 - u_storm_factor * 0.65);
			float sun_shimmer = pow(ndoth_sun, 24.0) * (0.14 + 0.10 * low_sun_t);
			glitter_em += sun_glitter_col * (sun_diamond * 1.15 + sun_shimmer * 0.55) * sun_e * sun_vis * glitter_fresnel;
		}
		if (moon_d.y > 0.04) {
			float moon_vis = smoothstep(0.04, 0.18, moon_d.y) * (1.0 - u_day_factor * 0.85);
			if (moon_vis > 0.005) {
				vec3 raw_half_moon = moon_d + world_view;
				float rhm_len2 = dot(raw_half_moon, raw_half_moon);
				vec3 half_moon = (rhm_len2 > 1e-6) ? (raw_half_moon * inversesqrt(rhm_len2)) : vec3(0.0, 1.0, 0.0);
				float ndoth_moon = max(dot(w_glitter_n, half_moon), 1e-5);
				float moon_e = clamp(0.45 + u_light_energy * 0.75, 0.35, 1.0);
				float moon_diamond = pow(ndoth_moon, 220.0) * (0.25 + 0.75 * diamond_dist) * (1.0 - u_storm_factor * 0.65);
				float moon_shimmer = pow(ndoth_moon, 24.0) * 0.18;
				glitter_em += vec3(0.76, 0.88, 1.0) * (moon_diamond * 0.85 + moon_shimmer * 0.42) * moon_e * moon_vis * glitter_fresnel;
			}
		}
		glitter_em *= glitter_foam_damp * storm_clear * glitter_dist;

		ALBEDO = final_col;
		EMISSION = glitter_em;
		float normal_damp = clamp(1.0 - foam_thick_mask * 0.78 - foam_lace_mask * 0.30, 0.12, 1.0);
		NORMAL_MAP = normalize(mix(vec3(0.0, 0.0, 1.0), n_detail, 0.78 * far_aa * normal_damp)) * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = (mix(0.42, 0.68, calm_wave_damp) * mix(0.45, 1.0, wind_rip) + u_storm_factor * 0.22 + high_wave_boost * 0.10) * (0.18 + 0.82 * far_aa);

		float calm_rough_floor = mix(0.035, 0.055, smoothstep(0.05, 0.30, u_wind_strength));
		float base_rough = mix(calm_rough_floor, 0.088, calm_wave_damp) + u_storm_factor * 0.085 + high_wave_boost * 0.035;
		float aa_rough = sqrt(clamp(base_rough * base_rough + detail_var * 0.28 + geom_var * 0.38, 0.0012, 0.25));
		float far_rough = mix(aa_rough, 0.42, 1.0 - far_aa);
		float foam_rough_t = clamp(foam_thick_mask + foam_lace_mask * 0.48, 0.0, 1.0);
		ROUGHNESS = mix(clamp(far_rough, calm_rough_floor, 0.42), 0.86, foam_rough_t);
		METALLIC = 0.0;
		SPECULAR = mix(0.35, 0.14, clamp(max(foam_thick_mask * 0.95 + foam_lace_mask * 0.40, total_haze * 0.86), 0.0, 1.0));
	}
}
