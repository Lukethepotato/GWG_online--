shader_type canvas_item;

// Put this on a ColorRect. Everything between the dots is transparent.
uniform vec4 color_a : source_color = vec4(0.16, 0.60, 0.62, 1.0);
uniform vec4 color_b : source_color = vec4(0.78, 0.36, 0.66, 1.0);
// Sizes are in the node's own pixels.
uniform float spacing = 12.0;
uniform float dot_radius = 2.0;
uniform float softness = 1.0;
// How big the drifting color/brightness patches are, and how fast they move.
uniform float patch_size = 260.0;
uniform float drift_speed = 0.3;
// Brightness of the dimmest dots.
uniform float min_brightness : hint_range(0.0, 1.0) = 0.35;
// Slides the whole grid, in pixels per second. x = right, y = down.
uniform vec2 scroll = vec2(0.0);

// Dots fade out the further they are from the nearest of these points (node pixels).
uniform vec2 fade_points[16];
// How many of the points above are in use. 0 = no fading.
uniform int fade_point_count : hint_range(0, 16) = 0;
// Distance at which a dot is fully faded.
uniform float falloff_distance = 100.0;
// Opacity of fully faded dots.
uniform float falloff_opacity : hint_range(0.0, 1.0) = 0.0;

varying vec2 pos;

void vertex() {
	pos = VERTEX;
}

// smooth blobs, 0 to 1
float blobs(vec2 p, float t) {
	return 0.5 + 0.25 * (sin(p.x + t) + sin(p.y * 1.3 - t * 0.7 + sin(p.x * 0.6 + t * 0.4) * 1.5));
}

void fragment() {
	vec2 offset = floor(scroll * TIME); // whole pixels, so dots keep their shape while moving
	vec2 grid = (pos - offset) / max(spacing, 1.0);
	// sample color once per dot so each dot is one flat color
	vec2 cell = (floor(grid) + 0.5) * spacing + offset;
	float dist = length(fract(grid) - 0.5) * spacing;
	float shape = 1.0 - smoothstep(dot_radius - softness * 0.5, dot_radius + softness * 0.5 + 0.001, dist);

	vec2 p = cell / max(patch_size, 1.0) * TAU * 0.5;
	float t = TIME * drift_speed;
	vec4 dot_color = mix(color_a, color_b, smoothstep(0.25, 0.75, blobs(p, t)));
	float bright = mix(min_brightness, 1.0, blobs(p.yx * 1.4 + 4.0, t * 1.3));

	float fade = 1.0;
	if (fade_point_count > 0) {
		float nearest = 1e9;
		for (int i = 0; i < min(fade_point_count, 16); i++) {
			nearest = min(nearest, distance(cell, fade_points[i]));
		}
		fade = mix(1.0, falloff_opacity, smoothstep(0.0, max(falloff_distance, 0.001), nearest));
	}
	COLOR = vec4(dot_color.rgb, dot_color.a * shape * bright * fade) * COLOR;
}
