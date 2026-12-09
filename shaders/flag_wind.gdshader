shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// High-precision GPU cloth wave shader for Vietnamese National Flags (Apple Metal 60 FPS).
// Hoist edge (UV.x == 0.0) stays strictly anchored to flagpole; displacement ramps smoothly
// via pow(UV.x, 1.35) toward the fly edge (UV.x == 1.0) with analytical wave normal folds.

uniform sampler2D u_flag_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float u_wind_strength : hint_range(0.0, 3.0) = 0.65;
uniform vec2 u_wind_dir = vec2(-0.7071, 0.7071);
uniform float u_flag_phase = 0.0;

varying highp float v_fold_shade;

void vertex() {
	highp float u = clamp(UV.x, 0.0, 1.0);
	highp float v = clamp(UV.y, 0.0, 1.0);

	// UV2 carries (flag_width, flag_height) from WorldBuilderUtils.add_vietnam_flag so both
	// 4.5m monument flags and 0.39m UAZ-469 fender pennants wave with natural scale proportions.
	highp float flag_w = (UV2.x > 0.001) ? UV2.x : 3.0;
	highp float flag_h = (UV2.y > 0.001) ? UV2.y : 2.0;

	highp float wind = clamp(u_wind_strength, 0.0, 3.0);
	highp float env = pow(u, 1.35);
	highp float denv_du = 1.35 * pow(max(u, 0.0001), 0.35);

	// Deterministic world-space phase per flagpole so multiple flags never flutter identically
	highp vec3 world_origin = MODEL_MATRIX[3].xyz;
	highp float inst_phase = world_origin.x * 0.173 + world_origin.z * 0.131 + world_origin.y * 0.07;

	highp float t = u_flag_phase + inst_phase;

	// Multi-harmonic traveling ripples along hoist->fly (u) with lively storm gust snap
	highp float p1 = u * 8.2 - t + v * 1.45;
	highp float p2 = u * 15.6 - t * 1.65 - v * 2.25 + 1.15;
	highp float p3 = u * 24.5 - t * 2.35 + v * 3.10 + 2.40;
	highp float storm_snap = max(0.0, wind - 0.85) * 0.24 * sin(u * 31.0 - t * 2.95 + v * 2.0);

	highp float wave = sin(p1) + 0.44 * sin(p2) + 0.20 * sin(p3) + storm_snap;
	highp float dw_du = 8.2 * cos(p1) + (0.44 * 15.6) * cos(p2) + (0.20 * 24.5) * cos(p3);
	highp float dw_dv = 1.45 * cos(p1) - (0.44 * 2.25) * cos(p2) + (0.20 * 3.10) * cos(p3);

	highp float amp = flag_w * (0.008 + wind * 0.062);
	highp float dz = env * wave * amp;

	// Subtle vertical billow + gentle calm-wind gravity droop (droops softly at B0, lifts taut in storm gale!)
	highp float calm_droop = -flag_h * 0.28 * clamp(1.0 - wind * 2.2, 0.0, 1.0) * env;
	highp float gale_lift = flag_h * 0.025 * clamp(wind - 1.0, 0.0, 1.5) * env;
	highp float y_billow = flag_h * (0.020 + wind * 0.022) * env * sin(u * 6.4 - t * 0.96 + v * 2.6);
	highp float dy = calm_droop + gale_lift + y_billow;

	// Gentle cloth foreshortening along hoist->fly so fabric ripples without stretching length
	highp float dx = -flag_w * (0.015 + wind * 0.014) * env * clamp(0.35 + 0.45 * wave * wave, 0.0, 1.35);

	// Analytical cloth normal in unrotated cloth frame (hoist->fly along +X, ripple along +Z)
	highp float dz_dx = ((denv_du * wave + env * dw_du) * amp) / flag_w;
	// UV.y increases downward (0 = top, 1 = bottom), so dv/dy = -1.0 / flag_h
	highp float dz_dy = -(env * dw_dv * amp) / flag_h;
	highp vec3 n_cloth = normalize(vec3(-dz_dx, -dz_dy, 1.0));

	// Orient horizontal flags around their exact hoist edge (hoist_x = VERTEX.x - u * flag_w) along world u_wind_dir.
	// Vertical hanging pennants (flag_h > flag_w on fixed crossbars) keep crossbar orientation with downwind billow bias.
	highp vec2 w_world = (dot(u_wind_dir, u_wind_dir) > 1e-4) ? normalize(u_wind_dir) : vec2(-0.7071, 0.7071);
	highp vec2 w_local_raw = vec2(
		dot(MODEL_MATRIX[0].xz, w_world),
		dot(MODEL_MATRIX[2].xz, w_world)
	);
	highp vec2 w_local = (dot(w_local_raw, w_local_raw) > 1e-4) ? normalize(w_local_raw) : vec2(1.0, 0.0);

	if (flag_w >= flag_h) {
		highp float hoist_x = VERTEX.x - u * flag_w;
		highp vec2 w_perp = vec2(-w_local.y, w_local.x);
		highp float cloth_x = u * flag_w + dx;
		highp vec2 rot_xz = w_local * cloth_x + w_perp * dz;
		VERTEX.x = hoist_x + rot_xz.x;
		VERTEX.y += dy;
		VERTEX.z = rot_xz.y;
		highp vec2 rot_n_xz = w_local * n_cloth.x + w_perp * n_cloth.z;
		NORMAL = normalize(vec3(rot_n_xz.x, n_cloth.y, rot_n_xz.y));
	} else {
		highp float cross_lean = w_local.y * flag_w * (0.08 + wind * 0.14) * env;
		VERTEX.x += dx;
		VERTEX.y += dy;
		VERTEX.z += dz + cross_lean;
		NORMAL = n_cloth;
	}

	// Subtle crease ambient occlusion hint for deep fabric troughs
	v_fold_shade = clamp(1.0 - abs(dz_dx) * 0.16, 0.84, 1.0);
}

void fragment() {
	vec3 tex_col = texture(u_flag_tex, UV).rgb;
	ALBEDO = tex_col * (0.93 * v_fold_shade);
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	SPECULAR = 0.24;
	BACKLIGHT = tex_col * 0.22;
}
