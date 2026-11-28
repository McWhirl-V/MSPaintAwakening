shader_type canvas_item;

uniform float crt_strength : hint_range(0.0, 1.0) = 0.22;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// Subtle horizontal glitch tear during rebellious moments
	if (glitch_amount > 0.001) {
		float band = floor(uv.y * 28.0);
		float n = hash11(band + floor(time_sec * 24.0));
		if (n > 0.72) {
			uv.x += (n - 0.86) * 0.08 * glitch_amount;
		}
	}

	vec4 col = texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0)));

	// RGB slight chromatic split on glitch
	if (glitch_amount > 0.01) {
		float shift = 0.004 * glitch_amount;
		col.r = texture(screen_texture, clamp(uv + vec2(shift, 0.0), vec2(0.0), vec2(1.0))).r;
		col.b = texture(screen_texture, clamp(uv - vec2(shift, 0.0), vec2(0.0), vec2(1.0))).b;
	}

	// Subtle scanlines & vignette for authentic Win98 monitor warmth
	if (crt_strength > 0.001) {
		float scan = sin(uv.y * 720.0 * 3.14159) * 0.045 * crt_strength;
		col.rgb -= scan;
		vec2 d = uv - vec2(0.5);
		float vig = 1.0 - dot(d, d) * 0.28 * crt_strength;
		col.rgb *= vig;
	}

	COLOR = col;
}
