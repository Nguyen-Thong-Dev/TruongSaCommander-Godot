shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// Live Truong Sa Scenic Coastal Window Backdrop Shader (Apple Metal iOS 60 FPS safe, highp math)
// Automatically synced every frame by InteriorManager -> InteriorVisualUtils.sync_atmosphere()
// Renders realistic sky gradient, drifting fBm clouds, sun/moon orb, shimmering South China Sea waves,
// distant island silhouette, and animated rain/storm streaks according to GameState.time_of_day & weather.

uniform highp float u_time = 0.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform float u_sunset_factor : hint_range(0.0, 1.0) = 0.25;
uniform float u_night_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_rain_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform vec3 u_horizon_color : source_color = vec3(0.56, 0.77, 0.91);
uniform vec3 u_zenith_color : source_color = vec3(0.10, 0.34, 0.70);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.90, 0.72);
uniform float u_view_variant = 0.0; // 0 = sea & distant islet, 1 = sunlit palms & sea, 2 = harbor horizon

highp float hash21(highp vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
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

highp float fbm(highp vec2 p) {
	highp float v = 0.0;
	highp float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * vnoise(p);
		p = p * 2.04 + vec2(11.3, 7.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	// UV.y = 0 at top of window, 1 at bottom of window -> flip so y_up = 1 top, 0 bottom
	highp float x = UV.x;
	highp float y = 1.0 - UV.y;
	highp float horizon_y = (u_view_variant > 0.5 && u_view_variant < 1.5) ? 0.42 : 0.38;

	// Sky gradient
	float sky_t = clamp((y - horizon_y) / max(1.0 - horizon_y, 0.01), 0.0, 1.0);
	vec3 sky_col = mix(u_horizon_color, u_zenith_color, pow(sky_t, 0.68));
	// Warm golden/coral sunset/sunrise band near horizon
	vec3 warm_band = vec3(1.0, 0.56, 0.24);
	sky_col = mix(sky_col, warm_band, u_sunset_factor * pow(1.0 - sky_t, 2.6) * 0.68);
	// Overcast storm/rain darkening
	vec3 storm_sky = vec3(0.24, 0.29, 0.34) * mix(0.25, 1.0, u_day_factor);
	sky_col = mix(sky_col, storm_sky, clamp(u_storm_factor * 0.78 + u_rain_factor * 0.38, 0.0, 0.85));

	// Sun or Moon orb in sky
	highp vec2 orb_pos = vec2(0.68 - u_sunset_factor * 0.14, mix(0.76, 0.50, u_sunset_factor));
	if (u_night_factor > 0.5) {
		orb_pos = vec2(0.34, 0.74);
	}
	float orb_d = length((vec2(x, y) - orb_pos) * vec2(1.45, 1.0));
	float orb_clear = clamp(1.0 - u_storm_factor * 0.85 - u_rain_factor * 0.45, 0.0, 1.0);
	if (u_night_factor < 0.55) {
		float sun_disc = smoothstep(0.085, 0.045, orb_d) * u_day_factor * orb_clear;
		float sun_halo = pow(clamp(1.0 - orb_d * 1.4, 0.0, 1.0), 3.2) * u_day_factor * orb_clear;
		sky_col += u_sun_color * (sun_disc * 1.35 + sun_halo * 0.42);
	} else {
		float moon_disc = smoothstep(0.055, 0.032, orb_d) * u_night_factor * orb_clear;
		float moon_halo = pow(clamp(1.0 - orb_d * 2.2, 0.0, 1.0), 3.0) * u_night_factor * orb_clear;
		sky_col += vec3(0.82, 0.90, 1.0) * (moon_disc * 1.1 + moon_halo * 0.25);
		// Twinkling tropical stars at night
		highp vec2 scell = floor(vec2(x * 48.0, y * 28.0));
		highp float s_rnd = hash21(scell);
		if (s_rnd > 0.965 && y > horizon_y + 0.06) {
			float tw = 0.55 + 0.45 * sin(u_time * 2.6 + s_rnd * 90.0);
			sky_col += vec3(0.92, 0.96, 1.0) * tw * u_night_factor * orb_clear * 0.75;
		}
	}

	// Drifting soft cumulus clouds
	if (y >= horizon_y) {
		highp vec2 c_uv = vec2(x * 3.2 + u_time * 0.014 + u_view_variant * 1.7, (y - horizon_y) * 5.2);
		highp float cl = fbm(c_uv);
		float cloud_cov = mix(0.46, 0.22, clamp(u_storm_factor * 0.7 + u_rain_factor * 0.35, 0.0, 1.0));
		float cloud_m = smoothstep(cloud_cov, cloud_cov + 0.32, cl) * smoothstep(0.0, 0.14, sky_t);
		vec3 cloud_lit = mix(vec3(0.98, 0.97, 0.95), vec3(1.0, 0.76, 0.54), u_sunset_factor);
		cloud_lit = mix(cloud_lit, vec3(0.18, 0.23, 0.32), u_night_factor);
		cloud_lit = mix(cloud_lit, vec3(0.32, 0.36, 0.41) * mix(0.3, 1.0, u_day_factor), u_storm_factor * 0.75);
		sky_col = mix(sky_col, cloud_lit, cloud_m * 0.78);
	}

	// Distant low Truong Sa reef islet silhouette on horizon (subtle depth cue)
	float islet_h = 0.0;
	if (u_view_variant < 0.5) {
		float ix = (x - 0.26) * 5.2;
		islet_h = exp(-ix * ix) * 0.032;
	} else if (u_view_variant > 1.5) {
		float ix = (x - 0.74) * 4.5;
		islet_h = exp(-ix * ix) * 0.040;
	}
	if (y >= horizon_y && y < horizon_y + islet_h) {
		vec3 islet_col = mix(vec3(0.16, 0.34, 0.28), u_horizon_color, 0.42);
		islet_col *= mix(0.22, 1.0, u_day_factor);
		sky_col = islet_col;
	}

	vec3 final_col = sky_col;

	// Shimmering South China Sea below horizon
	if (y < horizon_y) {
		float depth_t = clamp((horizon_y - y) / max(horizon_y, 0.01), 0.0, 1.0);
		vec3 sea_far = mix(vec3(0.05, 0.34, 0.56), u_horizon_color, 0.35);
		vec3 sea_near = vec3(0.04, 0.50, 0.62); // Turquoise coastal Truong Sa water!
		vec3 sea_col = mix(sea_far, sea_near, pow(depth_t, 0.75));
		sea_col = mix(sea_col, vec3(0.02, 0.06, 0.14), u_night_factor * 0.86);
		sea_col = mix(sea_col, vec3(0.12, 0.20, 0.26) * mix(0.28, 1.0, u_day_factor), u_storm_factor * 0.65);

		// Perspective animated ocean ripples & sparkling sunlight/moonlight path
		highp float persp = 1.0 / max(depth_t + 0.06, 0.06);
		highp float wave1 = sin(x * 18.0 * (0.4 + depth_t) + u_time * 1.8 + persp * 1.4);
		highp float wave2 = cos(x * 31.0 - u_time * 2.3 + persp * 2.2);
		float ripple = (wave1 * 0.5 + wave2 * 0.5) * 0.5 + 0.5;
		sea_col += vec3(0.06, 0.14, 0.18) * ripple * u_day_factor * (1.0 - u_storm_factor * 0.6);

		// Glittering sun/moon reflection column across ocean surface
		float refl_x = abs(x - orb_pos.x);
		float glitter = exp(-refl_x * refl_x * mix(46.0, 14.0, depth_t)) * (0.45 + 0.55 * ripple) * orb_clear;
		vec3 refl_tint = (u_night_factor > 0.5) ? vec3(0.70, 0.82, 0.98) : u_sun_color;
		sea_col += refl_tint * glitter * mix(0.32, 0.85, u_day_factor + u_sunset_factor * 0.4);

		// White coastal surf foam streak near bottom of window
		if (u_view_variant > 0.5 && u_view_variant < 1.5) {
			float surf = smoothstep(0.76, 0.95, depth_t) * (0.55 + 0.45 * sin(x * 14.0 + u_time * 1.4));
			sea_col = mix(sea_col, vec3(0.86, 0.92, 0.94) * mix(0.25, 1.0, u_day_factor), surf * 0.55);
		}
		final_col = mix(u_horizon_color * mix(0.25, 1.0, u_day_factor), sea_col, smoothstep(0.0, 0.08, depth_t));
	}

	// Animated rain / storm streaks sliding down window glass when raining!
	float rain_amt = clamp(u_rain_factor + u_storm_factor * 0.85, 0.0, 1.0);
	if (rain_amt > 0.05) {
		highp vec2 r_uv = vec2(x * 26.0 + y * 5.0, y * 7.0 + u_time * 4.2);
		highp float streak = smoothstep(0.82, 0.97, vnoise(r_uv));
		final_col = mix(final_col, vec3(0.72, 0.80, 0.88) * mix(0.25, 0.95, u_day_factor), streak * rain_amt * 0.42);
	}

	// Subtle interior window daylight luminosity so bright coastal sunshine reads warmly under ACES
	float bright_boost = mix(0.78, 1.24, u_day_factor * (1.0 - u_storm_factor * 0.45));
	ALBEDO = final_col * bright_boost;
}
