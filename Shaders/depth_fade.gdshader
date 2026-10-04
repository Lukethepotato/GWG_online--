shader_type canvas_item;

// 0 = normal, 1 = fully white
uniform float brightness : hint_range(0.0, 1.0) = 0.0;
// 1 = normal, 0 = grayscale
uniform float saturation : hint_range(0.0, 1.0) = 1.0;
// color blended in like distance fog
uniform vec4 tint_color : source_color = vec4(1.0, 0.45, 0.45, 1.0);
// 0 = no tint, 1 = solid tint_color
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float gray = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(gray), c.rgb, saturation);
	c.rgb = mix(c.rgb, vec3(1.0), brightness);
	c.rgb = mix(c.rgb, tint_color.rgb, tint_amount);
	COLOR = c;
}
