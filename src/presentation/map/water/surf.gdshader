shader_type canvas_item;

uniform float reach = 0.16;
uniform float wash_speed = 1.0;
uniform float wash_length = 2.4;
uniform float fade = 0.35;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float phase = UV.x * wash_length + TIME * wash_speed;
	float wash = sin(phase) * 0.7 + sin(phase * 0.43 + TIME * wash_speed * 0.6) * 0.3;
	vec2 at = vec2(UV.x + 0.02 * sin(TIME * wash_speed * 0.5), clamp(UV.y + wash * reach, 0.0, 0.98));
	vec4 foam = texture(TEXTURE, at);
	foam.a *= 1.0 - fade * smoothstep(0.45, 1.0, UV.y) * (0.5 + 0.5 * wash);
	COLOR = foam * tint;
}
