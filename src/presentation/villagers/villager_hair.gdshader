shader_type canvas_item;

uniform bool capped = false;
uniform vec3 warmth = vec3(0.145, -0.042, -0.048);
uniform vec3 ink = vec3(0.369, 0.231, 0.227);
uniform float units_per_pixel = 1.6;
uniform vec2 canvas_origin = vec2(-192.0, -480.0);
uniform vec2 cap_side = vec2(-192.0, -286.0);
uniform vec2 cap_shoulder = vec2(-150.0, -346.0);
uniform vec2 cap_crown = vec2(2.0, -350.0);
uniform float cap_line = 4.5;
uniform float cap_softness = 1.2;

varying vec4 tint;
varying vec2 art;

void vertex() {
	tint = COLOR;
	art = VERTEX * units_per_pixel + canvas_origin;
}

float cap_height(float x) {
	float mirrored = min(x, 2.0 * cap_crown.x - x);
	float a = cap_side.x - 2.0 * cap_shoulder.x + cap_crown.x;
	float b = 2.0 * (cap_shoulder.x - cap_side.x);
	float c = cap_side.x - max(mirrored, cap_side.x);
	float t = (-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a);
	float u = 1.0 - t;
	return u * u * cap_side.y + 2.0 * u * t * cap_shoulder.y + t * t * cap_crown.y;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float light = texel.r;
	vec3 color = clamp(vec3(light) + (1.0 - light) * warmth, 0.0, 1.0);
	float alpha = texel.a;
	if (capped) {
		float depth = art.y - cap_height(art.x);
		color = mix(ink, color, smoothstep(cap_line - cap_softness, cap_line + cap_softness, depth));
		alpha *= smoothstep(-cap_softness, cap_softness, depth);
	}
	COLOR = vec4(color * tint.rgb, alpha * tint.a);
}
