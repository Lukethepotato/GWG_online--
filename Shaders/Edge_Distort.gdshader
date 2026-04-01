shader_type canvas_item;

// ─── WARP SEED ────────────────────────────────────────────────────────────────
// This single value drives ALL randomness. Change it to get a completely
// different frozen distortion. No animation anywhere in this shader.
uniform float warp_seed          : hint_range(0.0, 999.0) = 0.0;

// ─── EDGE CUTOFF ─────────────────────────────────────────────────────────────
uniform float cut_softness       : hint_range(0.0, 0.1)   = 0.01;  // 0 = hard pixel cut, higher = soft fade
uniform float cut_top            : hint_range(0.0, 1.0)   = 0.0;
uniform float cut_bottom         : hint_range(0.0, 1.0)   = 0.0;
uniform float cut_left           : hint_range(0.0, 1.0)   = 0.0;
uniform float cut_right          : hint_range(0.0, 1.0)   = 0.0;

// ─── EDGE WIGGLE (FROZEN) ────────────────────────────────────────────────────
// Looks like a sine wave caught mid-motion. Seed controls the phase offset.
uniform float wiggle_frequency   : hint_range(0.0, 40.0)  = 8.0;   // Ripples along the edge
uniform float wiggle_min         : hint_range(0.0, 0.5)   = 0.01;  // Min wave displacement
uniform float wiggle_max         : hint_range(0.0, 0.5)   = 0.06;  // Max wave displacement

// ─── TORN / JAGGED EDGE ──────────────────────────────────────────────────────
uniform float tear_amount        : hint_range(0.0, 1.0)   = 0.3;
uniform float tear_frequency     : hint_range(0.0, 60.0)  = 20.0;
uniform float tear_min           : hint_range(0.0, 0.4)   = 0.0;
uniform float tear_max           : hint_range(0.0, 0.4)   = 0.08;

// ─── INTERIOR WARP ───────────────────────────────────────────────────────────
uniform float warp_strength      : hint_range(0.0, 0.3)   = 0.04;
uniform float warp_scale         : hint_range(0.5, 20.0)  = 4.0;
uniform float edge_influence     : hint_range(0.0, 1.0)   = 0.85;  // Push warp toward edges

// ─── COLOUR TINT ─────────────────────────────────────────────────────────────
uniform vec4  sprite_color       : source_color             = vec4(1.0, 1.0, 1.0, 1.0); // Tints the whole sprite
uniform vec4  edge_tint          : source_color             = vec4(1.0); // Extra tint near cut edges

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

float hash(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 19.19);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i),             hash(i + vec2(1, 0)), u.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * vnoise(p);
        p  = p * 2.1 + vec2(5.3, 1.7);
        a *= 0.5;
    }
    return v;
}

// Converts warp_seed into a unique 2D offset deep in noise space
vec2 seed_to_offset(float seed, float salt) {
    return vec2(
        fract(seed * 7.3519  + salt * 3.7) * 100.0,
        fract(seed * 11.9371 + salt * 6.1) * 100.0
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// Main
// ─────────────────────────────────────────────────────────────────────────────
void fragment() {
    vec2 uv = UV;

    // ── Seed-derived phase values (no TIME anywhere) ─────────────────────────
    // These turn the seed into several independent frozen "moments"
    float phase_wiggle = warp_seed * 0.39847;   // phase along the sine wave
    float phase_tear   = warp_seed * 0.10291;   // offset into tear noise
    float phase_amp    = fract(warp_seed * 0.05713); // frozen wiggle amplitude

    // ── WIGGLE – frozen sine snapshot ────────────────────────────────────────
    float wiggle_amp = mix(wiggle_min, wiggle_max, phase_amp);

    float w_top    = sin(uv.x * wiggle_frequency + phase_wiggle + 0.00) * wiggle_amp;
    float w_bottom = sin(uv.x * wiggle_frequency + phase_wiggle + 1.57) * wiggle_amp;
    float w_left   = sin(uv.y * wiggle_frequency + phase_wiggle + 3.14) * wiggle_amp;
    float w_right  = sin(uv.y * wiggle_frequency + phase_wiggle + 4.71) * wiggle_amp;

    // ── TEAR – frozen noise notches ──────────────────────────────────────────
    float tear_amp = mix(tear_min, tear_max, tear_amount);

    float t_top    = tear_amp * vnoise(vec2(uv.x * tear_frequency, phase_tear + 0.0));
    float t_bottom = tear_amp * vnoise(vec2(uv.x * tear_frequency, phase_tear + 7.3));
    float t_left   = tear_amp * vnoise(vec2(uv.y * tear_frequency, phase_tear + 14.6));
    float t_right  = tear_amp * vnoise(vec2(uv.y * tear_frequency, phase_tear + 21.9));

    // ── Combined edge boundaries ─────────────────────────────────────────────
    float eff_top    = cut_top    + w_top    + t_top;
    float eff_bottom = cut_bottom + w_bottom + t_bottom;
    float eff_left   = cut_left   + w_left   + t_left;
    float eff_right  = cut_right  + w_right  + t_right;

    // ── INTERIOR WARP – frozen, seed-unique ──────────────────────────────────
    float dist_edge   = min(min(uv.x, 1.0 - uv.x),
                            min(uv.y, 1.0 - uv.y));
    float edge_factor = 1.0 - smoothstep(0.0, 1.0 - edge_influence, dist_edge);

    vec2 warp_uv = uv * warp_scale;
    float warp_x = fbm(warp_uv + seed_to_offset(warp_seed, 0.0));
    float warp_y = fbm(warp_uv + seed_to_offset(warp_seed, 1.0));
    vec2  warp   = (vec2(warp_x, warp_y) - 0.5) * 2.0
                   * warp_strength * edge_factor;

    vec2 warped_uv = clamp(uv + warp, 0.0, 1.0);

    // ── Sample ───────────────────────────────────────────────────────────────
    vec4 col = texture(TEXTURE, warped_uv);

    // ── Alpha mask ───────────────────────────────────────────────────────────
    float alpha_top    = smoothstep(eff_top,    eff_top    + cut_softness, uv.y);
    float alpha_bottom = smoothstep(eff_bottom, eff_bottom + cut_softness, 1.0 - uv.y);
    float alpha_left   = smoothstep(eff_left,   eff_left   + cut_softness, uv.x);
    float alpha_right  = smoothstep(eff_right,  eff_right  + cut_softness, 1.0 - uv.x);

    float alpha_mask = alpha_top * alpha_bottom * alpha_left * alpha_right;

    // ── Edge tint ─────────────────────────────────────────────────────────────
    float tint_factor = 1.0 - alpha_mask;
    col.rgb = mix(col.rgb, edge_tint.rgb * col.rgb, tint_factor * edge_tint.a);

    COLOR = vec4(col.rgb * sprite_color.rgb, col.a * alpha_mask * sprite_color.a);
}
