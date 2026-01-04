shader_type canvas_item;
render_mode unshaded;

uniform vec2 tiling = vec2(2.0, 1.0);
uniform vec2 offset = vec2(0.0, 0.0);
uniform bool moving = false;
uniform float alpha;
uniform float black_threshold = 0.1; // How close to black before making transparent

void vertex() {
    UV *= tiling;
    UV += offset;
    if (moving) {
        UV += offset * TIME;
    }
}

void fragment() {
    vec2 newUV = fract(UV);
    vec4 tex_color = texture(TEXTURE, newUV);
    
    // Check if pixel is black (or very close to black)
    float brightness = (tex_color.r + tex_color.g + tex_color.b) / 3.0;
    
    if (brightness < black_threshold) {
        // Make black pixels transparent
        COLOR = vec4(0.0, 0.0, 0.0, 0.0);
    } else {
        COLOR.rgb = tex_color.rgb;
        COLOR.a = tex_color.a * alpha;
    }
}