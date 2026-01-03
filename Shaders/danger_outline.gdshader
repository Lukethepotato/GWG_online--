shader_type canvas_item;

uniform float outline_width : hint_range(0.0, 20.0) = 3.0;
uniform vec4 outline_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform bool inline_mode = false;

void fragment() {
    vec4 col = texture(TEXTURE, UV);
    vec2 ps = TEXTURE_PIXEL_SIZE;
    
    // Check if we're on an edge by sampling neighbors
    float alpha_sum = 0.0;
    float sample_count = 0.0;
    
    // Sample 8 directions
    alpha_sum += texture(TEXTURE, UV + vec2(-ps.x, 0.0) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(ps.x, 0.0) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(0.0, -ps.y) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(0.0, ps.y) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(-ps.x, -ps.y) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(ps.x, -ps.y) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(-ps.x, ps.y) * outline_width).a;
    alpha_sum += texture(TEXTURE, UV + vec2(ps.x, ps.y) * outline_width).a;
    
    sample_count = 8.0;
    
    if (inline_mode) {
        // INLINE: Draw outline inside the shape, make interior transparent
        // If we're solid but neighbors are not all solid, draw outline
        if (col.a > 0.5 && alpha_sum < sample_count * 0.95) {
            COLOR = outline_color;
        } else if (col.a > 0.5) {
            // Interior of shape - make it transparent
            COLOR = vec4(0.0, 0.0, 0.0, 0.0);
        } else {
            // Already transparent
            COLOR = col;
        }
    } else {
        // OUTLINE: Draw outline outside the shape
        // If we're transparent but at least one neighbor is solid, draw outline
        if (col.a < 0.5 && alpha_sum > 0.1) {
            COLOR = outline_color;
        } else {
            COLOR = col;
        }
    }
}