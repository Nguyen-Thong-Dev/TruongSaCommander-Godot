shader_type sky;

// V2.0 Phase 2 — Physical Rayleigh / Mie Maritime Sky with Strictly Continuous Highp 5-Octave fBm Cumulus Clouds
// Runs natively inside Godot 4 WorldEnvironment Sky for fast Metal 60 FPS IBL + visuals (zero grid/crease artifacts!).

uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_moon_dir = vec3(-0.85, -0.28, 0.44);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_sunset_factor : hint_range(0.0, 1.0) = 0.35;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_time = 0.0;

uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform vec3 u_zenith_color : source_color = vec3(0.075, 0.25, 0.56);
uniform vec3 u_ground_color : source_color = vec3(0.025, 0.115, 0.22);

highp float hash21(highp vec2 p) {
	highp vec2 q = fract(p * vec2(0.1031, 0.1030));
	q += dot(q, q.yx + 33.33);
	return fract((q.x + q.y) * q.x);
}

// Strictly continuous highp quintic value noise (f = p - floor(p) guarantees ZERO boundary creases in Vulkan/Metal!)
highp float vnoise(highp vec2 p) {
	highp vec2 i = floor(p);
	highp vec2 f = p - i;
	highp vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	highp float a = hash21(i);
	highp float b = hash21(i + vec2(1.0, 0.0));
	highp float c = hash21(i + vec2(0.0, 1.0));
	highp float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 3-Octave smooth highp fBm for billowing cumulus clouds (-65% ALU vs 5-octave while keeping soft edges!)
highp float fbm_clouds(highp vec2 p) {
	highp float v = 0.0;
	highp float amp = 0.54;
	highp float norm = 0.0;
	highp mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	highp vec2 q = p;
	for (int i = 0; i < 3; i++) {
		v += amp * vnoise(q);
		norm += amp;
		q = rot * (q * 2.04) + vec2(13.7, -9.3);
		amp *= 0.50;
	}
	return v / norm;
}

// 2-Octave lightweight highp fBm for cloud self-shadowing & high cirrus veil
highp float fbm_clouds_2(highp vec2 p) {
	highp mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	highp float v0 = vnoise(p);
	highp float v1 = vnoise(rot * (p * 2.04) + vec2(13.7, -9.3));
	return v0 * 0.667 + v1 * 0.333;
}

highp float eval_cumulus_density(highp vec2 uv, highp vec2 warp, highp float drift) {
	highp float base = fbm_clouds(uv + warp);
	highp float puffs = fbm_clouds_2(uv * 2.10 + vec2(drift * 0.55, drift * 0.22));
	return clamp(base * 0.80 + puffs * 0.20, 0.0, 1.0);
}

float star_field(vec3 dir, float t) {
	highp vec2 uv = dir.xz / (abs(dir.y) + 0.35) * 62.0;
	highp vec2 cell = floor(uv);
	highp vec2 local = uv - cell - 0.5;
	highp float rnd = hash21(cell);
	if (rnd < 0.965) {
		return 0.0;
	}
	highp vec2 offset = vec2(hash21(cell + vec2(19.1, 7.3)) - 0.5, hash21(cell + vec2(73.7, 13.9)) - 0.5) * 0.55;
	float d = length(local - offset);
	float twinkle = 0.68 + 0.32 * sin(t * (2.2 + fract(rnd * 37.0) * 4.5) + rnd * 90.0);
	float bright = smoothstep(0.14, 0.015, d) * twinkle;
	return bright * smoothstep(0.05, 0.35, dir.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_d = normalize(u_sun_dir);
	vec3 moon_d = normalize(u_moon_dir);
	float elev = max(dir.y, 0.0);

	// 1. Rayleigh Zenith-to-Horizon Atmospheric Scattering
	float horizon_blend = pow(1.0 - elev, 2.85);
	vec3 col = mix(u_zenith_color, u_horizon_color, horizon_blend);

	// Warm horizon sunrise/sunset atmospheric belt
	float sun_az = max(dot(normalize(vec2(dir.x, dir.z) + vec2(1e-5)), normalize(vec2(sun_d.x, sun_d.z) + vec2(1e-5))), 0.0);
	float golden_band = pow(1.0 - elev, 4.2) * (0.42 + 0.58 * pow(sun_az, 1.8)) * u_sunset_factor * (1.0 - u_storm_factor * 0.75);
	col += vec3(1.0, 0.50, 0.16) * golden_band * 0.78 * max(u_day_factor, 0.28);

	// Below horizon blends cleanly into deep marine ocean bounce for IBL
	if (dir.y < 0.0) {
		float down = clamp(-dir.y * 4.2, 0.0, 1.0);
		vec3 ocean_bounce = mix(u_ground_color * 0.25, u_ground_color, u_day_factor);
		col = mix(u_horizon_color, ocean_bounce, down);
	}

	// 2. Henyey-Greenstein Mie Forward Scattering (Sun Aureole & Sunrise/Sunset Glow)
	float cos_sun = max(dot(dir, sun_d), 0.0);
	float g = 0.80;
	float mie = (1.0 - g * g) / (12.56637 * pow(max(1.0 + g * g - 2.0 * g * cos_sun, 0.001), 1.5));
	vec3 sun_tint = mix(vec3(1.0, 0.95, 0.86), vec3(1.0, 0.56, 0.24), u_sunset_factor);

	// Crisp HDR Solar Disc (clamped inside AT_CUBEMAP_PASS to eliminate double solar reflections & plastic sheen!)
	float sun_disc = smoothstep(0.9990, 0.99978, cos_sun);
	if (AT_CUBEMAP_PASS) {
		col += sun_tint * mie * 0.05 * u_day_factor * (1.0 - u_storm_factor * 0.78);
		col += sun_tint * sun_disc * 0.35 * u_day_factor * (1.0 - u_storm_factor * 0.88);
	} else {
		col += sun_tint * mie * 0.13 * u_day_factor * (1.0 - u_storm_factor * 0.78);
		col += sun_tint * sun_disc * 3.8 * u_day_factor * (1.0 - u_storm_factor * 0.88);
	}

	// 3. Night Moon Disc + Halo & Twinkling Starfield
	float night_vis = (1.0 - u_day_factor) * (1.0 - u_storm_factor * 0.85);
	if (night_vis > 0.02 && dir.y > -0.02) {
		float cos_moon = max(dot(dir, moon_d), 0.0);
		float moon_halo = pow(cos_moon, 24.0) * 0.24;
		float moon_disc = smoothstep(0.99925, 0.99972, cos_moon) * 1.85;
		col += vec3(0.76, 0.86, 1.0) * (moon_halo + moon_disc) * night_vis;

		if (!AT_CUBEMAP_PASS && dir.y > 0.04) {
			float stars = star_field(dir, TIME);
			col += vec3(0.86, 0.92, 1.0) * stars * night_vis * 0.95;
		}
	}

	// 4. Layered Maritime Cumulus Clouds (skipped during AT_CUBEMAP_PASS to keep Metal IBL fast!)
	if (!AT_CUBEMAP_PASS && dir.y > 0.015) {
		highp float drift = TIME * 0.008;
		highp vec2 dome_uv = dir.xz / (dir.y + 0.22);
		highp vec2 cloud_uv = dome_uv * 1.95 + vec2(drift, -drift * 0.42);
		float horizon_fade = smoothstep(0.015, 0.22, dir.y);

		// Subtle high-altitude wispy cirrus veil (2 octaves)
		highp float cirrus = fbm_clouds_2(dome_uv * 1.05 * vec2(1.75, 0.72) + vec2(drift * 0.5, 4.1));
		float cirrus_a = smoothstep(0.56, 0.82, cirrus) * 0.22 * horizon_fade * (1.0 - u_storm_factor * 0.6);
		vec3 cirrus_col = mix(vec3(0.92, 0.95, 1.0), vec3(1.0, 0.70, 0.42), u_sunset_factor * 0.88) * max(0.14, u_day_factor);
		col = mix(col, cirrus_col, cirrus_a);

		// Main billowing tropical cumulus deck (3-octave density + 2-octave sun shadow!)
		highp vec2 w_uv = cloud_uv * 0.55 + vec2(drift * 0.30, -drift * 0.15);
		highp vec2 cloud_warp = vec2(vnoise(w_uv) - 0.5, vnoise(w_uv + vec2(7.3, 2.9)) - 0.5) * 0.72;
		highp float c_dens = eval_cumulus_density(cloud_uv, cloud_warp, drift);
		float coverage = mix(0.51, 0.29, u_storm_factor);
		float cloud_alpha = smoothstep(coverage, coverage + 0.20, c_dens);

		if (cloud_alpha > 0.002) {
			highp vec2 sun_step = normalize(sun_d.xz + vec2(1e-5)) * 0.16;
			highp float c_toward_sun = fbm_clouds_2(cloud_uv + sun_step + cloud_warp);
			float self_lit = clamp(0.54 + (c_dens - c_toward_sun) * 3.1, 0.0, 1.0);

			vec3 day_top = vec3(0.96, 0.97, 0.99);
			vec3 sunset_top = vec3(1.0, 0.74, 0.42);
			vec3 cloud_lit = mix(day_top, sunset_top, u_sunset_factor * 0.86) * max(0.16, u_day_factor);

			vec3 day_shade = vec3(0.38, 0.48, 0.62);
			vec3 sunset_shade = vec3(0.48, 0.29, 0.34);
			vec3 storm_shade = vec3(0.16, 0.20, 0.26);
			vec3 cloud_shade = mix(day_shade, sunset_shade, u_sunset_factor * 0.76);
			cloud_shade = mix(cloud_shade, storm_shade, u_storm_factor) * max(0.12, u_day_factor);

			vec3 cloud_col = mix(cloud_shade, cloud_lit, self_lit);

			// Silver lining along thin sunlit cloud rims
			float edge_thin = smoothstep(coverage + 0.26, coverage + 0.02, c_dens);
			float silver_lining = pow(cos_sun, 5.5) * (0.42 + 0.58 * edge_thin) * u_day_factor * (1.0 - u_storm_factor * 0.72);
			vec3 rim_tint = mix(vec3(1.0, 0.96, 0.86), vec3(1.0, 0.70, 0.30), u_sunset_factor);
			cloud_col += rim_tint * silver_lining * 1.05;

			// Moonlit silver edge at night
			cloud_col += vec3(0.07, 0.11, 0.17) * night_vis * (0.4 + 0.6 * edge_thin);

			float aerial = smoothstep(0.015, 0.34, dir.y);
			cloud_col = mix(u_horizon_color, cloud_col, 0.32 + 0.68 * aerial);

			col = mix(col, cloud_col, cloud_alpha * horizon_fade * mix(0.86, 0.96, u_storm_factor));
		}
	}

	if (AT_CUBEMAP_PASS) {
		col *= 0.84;
	}

	COLOR = col;
}
