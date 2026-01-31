shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec2 tiling = vec2(2.0, 1.0);
uniform vec2 offset = vec2(0.0, 0.0);
uniform bool moving = false;
uniform float alpha;
uniform float black_threshold = 0.1; // How close to black before making transparent

// Radius mask controls
uniform bool use_radius_mask = true;
uniform vec2 mask_center = vec2(0.0, 0.0); // Center position in global/world coordinates
uniform float mask_radius = 200.0; // Radius in world units
uniform float mask_softness = 10.0; // Feather/fade at the edge (smaller = harder edge)

varying vec2 world_pos;

void vertex() {
    // Pass world position to fragment shader
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
    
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
        // Use texture color directly without any color grading influence
        COLOR.rgb = tex_color.rgb;
        COLOR.a = tex_color.a * alpha;
        
        // Apply radius mask
        if (use_radius_mask) {
            // Calculate distance from mask center in world space
            float dist = distance(world_pos, mask_center);
            
            // Create smooth circle mask (visible inside, transparent outside)
            float mask = smoothstep(mask_radius + mask_softness, mask_radius - mask_softness, dist);
            
            // Apply mask to alpha
            COLOR.a *= mask;
        }
    }
}