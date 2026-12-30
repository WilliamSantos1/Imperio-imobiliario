shader_type canvas_item;
render_mode unshaded;

// Aura independente: expande a silhueta alfa do sprite (halo) com cor, intensidade, tamanho
// e estilo configuráveis. Desenhada atrás das camadas de sprite/paleta/textura.
uniform vec4 aura_color : source_color = vec4(1.0, 0.62, 0.22, 1.0);
uniform float aura_intensity : hint_range(0.0, 3.0) = 1.0;
uniform float aura_size : hint_range(0.0, 64.0) = 14.0;
uniform int aura_style = 0; // 0 pulsante, 1 chama, 2 elétrica, 3 mágica, 4 sombria
uniform float aura_time_scale = 1.0;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	if (aura_size <= 0.5) {
		COLOR = vec4(0.0);
	} else {
		float own_alpha = texture(TEXTURE, UV).a;
		vec2 radius_px = TEXTURE_PIXEL_SIZE * aura_size;
		float glow = 0.0;
		for (int i = 0; i < 12; i++) {
			float angle = (float(i) / 12.0) * 6.2831853;
			vec2 dir = vec2(cos(angle), sin(angle));
			glow = max(glow, texture(TEXTURE, UV + dir * radius_px * 0.6).a * 0.85);
			glow = max(glow, texture(TEXTURE, UV + dir * radius_px).a);
		}
		float shaped = smoothstep(0.05, 0.65, glow) * (1.0 - smoothstep(0.65, 1.0, own_alpha));
		float t = TIME * aura_time_scale;
		float anim = 1.0;
		vec3 col = aura_color.rgb;
		if (aura_style == 0) {
			anim = 0.75 + 0.25 * sin(t * 3.0);
		} else if (aura_style == 1) {
			float flicker = 0.5 + 0.5 * sin(t * 7.0 + UV.x * 25.0);
			anim = 0.65 + 0.35 * flicker;
			col = mix(col, vec3(1.0, 0.85, 0.35), 0.25 * flicker);
		} else if (aura_style == 2) {
			float flicker = step(0.55, hash21(floor(UV * 180.0) + vec2(floor(t * 18.0), 0.0)));
			anim = 0.55 + 0.65 * flicker;
			col = mix(col, vec3(1.0, 1.0, 0.85), 0.35 * flicker);
		} else if (aura_style == 3) {
			float wave = 0.5 + 0.5 * sin(t * 2.5 + (UV.x + UV.y) * 30.0);
			anim = 0.70 + 0.30 * wave;
			col = mix(col, vec3(0.88, 0.55, 1.0), 0.35 * wave);
		} else {
			anim = 0.80 + 0.20 * sin(t * 1.8);
			col = mix(col, vec3(0.12, 0.05, 0.20), 0.45);
		}
		float alpha = clamp(shaped * aura_color.a * aura_intensity * anim, 0.0, 1.0);
		COLOR = vec4(col * anim, alpha);
	}
}
