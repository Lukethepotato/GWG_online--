shader_type canvas_item;

// Recolors only the grey parts of a node. Black, white and already colored pixels are left alone.
// Left side of the map = darkest grey, right side = lightest grey.
uniform sampler2D color_map : source_color, repeat_disable, hint_default_white;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// The greys that land on the left and right ends of the map. Defaults fit the GWG grey UI.
uniform float darkest_grey : hint_range(0.0, 1.0) = 0.2;
uniform float lightest_grey : hint_range(0.0, 1.0) = 0.7;
// Anything darker / lighter than these stays as is, so outlines and white text survive.
uniform float black_cutoff : hint_range(0.0, 1.0) = 0.05;
uniform float white_cutoff : hint_range(0.0, 1.0) = 0.95;
// How colorful a pixel can be and still count as grey.
uniform float grey_tolerance : hint_range(0.0, 1.0) = 0.05;

void fragment() {
	float high = max(COLOR.r, max(COLOR.g, COLOR.b));
	float low = min(COLOR.r, min(COLOR.g, COLOR.b));
	if (high - low <= grey_tolerance && low > black_cutoff && high < white_cutoff) {
		float shade = clamp((high - darkest_grey) / max(lightest_grey - darkest_grey, 0.001), 0.0, 1.0);
		COLOR.rgb = mix(COLOR.rgb, texture(color_map, vec2(shade, 0.5)).rgb, strength);
	}
}
