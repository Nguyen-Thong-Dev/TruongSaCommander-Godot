shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// V10.0 Character Face Blink & Expression Shader (+0 DC, Apple Metal iOS 30/60 FPS safe)
// - Single 512x512 face texture (u_face_tex), highp UV precision, uniform-control-flow textureGrad.
// - Preserves pure skin corner [0.00..0.06] (guarded < 0.07) untouched for neck/ears/hands/back-of-head.
// - Preserves 100% Blender Vertex-AO via ALBEDO *= COLOR.rgb.
// - Exact default UV rects from assets/textures/characters/v10_face_uv_contract.json.

uniform sampler2D u_face_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float u_blink : hint_range(0.0, 1.0) = 0.0;
uniform int u_expr_mode = 0; // 0 = neutral, 1 = warm smile, 2 = stern/alert
uniform vec4 u_eye_l = vec4(0.295, 0.400, 0.435, 0.470);
uniform vec4 u_eye_r = vec4(0.565, 0.400, 0.705, 0.470);
uniform vec4 u_mouth = vec4(0.415, 0.620, 0.585, 0.686);

void fragment() {
	highp vec2 uv = UV;
	// Compute derivatives in uniform control flow for artifact-free Metal TBDR mip selection.
	highp vec2 uv_dx = dFdx(uv);
	highp vec2 uv_dy = dFdy(uv);

	// Fast pass-through for pure skin corner (neck, ears, hands, back of head).
	if (uv.x < 0.07 && uv.y < 0.07) {
		ALBEDO = textureGrad(u_face_tex, uv, uv_dx, uv_dy).rgb;
		ALBEDO *= COLOR.rgb;
		ROUGHNESS = 0.62;
		METALLIC = 0.0;
		SPECULAR = 0.32;
		BACKLIGHT = vec3(0.26, 0.16, 0.11);
	} else {
		highp vec2 sample_uv = uv;
		float cheek_blush_w = 0.0;

		// --- Expression UV Warps (u_expr_mode: 1 = warm smile, 2 = stern/alert) ---
		if (u_expr_mode == 1) {
			// Gentle parabolic lift at mouth corners (positive sample_uv.y shifts painted lip upward).
			highp vec2 mc = 0.5 * (u_mouth.xy + u_mouth.zw);
			highp vec2 mhalf = max(0.5 * (u_mouth.zw - u_mouth.xy), vec2(0.01));
			highp vec2 mn = (uv - mc) / (mhalf * vec2(1.18, 1.25));
			if (abs(mn.x) < 1.0 && abs(mn.y) < 1.0) {
				highp float env_x = clamp(1.0 - mn.x * mn.x, 0.0, 1.0);
				highp float env_y = clamp(1.0 - mn.y * mn.y, 0.0, 1.0);
				highp float corner_lift = (mn.x * mn.x) * env_x * env_y * env_y;
				sample_uv.y += corner_lift * 0.0125;
			}
			// Soft warm cheek blush glow at contract cheek centers (0.312, 0.555) & (0.688, 0.555).
			highp vec2 dl = (uv - vec2(0.312, 0.555)) / vec2(0.072, 0.048);
			highp vec2 dr = (uv - vec2(0.688, 0.555)) / vec2(0.072, 0.048);
			cheek_blush_w = clamp(exp(-dot(dl, dl)) + exp(-dot(dr, dr)), 0.0, 1.0);
		} else if (u_expr_mode == 2) {
			// Lower inner eyebrow corners within brow_band_v [0.352..0.396] (padded for smooth fade).
			if (uv.y >= 0.340 && uv.y <= 0.410) {
				highp float by = (uv.y - 0.375) / 0.035;
				highp float env_by = clamp(1.0 - by * by, 0.0, 1.0);
				env_by *= env_by;
				// Left brow [0.285..0.440]: inner corner toward u = 0.440.
				if (uv.x >= 0.280 && uv.x <= 0.455) {
					highp float bx_l = (uv.x - 0.280) / 0.175; // 0 outer -> 1 inner
					highp float inner_l = smoothstep(0.15, 0.85, bx_l) * smoothstep(1.0, 0.86, bx_l);
					sample_uv.y -= inner_l * env_by * 0.0110;
				}
				// Right brow [0.560..0.715]: inner corner toward u = 0.560.
				if (uv.x >= 0.545 && uv.x <= 0.720) {
					highp float bx_r = (0.720 - uv.x) / 0.175; // 0 outer -> 1 inner
					highp float inner_r = smoothstep(0.15, 0.85, bx_r) * smoothstep(1.0, 0.86, bx_r);
					sample_uv.y -= inner_r * env_by * 0.0110;
				}
			}
			// Subtle serious set to mouth corners.
			highp vec2 mc = 0.5 * (u_mouth.xy + u_mouth.zw);
			highp vec2 mhalf = max(0.5 * (u_mouth.zw - u_mouth.xy), vec2(0.01));
			highp vec2 mn = (uv - mc) / (mhalf * vec2(1.14, 1.20));
			if (abs(mn.x) < 1.0 && abs(mn.y) < 1.0) {
				highp float env_x = clamp(1.0 - mn.x * mn.x, 0.0, 1.0);
				highp float env_y = clamp(1.0 - mn.y * mn.y, 0.0, 1.0);
				sample_uv.y -= (mn.x * mn.x) * env_x * env_y * env_y * 0.0045;
			}
		}

		vec3 col = textureGrad(u_face_tex, sample_uv, uv_dx, uv_dy).rgb;

		// Apply warm cheek blush for smile expression.
		if (cheek_blush_w > 0.005) {
			vec3 blush_tint = col * vec3(1.05, 0.94, 0.92) + vec3(0.032, 0.003, 0.005);
			col = mix(col, blush_tint, cheek_blush_w * 0.34);
		}

		// --- Smooth Natural Blink (lowers upper eyelid + curved soft lash line) ---
		float blink = clamp(u_blink, 0.0, 1.0);
		float lid_cover = 0.0;
		if (blink > 0.01) {
			bool in_eye_l = (uv.x >= u_eye_l.x && uv.x <= u_eye_l.z && uv.y >= u_eye_l.y && uv.y <= u_eye_l.w);
			bool in_eye_r = (uv.x >= u_eye_r.x && uv.x <= u_eye_r.z && uv.y >= u_eye_r.y && uv.y <= u_eye_r.w);
			if (in_eye_l || in_eye_r) {
				highp vec4 rect = in_eye_l ? u_eye_l : u_eye_r;
				highp float ex = clamp((uv.x - rect.x) / max(rect.z - rect.x, 0.001), 0.0, 1.0);
				highp float ey = clamp((uv.y - rect.y) / max(rect.w - rect.y, 0.001), 0.0, 1.0);
				highp float hx = ex * 2.0 - 1.0; // -1..+1 across eye width
				highp float hx2 = hx * hx;

				// Almond upper lid sweeps smoothly downward from top arch to closed resting lash curve.
				highp float open_top_ey = 0.06 + 0.40 * hx2;
				highp float closed_ey = 0.82 - 0.30 * hx2;
				highp float lid_edge = mix(open_top_ey, closed_ey, blink);

				highp float horiz_env = smoothstep(1.0, 0.72, abs(hx));
				highp float top_fade = smoothstep(0.0, 0.14, ey);
				highp float cover_raw = (1.0 - smoothstep(lid_edge - 0.06, lid_edge + 0.04, ey)) * horiz_env * top_fade;
				lid_cover = clamp(cover_raw * smoothstep(0.01, 0.12, blink), 0.0, 1.0);

				// Soft thin curved lash line tracking the descending lid edge.
				highp float lash_dist = abs(ey - lid_edge);
				highp float lash_w = (1.0 - smoothstep(0.015, 0.085, lash_dist)) * horiz_env * smoothstep(0.08, 0.36, blink);
				if (lid_cover > 0.002 || lash_w > 0.002) {
					// Sample natural upper-eyelid skin right above the eye rect for seamless tone matching.
					highp vec2 lid_uv = vec2(uv.x, max(0.09, rect.y - 0.008));
					vec3 lid_skin_raw = textureGrad(u_face_tex, lid_uv, uv_dx, uv_dy).rgb;
					if (lid_cover > 0.002) {
						// Subtle natural eyelid crease shading slightly above the lash edge.
						highp float crease = exp(-pow((ey - (lid_edge - 0.20)) / 0.11, 2.0)) * horiz_env;
						vec3 lid_skin = lid_skin_raw * (1.0 - crease * 0.08 * blink);
						col = mix(col, lid_skin, lid_cover);
					}
					if (lash_w > 0.002) {
						vec3 lash_col = lid_skin_raw * vec3(0.20, 0.15, 0.13);
						col = mix(col, lash_col, lash_w * 0.82);
					}
				}
			}
		}

		// --- Lively Eye Specular Catchlight when eyes are open (u_blink < 0.3) ---
		float rough = 0.62;
		float spec = 0.32;
		if (blink < 0.30) {
			highp vec2 eye_cl = 0.5 * (u_eye_l.xy + u_eye_l.zw);
			highp vec2 eye_cr = 0.5 * (u_eye_r.xy + u_eye_r.zw);
			highp vec2 d_il = (uv - eye_cl) / vec2(0.028, 0.025);
			highp vec2 d_ir = (uv - eye_cr) / vec2(0.028, 0.025);
			float iris_l = 1.0 - smoothstep(0.70, 1.05, length(d_il));
			float iris_r = 1.0 - smoothstep(0.70, 1.05, length(d_ir));
			float open_eye_w = max(iris_l, iris_r) * (1.0 - lid_cover) * smoothstep(0.30, 0.04, blink);
			rough = mix(0.62, 0.18, open_eye_w);
			spec = mix(0.32, 0.62, open_eye_w);
		}

		// Multiply by COLOR.rgb to preserve 100% Blender Vertex-AO!
		ALBEDO = col;
		ALBEDO *= COLOR.rgb;
		ROUGHNESS = rough;
		METALLIC = 0.0;
		SPECULAR = spec;
		BACKLIGHT = vec3(0.26, 0.16, 0.11);
	}
}
