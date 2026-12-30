shader_type canvas_item;
render_mode unshaded;

// Camada de textura: desenha um padrão (procedural ou PNG próprio) por cima do sprite
// recolorido, usando apenas a silhueta (alfa) do PNG original. O padrão é neutro (claro/escuro)
// para combinar com qualquer paleta de elemento sem substituí-la.
uniform float texture_intensity : hint_range(0.0, 1.0) = 0.6;
uniform float texture_scale : hint_range(0.25, 4.0) = 1.0;
uniform int pattern_style = 0; // 0 escamas, 1 pelagem, 2 cristal, 3 rochas, 4 metal, 5 manchas
uniform bool use_pattern_texture = false;
uniform sampler2D pattern_texture : repeat_enable, filter_linear;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float procedural_pattern(vec2 uv, int style) {
	if (style == 0) {
		// Escamas: malha de arcos sobrepostos.
		float sx = sin(uv.x * 70.0 + sin(uv.y * 38.0) * 1.8);
		float sy = sin(uv.y * 56.0);
		return clamp(smoothstep(-0.35, 0.75, abs(sx) * abs(sy)), 0.0, 1.0);
	}
	if (style == 1) {
		// Pelagem: fios direcionais com ruído.
		float n = value_noise(uv * 16.0);
		float strands = 0.5 + 0.5 * sin(uv.x * 135.0 + n * 6.5);
		return clamp(n * 0.45 + strands * 0.55, 0.0, 1.0);
	}
	if (style == 2) {
		// Cristal: facetas poligonais com bordas claras.
		vec2 g = uv * 11.0;
		vec2 id = floor(g);
		vec2 f = fract(g);
		float h = hash21(id);
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float diag = abs(f.x - f.y);
		float facet = step(0.10, edge) * step(0.06, diag);
		return clamp(facet * (0.35 + 0.65 * h), 0.0, 1.0);
	}
	if (style == 3) {
		// Rochas: manchas irregulares de baixa frequência.
		float n = value_noise(uv * 7.0) * 0.6 + value_noise(uv * 15.0) * 0.4;
		return smoothstep(0.34, 0.68, n);
	}
	if (style == 4) {
		// Metal: escovado horizontal com brilho diagonal.
		float brushed = 0.5 + 0.5 * sin(uv.y * 170.0 + value_noise(uv * vec2(4.0, 22.0)) * 2.5);
		float sheen = smoothstep(0.25, 0.85, 0.5 + 0.5 * sin((uv.x + uv.y) * 6.0));
		return clamp(brushed * 0.55 + sheen * 0.45, 0.0, 1.0);
	}
	// Manchas: pintas circulares espalhadas por grade.
	vec2 g = uv * 9.0;
	vec2 id = floor(g);
	vec2 f = fract(g);
	vec2 center = vec2(hash21(id + vec2(1.3, 4.1)), hash21(id + vec2(7.7, 2.9)));
	float d = length(f - center);
	return 1.0 - smoothstep(0.12, 0.34, d);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec2 pattern_uv = UV * max(texture_scale, 0.01);
	float p = 0.5;
	if (use_pattern_texture) {
		p = texture(pattern_texture, pattern_uv).r;
	} else {
		p = procedural_pattern(pattern_uv, pattern_style);
	}
	vec3 overlay = mix(vec3(0.05, 0.05, 0.07), vec3(1.0, 0.97, 0.90), smoothstep(0.25, 0.75, p));
	float alpha = clamp(src.a * texture_intensity * 0.55, 0.0, 1.0);
	COLOR = vec4(overlay, alpha);
}
