shader_type sky;

// Physical Rayleigh / Mie Maritime Sky for Truong Sa: Chi Huy Truong
// Runs natively inside Godot 4 WorldEnvironment Sky for fast Metal 60 FPS IBL + visuals.

uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_moon_dir = vec3(-0.85, -0.28, 0.44);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_sunset_factor : hint_range(0.0, 1.0) = 0.35;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_time = 0.0;

uniform vec3 u_horizon_color : source_color = vec3(0.56, 0.77, 0.91);
uniform vec3 u_zenith_color : source_color = vec3(0.085, 0.31, 0.68);
uniform vec3 u_ground_color : source_color = vec3(0.025, 0.115, 0.22);

float hash21(highp vec2 p) {
	highp vec2 q = fract(p * vec2(0.1031, 0.1030));
	q += dot(q, q.yx + 33.33);
	return fract((q.x + q.y) * q.x);
}

// Infinitely smooth C-infinity domain-warped cloud FBM (zero grid boundaries even in FP16 Mobile/Metal!)
float fbm_clouds(highp vec2 p) {
	highp vec2 q = p;
	// Gentle organic domain warp
	q += 0.45 * vec2(sin(p.y * 1.3 + 0.7), cos(p.x * 1.1 - 0.5));
	float v = 0.0;
	float amp = 0.52;
	float norm = 0.0;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		float wave = 0.5 + 0.25 * sin(q.x) * cos(q.y) + 0.25 * sin(q.x * 0.71 - q.y * 0.83 + float(i) * 1.9);
		v += amp * wave;
		norm += amp;
		q = rot * (q * 1.92) + vec2(1.73, -1.27);
		amp *= 0.52;
	}
	return v / norm;
}

float star_field(vec3 dir, float t) {
	highp vec2 uv = dir.xz / (abs(dir.y) + 0.35) * 62.0;
	highp vec2 cell = floor(uv);
	vec2 local = fract(uv) - 0.5;
	float rnd = hash21(cell);
	if (rnd < 0.965) {
		return 0.0;
	}
	vec2 offset = vec2(hash21(cell + vec2(19.1, 7.3)) - 0.5, hash21(cell + vec2(73.7, 13.9)) - 0.5) * 0.55;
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
	float horizon_blend = pow(1.0 - elev, 3.1);
	vec3 col = mix(u_zenith_color, u_horizon_color, horizon_blend);

	// Below horizon blends cleanly into deep marine ocean bounce for IBL
	if (dir.y < 0.0) {
		float down = clamp(-dir.y * 4.0, 0.0, 1.0);
		vec3 ocean_bounce = mix(u_ground_color * 0.25, u_ground_color, u_day_factor);
		col = mix(u_horizon_color, ocean_bounce, down);
	}

	// 2. Henyey-Greenstein Mie Forward Scattering (Sun Aureole & Sunrise/Sunset Glow)
	float cos_sun = max(dot(dir, sun_d), 0.0);
	float g = 0.78;
	float mie = (1.0 - g * g) / (12.56637 * pow(max(1.0 + g * g - 2.0 * g * cos_sun, 0.001), 1.5));
	vec3 sun_tint = mix(vec3(1.0, 0.94, 0.84), vec3(1.0, 0.54, 0.24), u_sunset_factor);
	col += sun_tint * mie * 0.14 * u_day_factor * (1.0 - u_storm_factor * 0.75);

	// Crisp HDR Solar Disc
	float sun_disc = smoothstep(0.9990, 0.99975, cos_sun);
	col += sun_tint * sun_disc * 3.4 * u_day_factor * (1.0 - u_storm_factor * 0.88);

	// 3. Night Moon Disc + Halo & Twinkling Starfield
	float night_vis = (1.0 - u_day_factor) * (1.0 - u_storm_factor * 0.85);
	if (night_vis > 0.02 && dir.y > -0.02) {
		float cos_moon = max(dot(dir, moon_d), 0.0);
		float moon_halo = pow(cos_moon, 24.0) * 0.22;
		float moon_disc = smoothstep(0.99925, 0.99972, cos_moon) * 1.65;
		col += vec3(0.76, 0.86, 1.0) * (moon_halo + moon_disc) * night_vis;

		if (!AT_CUBEMAP_PASS && dir.y > 0.04) {
			float stars = star_field(dir, u_time);
			col += vec3(0.86, 0.92, 1.0) * stars * night_vis * 0.95;
		}
	}

	// 4. Stratified Maritime Cumulus Clouds (projected onto upper dome)
	if (dir.y > 0.02) {
		highp vec2 cloud_uv = dir.xz / (dir.y + 0.24) * 1.65 + vec2(u_time * 0.012, -u_time * 0.006);
		float c_mask = fbm_clouds(cloud_uv);
		float coverage = mix(0.56, 0.34, u_storm_factor);
		float cloud_alpha = smoothstep(coverage, coverage + 0.24, c_mask);
		float horizon_fade = smoothstep(0.02, 0.24, dir.y);

		vec3 cloud_lit = mix(vec3(0.94, 0.96, 1.0), vec3(1.0, 0.76, 0.54), u_sunset_factor * 0.72)
			* max(0.14, u_day_factor);
		vec3 cloud_shade = mix(vec3(0.32, 0.43, 0.56), vec3(0.14, 0.19, 0.25), u_storm_factor)
			* max(0.10, u_day_factor);
		float rim = clamp(pow(cos_sun, 4.0) * 0.60 + (1.0 - c_mask) * 0.45, 0.0, 1.0);
		vec3 cloud_col = mix(cloud_shade, cloud_lit, rim);

		// Subtle moonlit silver cloud edge at night
		cloud_col += vec3(0.06, 0.09, 0.15) * night_vis * (1.0 - c_mask * 0.5);
		col = mix(col, cloud_col, cloud_alpha * horizon_fade * mix(0.72, 0.94, u_storm_factor));
	}

	COLOR = col;
}
