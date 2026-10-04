shader_type canvas_item;

// Which way the image moves. (1,0) = right, (-1,0) = left, (0,1) = down, (0,-1) = up, (1,1) = diagonal
uniform vec2 direction = vec2(1.0, 0.0);
// Pixels per second
uniform float speed = 20.0;
// Size of one frame in the sprite sheet, so scrolling wraps inside the current frame
// instead of bleeding into the next one. Use the full texture size for a plain (non-sheet) texture.
uniform vec2 frame_size = vec2(480.0, 270.0);

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = UV * tex_size;
	vec2 cell = floor(px / frame_size) * frame_size;
	vec2 dir = length(direction) > 0.0 ? normalize(direction) : vec2(0.0);
	vec2 local = mod(px - cell - dir * speed * TIME, frame_size);
	COLOR = texture(TEXTURE, (cell + local) / tex_size);
}
