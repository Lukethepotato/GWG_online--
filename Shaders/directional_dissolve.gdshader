shader_type canvas_item;

// 0 = fully hidden, 1 = fully shown. Animate this one.
uniform float progress : hint_range(0.0, 1.0) = 1.0;
// Direction the paint travels: 0 = left to right, 90 = top to bottom, 180 = right to left.
uniform float angle_degrees : hint_range(-180.0, 180.0) = -4.0;
// How far the bristle streaks stick out past the edge. 0 = clean straight wipe.
uniform float raggedness : hint_range(0.0, 1.0) = 0.25;
// Streak size in texture pixels: x = length along the stroke, y = thickness.
uniform vec2 streak_size = vec2(300.0, 14.0);
// Wiggle that ripples along the stroke. Amount is in texture pixels, 0 = off.
uniform float wiggle_amount : hint_range(0.0, 40.0) = 10.0;
uniform float wiggle_speed = 5.0;
uniform float wiggle_length = 500.0;

float rand(vec2 n) {
	return fract(sin(dot(n, vec2(12.9898, 4.1414))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 ip = floor(p);
	vec2 u = fract(p);
	u = u * u * (3.0 - 2.0 * u);
	return mix(
		mix(rand(ip), rand(ip + vec2(1.0, 0.0)), u.x),
		mix(rand(ip + vec2(0.0, 1.0)), rand(ip + vec2(1.0, 1.0)), u.x), u.y);
}

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// work in pixels so the angle stays true on a wide banner
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = (UV - 0.5) * size;
	vec2 dir = vec2(cos(radians(angle_degrees)), sin(radians(angle_degrees)));

	float along = dot(p, dir);
	vec2 side = vec2(-dir.y, dir.x);
	// two mismatched waves so it doesn't look like a perfect sine
	float phase = along / max(wiggle_length, 0.001) * TAU - TIME * wiggle_speed;
	float wiggle = (sin(phase) + 0.5 * sin(phase * 1.7 + 2.0)) / 1.5 * wiggle_amount;
	float across = dot(p, side) + wiggle;
	float gradient = along / dot(abs(dir), size) + 0.5; // 0 to 1 across the whole texture

	float streaks = noise(vec2(along, across) / max(streak_size, vec2(0.001)));
	float threshold = (gradient + streaks * raggedness) / (1.0 + raggedness);
	COLOR = tint * texture(TEXTURE, UV + side * wiggle / size);
	COLOR.a *= progress >= 1.0 ? 1.0 : step(threshold, progress) * step(0.0001, progress);
}
