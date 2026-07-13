// Burn-away dissolve for enemy corpses. The enemy script freezes the sprite on
// the death animation's last frame, then tweens `progress` 0 -> 1 over
// `dissolve_seconds` (read from this material, so the corpse lifetime and the
// visual effect can't drift apart) and frees the node when it completes.
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
// How long the full dissolve takes. Consumed by enemy.gd, not by the shader
// itself — it lives here so the effect's timing is tuned in one place.
uniform float dissolve_seconds : hint_range(0.05, 5.0) = 0.9;
uniform float edge_width : hint_range(0.01, 0.5) = 0.15;
uniform vec4 edge_color : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform float noise_scale = 60.0;

float hash_2d(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// Self-contained value noise so the material needs no NoiseTexture2D resource.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_2d(i), hash_2d(i + vec2(1.0, 0.0)), u.x),
		mix(hash_2d(i + vec2(0.0, 1.0)), hash_2d(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	// UV spans the frame's atlas region within the sheet, so each frame (and
	// each facing row) samples a different noise patch — free variation.
	float n = value_noise(UV * noise_scale);
	// Overshoot so at progress 1.0 even the glowing edge band has burned off.
	float cut = progress * (1.0 + edge_width);
	if (n < cut - edge_width) {
		discard;
	} else if (n < cut) {
		// Hotter the closer this pixel is to being eaten.
		float heat = (cut - n) / edge_width;
		COLOR.rgb = mix(COLOR.rgb, edge_color.rgb, edge_color.a * 0.6);
		COLOR.rgb += edge_color.rgb * heat;
	}
}
