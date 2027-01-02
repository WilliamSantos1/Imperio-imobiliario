shader_type canvas_item;
render_mode unshaded;

// Recoloração por luminância: preserva detalhes, sombras e iluminação do PNG original
// remapeando a luminância para a paleta do elemento (5 tons, escuro -> claro).
uniform vec4 shadow_color : source_color = vec4(0.16, 0.14, 0.18, 1.0);
uniform vec4 primary_color : source_color = vec4(0.55, 0.22, 0.18, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.85, 0.36, 0.16, 1.0);
uniform vec4 accent_color : source_color = vec4(0.98, 0.68, 0.22, 1.0);
uniform vec4 highlight_color : source_color = vec4(1.0, 0.94, 0.66, 1.0);
uniform float palette_strength : hint_range(0.0, 1.0) = 1.0;
// Tom aplicado somente nesta camada de imagem (independente do elemento).
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float lum = dot(src.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 mapped;
	if (lum < 0.20) {
		mapped = mix(shadow_color.rgb, primary_color.rgb, lum / 0.20);
	} else if (lum < 0.45) {
		mapped = mix(primary_color.rgb, secondary_color.rgb, (lum - 0.20) / 0.25);
	} else if (lum < 0.70) {
		mapped = mix(secondary_color.rgb, accent_color.rgb, (lum - 0.45) / 0.25);
	} else {
		mapped = mix(accent_color.rgb, highlight_color.rgb, clamp((lum - 0.70) / 0.30, 0.0, 1.0));
	}
	// Leve realce de contraste para não achatar os detalhes do sprite.
	mapped *= 0.88 + 0.24 * lum;
	vec3 final_rgb = mix(src.rgb, clamp(mapped, vec3(0.0), vec3(1.0)), palette_strength);
	final_rgb = mix(final_rgb, tint_color.rgb, tint_amount);
	COLOR = vec4(final_rgb, src.a);
}
