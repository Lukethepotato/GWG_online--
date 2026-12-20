shader_type canvas_item;

// Color in the 9-slice texture that gets replaced (like a greenscreen)
uniform vec4 key_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
// How close a pixel has to be to key_color to count (0 = exact match only)
uniform float tolerance : hint_range(0.0, 1.0) = 0.1;

// Image that shows through the keyed area
uniform sampler2D fill_texture : source_color, repeat_enable, filter_nearest;
// Scroll direction (gets normalized, so (1,1) is a clean diagonal)
uniform vec2 direction = vec2(1.0, 0.0);
// Scroll speed in pixels per second
uniform float speed = 20.0;
// 1 = image drawn at its native pixel size, 2 = twice as big, etc.
uniform float pattern_scale = 1.0;

varying vec2 local_pos;
varying vec4 modulate;

void vertex() {
	// Local pixel position, so the pattern tiles evenly no matter how the 9-slice stretches
	local_pos = VERTEX;
	modulate = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);

	vec2 tex_size = max(vec2(textureSize(fill_texture, 0)), vec2(1.0));
	vec2 dir = length(direction) > 0.0 ? normalize(direction) : vec2(0.0);
	vec2 pattern_uv = (local_pos / pattern_scale - dir * speed * TIME) / tex_size;
	vec4 fill = texture(fill_texture, pattern_uv);

	float is_key = step(distance(base.rgb, key_color.rgb), tolerance);
	vec4 result = mix(base, vec4(fill.rgb, fill.a * base.a), is_key);

	COLOR = result * modulate;
}
