shader_type canvas_item;

uniform float vignette_intensity = 0.4;
uniform float vignette_opacity : hint_range(0.0, 1.0) = 0.5;
uniform vec4 vignette_rgb : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

float vignette(vec2 uv){
	uv *= 1.0 - uv.xy;
	float vignette_value = uv.x * uv.y * 15.0;
	return pow(vignette_value, vignette_intensity * vignette_opacity);
}

void fragment(){
	// Sample the screen texture - THIS IS THE GAME BACKGROUND
	vec4 screen_color = texture(SCREEN_TEXTURE, SCREEN_UV);
	
	// Calculate vignette falloff (1.0 = center, 0.0 = edges)
	float vig = vignette(UV);
	
	// Invert so edges are 1.0 and center is 0.0
	float vignette_amount = 1.0 - vig;
	
	// Mix screen color with vignette color at the edges
	// Screen texture is preserved, just tinted at edges
	vec3 final_color = mix(screen_color.rgb, vignette_rgb.rgb, vignette_amount * vignette_opacity);
	
	// Output final color with screen texture fully visible
	COLOR = vec4(final_color, 1.0);
}