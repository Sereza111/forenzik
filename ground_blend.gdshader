shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D layer_a_albedo : source_color;
uniform sampler2D layer_b_albedo : source_color;

uniform vec2 layer_a_tiling = vec2(18.0, 18.0);
uniform vec2 layer_b_tiling = vec2(18.0, 18.0);

uniform float blend_scale = 0.12;
uniform float blend_bias = 0.0;
uniform float blend_contrast = 1.35;
uniform float layer_b_boost = 1.35;

uniform float mud_curve = 0.52;
uniform float mud_low = 0.35;
uniform float mud_high = 0.68;
// Максимум доли слоя B в mix (0.4 = всегда минимум ~60% «первый слой»).
uniform float mud_mix_max = 0.42;

uniform vec3 grass_tint = vec3(0.94, 1.04, 0.96);
uniform vec3 mud_tint = vec3(1.06, 0.88, 0.78);
uniform float mud_deepen = 0.28;

// 2 = mix, 0 = только A, 1 = только B, 3 = маска stain серым
uniform int debug_mode = 2;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
	vec2 uv_a = UV * layer_a_tiling;
	vec2 uv_b = UV * layer_b_tiling;

	float s = blend_scale;
	vec2 wp = NODE_POSITION_WORLD.xz;
	float n1 = noise2(wp * s);
	float n2 = noise2(wp * s * 2.71 + vec2(17.3, 9.1));
	float n = mix(n1, n2, 0.38);
	float m_raw = clamp((n + blend_bias - 0.5) * blend_contrast + 0.5, 0.0, 1.0);
	float stain = smoothstep(mud_low, mud_high, pow(m_raw, mud_curve));
	stain *= mud_mix_max;

	vec3 a = texture(layer_a_albedo, uv_a).rgb * grass_tint;
	vec3 b = texture(layer_b_albedo, uv_b).rgb * layer_b_boost * mud_tint;
	b = mix(b, b * vec3(0.62, 0.54, 0.48), mud_deepen);

	if (debug_mode == 0) {
		ALBEDO = a;
	} else if (debug_mode == 1) {
		ALBEDO = b;
	} else if (debug_mode == 3) {
		ALBEDO = vec3(stain / max(mud_mix_max, 0.001));
	} else {
		ALBEDO = mix(a, b, stain) * 1.06;
	}

	// Матовая база; чуть мягче только там, где уже есть грязь (без «воды»).
	float wet = stain / max(mud_mix_max, 0.001);
	ROUGHNESS = mix(0.9, 0.86, wet * 0.25);
	METALLIC = 0.0;
	SPECULAR = 0.14;
}
