shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

void fragment() {
	vec2 uv = UV;
	float t = time_sec;

	// Flowing cosmic aurora ribbons inside the canvas
	float wave1 = sin(uv.x * 7.5 + t * 1.4 + sin(uv.y * 4.0 - t * 0.8));
	float wave2 = cos(uv.x * 5.0 - t * 1.1 + cos(uv.y * 6.0 + t * 0.6));
	float ribbon = smoothstep(0.15, 0.95, 0.5 + 0.5 * wave1 * wave2);

	vec3 c_cyan = vec3(0.18, 0.88, 0.96);
	vec3 c_magenta = vec3(0.95, 0.28, 0.72);
	vec3 c_gold = vec3(1.0, 0.82, 0.32);

	float mix_t = 0.5 + 0.5 * sin(uv.x * 3.14 + t * 0.7);
	vec3 aurora = mix(c_cyan, c_magenta, mix_t);
	aurora = mix(aurora, c_gold, smoothstep(0.65, 1.0, ribbon) * 0.45);

	// Soft vertical fade so it blends gently over the painted sky
	float mask = smoothstep(0.0, 0.2, uv.y) * smoothstep(1.0, 0.35, uv.y);
	float alpha = ribbon * mask * 0.38 * intensity;

	COLOR = vec4(aurora, alpha);
}
