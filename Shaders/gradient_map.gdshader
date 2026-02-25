shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D lut : hint_default_white;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec4 original = texture(screen_texture, SCREEN_UV);
    
    if (original.a < 0.01) {
        COLOR = original;
    } else {
        float lum = dot(original.rgb, vec3(0.299, 0.587, 0.114));
        vec3 grade = texture(lut, vec2(lum, 0.5)).rgb;
        vec3 col = mix(original.rgb, original.rgb * grade * 2.0, strength);
        COLOR = vec4(col, original.a);
    }
}