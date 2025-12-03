shader_type canvas_item;

// === APPEARANCE ===
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec3 base_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float color_intensity : hint_range(0.0, 2.0) = 0.4;
uniform float brightness : hint_range(0.0, 3.0) = 1.0;

// === LINE SETTINGS ===
group_uniforms Lines;
uniform float line_thickness : hint_range(0.001, 0.05) = 0.014;
uniform float line_smoothness : hint_range(0.001, 0.05) = 0.01;
uniform float line_distance_fade : hint_range(0.0, 2.0) = 0.5;

// === ANIMATION ===
group_uniforms Animation;
uniform float animation_speed : hint_range(0.0, 5.0) = 1.0;
uniform float point_movement_speed : hint_range(0.0, 3.0) = 1.0;
uniform float point_movement_amount : hint_range(0.0, 1.0) = 0.4;
uniform float color_cycle_speed : hint_range(0.0, 5.0) = 2.0;

// === SPARKLES ===
group_uniforms Sparkles;
uniform float sparkle_intensity : hint_range(0.0, 0.02) = 0.005;
uniform float sparkle_size : hint_range(0.5, 3.0) = 1.5;
uniform float sparkle_flicker_speed : hint_range(0.0, 20.0) = 12.23;

// === LAYERS ===
group_uniforms Layers;
uniform int layer_count : hint_range(1, 10) = 4;
uniform float layer_speed : hint_range(0.0, 0.5) = 0.05;
uniform float layer_size_min : hint_range(0.1, 20.0) = 0.1;
uniform float layer_size_max : hint_range(0.1, 20.0) = 15.0;
uniform float layer_size_multiplier : hint_range(0.1, 5.0) = 1.5;

// === GLOW ===
group_uniforms Glow;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.5;
uniform float glow_power : hint_range(1.0, 10.0) = 5.0;
uniform float glow_intensity : hint_range(0.0, 0.1) = 0.01;

float distLine(vec2 p, vec2 a, vec2 b) {
	vec2 ap = p - a;
    vec2 ab = b - a;
    float aDotB = clamp(dot(ap, ab) / dot(ab, ab), 0.0, 1.0);
    return length(ap - ab * aDotB);
}

float drawLine(vec2 uv, vec2 a, vec2 b) {
    float line = smoothstep(line_thickness, line_smoothness, distLine(uv, a, b));
    float dist = length(b-a);
    return line * (smoothstep(1.3, 0.8, dist) * line_distance_fade + smoothstep(0.04, 0.03, abs(dist - 0.75)));
}

float n21(vec2 i) {
    i += fract(i * vec2(223.64, 823.12));
    i += dot(i, i + 23.14);
    return fract(i.x * i.y);
}

vec2 n22(vec2 i) {
    float x = n21(i);
    return vec2(x, n21(i+x));
}

vec2 getPoint (vec2 id, vec2 offset) {
	return offset + sin(n22(id + offset) * TIME * point_movement_speed) * point_movement_amount;
}

float layer (vec2 uv) {
    float m = 0.0;
    float t = TIME * color_cycle_speed;
   
    vec2 gv = fract(uv) - 0.5;
    vec2 id = floor(uv) - 0.5;
    
    vec2 p[9];
    int i = 0;
    for (float y = -1.0; y <= 1.0; y++) {
        for (float x = -1.0; x <= 1.0; x++) {
        	p[i++] = getPoint(id, vec2(x,y));
        }
    }
    
    for (int i = 0; i < 9; i++) {
    	m += drawLine(gv, p[4], p[i]);
        float sparkle = 1.0 / pow(length(gv - p[i]), sparkle_size) * sparkle_intensity;
        m += sparkle * (sin(t + fract(p[i].x) * sparkle_flicker_speed) * 0.4 + 0.6);
    }
    
    m += drawLine(gv, p[1], p[3]);
    m += drawLine(gv, p[1], p[5]);
    m += drawLine(gv, p[7], p[3]);
    m += drawLine(gv, p[7], p[5]);
     
    return m;
}

void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	vec2 iResolution = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 uv = (FRAGCOORD.xy - 0.5 * iResolution.xy) / iResolution.y;
	
	// Color cycling with customizable base color
	vec3 c = sin(TIME * color_cycle_speed * vec3(.234, .324,.768)) * color_intensity + 0.6;
	c *= base_color;
	
	vec3 col = vec3(0);
    float fft = glow_intensity;
    c.x += (uv.x + 0.5);
    col += pow(-uv.y + glow_strength, glow_power) * fft * c;
	
	float m = 0.0;
    float x = sin(TIME * 0.1 * animation_speed);
    float y = cos(TIME * 0.2 * animation_speed);
	
	float layer_step = 1.0 / float(layer_count);
	for (float i = 0.0; i <= 1.0; i += layer_step) {
        float z = fract(i + TIME * layer_speed);
        float size = mix(layer_size_max, layer_size_min, z) * layer_size_multiplier;
        float fade = smoothstep(0.0, 1.0, z) * smoothstep(1.0, 0.9, z);
        m += layer((size * uv) + i * 10.0) * fade;
    }
	
	col += m * c * brightness;
	
	// Apply opacity
	COLOR = vec4(col, opacity);
}