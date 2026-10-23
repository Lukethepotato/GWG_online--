shader_type canvas_item;

uniform sampler2D rotation_speed_curve;
uniform bool use_rotation_value_curve = false;
uniform sampler2D rotation_value_curve;
uniform float rotation_start : hint_range(0, 6.28) = 0;

uniform float max_rotation : hint_range(0.0, 3.14) = 1.57; // Max rotation angle in radians

uniform vec2 pivot = vec2(0.,0.);

uniform sampler2D x_move_speed_curve;
uniform bool use_x_move_value_curve;
uniform sampler2D x_move_value_curve;
uniform float x_move_amount : hint_range(0.0, 8.0) = 1.0;

uniform sampler2D y_move_speed_curve;
uniform bool use_y_move_value_curve;
uniform sampler2D y_move_value_curve;
uniform float y_move_amount : hint_range(0.0, 8.0) = 1.0;

uniform float animation_duration : hint_range(0.0, 10.0) = 1.0;

uniform vec2 max_scale = vec2(1.);
uniform sampler2D scale_x_value_curve;
uniform sampler2D scale_y_value_curve;

uniform sampler2D skew_curve;

uniform float lerp_percent: hint_range(0.0, 1.0) = 0.;

uniform vec2 camera_position = vec2(0.);

uniform int frame_count = 1;

// time the animation runs on. wizards_multimesh_man sets this every frame so its tweens know the exact time.
// left at -1 (nothing driving it) the shader just uses TIME
uniform float anim_time = -1.0;


const int CURVE_RESOLUTION = 256;

varying float time_scale;
varying float time_offset;
varying flat int manual_frame;

float compute_curve_sum(sampler2D curve_texture) {
	float sum = 0.0;
	for (int i = 0; i < CURVE_RESOLUTION; i++) {
		float t = float(i) / float(CURVE_RESOLUTION - 1);
		sum += texture(curve_texture, vec2(t, 0.0)).r;
	}
	return sum;
}

// this is kinda expensive running per vertex per frame,
// but can be precalculated if the curves don't need to change
float compute_curve_max(sampler2D curve_texture) {
    float max_value = 0.0;
    for (int i = 0; i < CURVE_RESOLUTION; i++) {
        float t = float(i) / float(CURVE_RESOLUTION - 1);
        float value = texture(curve_texture, vec2(t, 0.0)).r;
        max_value = max(max_value, value);
    }
    return max_value;
}

float get_curve_modifier(sampler2D curve_texture, float progress) {
	float modifier = texture(curve_texture, vec2(progress, 0.)).r;
	float curve_sum = compute_curve_sum(curve_texture);
	modifier /= max(curve_sum, .0001);
	modifier *= float(CURVE_RESOLUTION);
	return modifier;
}

float remap(float in_a, float in_b, float out_a, float out_b, float value) {
	return (value - in_a) / (in_b - in_a) * (out_b - out_a) + out_a;
}

// maps 0->.5 to a range and .5->1.0 to another range with no IFS
// value must be 0-1
float splitmap(float min_a, float max_a, float min_b, float max_b, float value) {
	float range_1 = mix(min_a, max_a, value * 2.0);
	float range_2 = remap(.5, 1., min_b, max_b, value);
	float blend_factor = step(0.5, value);
	return mix(range_1, range_2, blend_factor);
}

void vertex() {
	time_scale = INSTANCE_CUSTOM.r;
	time_offset = INSTANCE_CUSTOM.g;
	manual_frame = int(INSTANCE_CUSTOM.b);
	
	// pick the sprite sheet frame here, per vertex, so the whole quad shows exactly one frame
	// (passing manual_frame to fragment() through a varying came out scrambled across the quad)
	float now = anim_time >= 0.0 ? anim_time : TIME;
	float frame_progress = fract(now / (animation_duration / max(time_scale, .000001)) + time_offset);
	float frame = floor(frame_progress * float(frame_count));
	if (round(INSTANCE_CUSTOM.b) > 0.0) {
		frame = round(INSTANCE_CUSTOM.b) - 1.0; // custom data b = frame to hold on (1 = first frame)
	}
	UV = UV / vec2(float(frame_count), 1.) + vec2(frame / float(frame_count), 0.);
	//INSTANCE_ID
	int id = INSTANCE_ID;
	
	float time = now + time_offset;// (world_position.x + 10000000.0) * .1;// * .1 + abs(position_on_screen.x) * .03;// + time_offset// + float(INSTANCE_ID) * .1 + position.x * .2;
	float progress = fract(time / (animation_duration / max(time_scale,.000001)));

	// skew animation
	// Convert angles from degrees to radians
	// not using skew rn
	//float skew_angle = (texture(skew_curve, vec2(progress, 0.)).r - .5) * 2. * 89.;
    //float skew_x = tan(radians(skew_angle));
//
	////skew_x = acos(dot(normalize(vec2(VERTEX.xy)), sign(determinant(MODEL_MATRIX)) * ))
	//float skew_y = tan(radians(0.));
//
    //// Apply skew transformation
    vec2 pos = VERTEX.xy;
	vec2 pivot_offset = pivot * vec2(2.0, 2.0) - vec2(1.0, 1.0); // Map pivot from UV space (0-1) to model space (-1 to 1)
//
	//mat2 skew_matrix = mat2(
		//vec2(1.0, 0.),
		//vec2(skew_x, 1.0)
	//);
//
    //VERTEX.xy = skew_matrix * VERTEX.xy;

	// rotation animation
	float angle = 0.;
	if (use_rotation_value_curve) {
		float rotation_value_curve_sample = texture(rotation_value_curve, vec2(progress,0.0)).r;
		angle = mix(-max_rotation, max_rotation, rotation_value_curve_sample) + rotation_start;
	} else {
		float rotation_speed_curve_sample = get_curve_modifier(rotation_speed_curve, progress);
		angle = sin(progress * TAU) * rotation_speed_curve_sample * max_rotation + rotation_start;
	}
    // Pivot in model space
    //vec2 pivot_offset = pivot * vec2(2.0, 2.0) - vec2(1.0, 1.0); // Map pivot from UV space (0-1) to model space (-1 to 1)
    pos = VERTEX.xy - pivot_offset;

    // Compute rotation
    float cos_angle = cos(angle);
    float sin_angle = sin(angle);
    vec2 rotated_pos = vec2(
        cos_angle * pos.x - sin_angle * pos.y,
        sin_angle * pos.x + cos_angle * pos.y
    );

    // Apply rotated position back with pivot offset
    VERTEX.xy = rotated_pos + pivot_offset;


	//position animations
	float move_x_curve_sample = 0.;
	if (use_x_move_value_curve) {
		move_x_curve_sample = texture(x_move_value_curve, vec2(progress,0.)).r;
		move_x_curve_sample = mix(-x_move_amount, x_move_amount, move_x_curve_sample);
	} else {
		move_x_curve_sample = get_curve_modifier(x_move_speed_curve, progress);
	}

	float move_y_curve_sample = 0.;
	if (use_y_move_value_curve) {
		move_y_curve_sample = texture(y_move_value_curve, vec2(progress,0.)).r;
		move_y_curve_sample = mix(-y_move_amount, y_move_amount, move_y_curve_sample);
	} else {
		move_y_curve_sample = get_curve_modifier(y_move_speed_curve, progress);
	}

	VERTEX.x += sin(progress * TAU) * x_move_amount * move_x_curve_sample;
	VERTEX.y += sin(progress * TAU) * y_move_amount * move_y_curve_sample;


	// scale animation
	vec2 scale = vec2(1.);
	float scale_x_sample = texture(scale_x_value_curve, vec2(progress,0.)).r;
	scale.x = splitmap(0.,1.,1.,max_scale.x,scale_x_sample);

	float scale_y_sample = texture(scale_y_value_curve, vec2(progress,0.)).r;
	scale.y = splitmap(0.,1.,1.,max_scale.y,scale_y_sample);

	VERTEX *= scale;


}

void fragment() {
	// UV already points at the right frame (set in vertex)
	vec4 texture_color = texture(TEXTURE, UV);
	COLOR = texture_color * COLOR; // COLOR holds the per-instance color from set_instance_color
}

//void light() {
	// Called for every pixel for every light affecting the CanvasItem.
	// Uncomment to replace the default light processing function with this one.
//}
