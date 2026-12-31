shader_type canvas_item;

uniform float tint_from = 0.03;
uniform float tint_until = 0.09;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float neutral = 1.0 - smoothstep(tint_from, tint_until, texel.r - texel.b);
	COLOR = vec4(mix(texel.rgb, texel.rgb * tint.rgb, neutral), texel.a * tint.a);
}
