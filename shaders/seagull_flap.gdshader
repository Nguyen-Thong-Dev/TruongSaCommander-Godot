shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lightweight GPU Seagull Wing-Flapping Shader (Apple Metal iOS 60 FPS)
// Smoothly articulates sculpted seagull ArrayMesh wings via highp math:
//   - Body core (|x| < 0.08) stays rock-steady
//   - Inner wing lifts/drops cleanly, outer wingtip lags slightly in phase for organic flight
//   - Alternates naturally between active wingbeats and coastal soaring glides per instance

uniform highp float u_time = 0.0;
uniform float u_flap_speed : hint_range(1.0, 12.0) = 5.2;
uniform float u_flap_amp : hint_range(0.05, 0.8) = 0.34;
uniform float u_roughness : hint_range(0.1, 1.0) = 0.62;

varying vec4 v_vert_color;

void vertex() {
	v_vert_color = COLOR;

	highp vec3 inst_origin = MODEL_MATRIX[3].xyz;
	highp float inst_phase = inst_origin.x * 0.27 + inst_origin.z * 0.31 + inst_origin.y * 0.43;

	float ax = abs(VERTEX.x);
	if (ax > 0.08) {
		// Span factor [0..1] from shoulder hinge (|x|=0.08) out to wingtip (|x|~=0.78)
		float span_t = clamp((ax - 0.08) / 0.72, 0.0, 1.0);
		// Slight speed variety + natural soaring/gliding cadence per bird
		highp float bird_speed = u_flap_speed * (0.90 + 0.20 * fract(sin(inst_phase * 12.9898) * 43758.5453));
		float glide_env = mix(0.28, 1.0, smoothstep(-0.35, 0.45, sin(u_time * 0.58 + inst_phase * 1.9)));

		// Outer wingtip lags smoothly behind inner wing for fluid wave-like avian wingbeat
		highp float phase = u_time * bird_speed + inst_phase * 6.28318 - span_t * 1.05;
		float flap = sin(phase) * glide_env;

		float lift = flap * u_flap_amp * pow(span_t, 1.32);
		VERTEX.y += lift;
		// Subtle span foreshortening during extreme up/down stroke so wing length stays realistic
		VERTEX.x -= sign(VERTEX.x) * abs(flap) * 0.055 * span_t * span_t;
		// Slight forward/back wingtip feather sweep on downstroke
		VERTEX.z += cos(phase) * 0.035 * glide_env * span_t * span_t;
	}
}

void fragment() {
	ALBEDO = v_vert_color.rgb;
	ROUGHNESS = u_roughness;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
