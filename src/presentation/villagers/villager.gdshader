shader_type canvas_item;

uniform sampler2D tints : filter_nearest, repeat_disable;
uniform int modes = 5;
uniform sampler2D luma_page : filter_linear_mipmap, repeat_disable;
uniform vec2 luma_ratio = vec2(1.0);
uniform vec2 frost_range = vec2(0.03, 0.09);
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
varying flat int mode;

void vertex() {
	int page = int(floor(UV.x + 0.00001));
	mode = page % modes;
	tint = COLOR * texelFetch(tints, ivec2(page / modes, 0), 0);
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
	vec2 uv = vec2(fract(UV.x), UV.y);
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	if (mode < 2) {
		vec4 texel = textureGrad(TEXTURE, uv, across, down);
		float neutral = float(mode) * (1.0 - smoothstep(frost_range.x, frost_range.y, texel.r - texel.b));
		COLOR = vec4(mix(texel.rgb, texel.rgb * tint.rgb, mode == 1 ? neutral : 1.0), texel.a * tint.a);
	} else {
		vec4 texel = textureGrad(luma_page, uv * luma_ratio, across * luma_ratio, down * luma_ratio);
		vec3 color = vec3(texel.r);
		float alpha = texel.a;
		if (mode > 2) {
			color = clamp(color + (1.0 - texel.r) * warmth, 0.0, 1.0);
		}
		if (mode == 4) {
			float depth = art.y - cap_height(art.x);
			color = mix(ink, color, smoothstep(cap_line - cap_softness, cap_line + cap_softness, depth));
			alpha *= smoothstep(-cap_softness, cap_softness, depth);
		}
		COLOR = vec4(color * tint.rgb, alpha * tint.a);
	}
}
