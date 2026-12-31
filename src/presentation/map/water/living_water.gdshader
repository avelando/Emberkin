shader_type canvas_item;

uniform vec2 drift = vec2(10.0, 5.0);
uniform float sway = 5.0;
uniform vec2 sway_scale = vec2(0.028, 0.035);
uniform float sway_speed = 1.1;
uniform vec2 second_layer = vec2(131.0, 77.0);
uniform float second_speed = 0.6;
uniform vec4 crest : source_color = vec4(0.72, 0.9, 0.97, 1.0);
uniform float swell = 0.16;
uniform vec2 swell_scale = vec2(0.011, 0.023);
uniform float swell_speed = 0.8;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 bend = sway * vec2(sin(at.y * sway_scale.y + TIME * sway_speed), 0.5 * sin(at.x * sway_scale.x + TIME * sway_speed * 0.8));
	vec4 first = texture(TEXTURE, (at + bend + drift * TIME) * TEXTURE_PIXEL_SIZE);
	vec4 second = texture(TEXTURE, (at + second_layer - bend - drift * second_speed * TIME) * TEXTURE_PIXEL_SIZE);
	float change = 0.5 + 0.5 * sin(dot(at, swell_scale.yx) * 0.6 + TIME * swell_speed * 0.7);
	vec4 surface = mix(first, second, smoothstep(0.2, 0.8, change));
	float wave = sin(dot(at, swell_scale) - TIME * swell_speed) * sin(dot(at, vec2(-swell_scale.x, swell_scale.y) * 0.7) + TIME * swell_speed * 0.6);
	surface.rgb = mix(surface.rgb, crest.rgb, swell * smoothstep(0.25, 1.0, wave));
	COLOR = surface * tint;
}
