// Sombra de contato pintada no chão: o celular (renderizador Mobile) não tem oclusão de ambiente,
// então a gente pinta a sombra que o objeto faz onde encosta no chão.
// A malha é um plano 1x1. A escala X/Z do nó é o tamanho da BASE do objeto, em metros; a sombra
// fica escura na borda da base e some "espalha" metros para fora (o plano estica sozinho).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

instance uniform float forca : hint_range(0.0, 1.0) = 0.75; // escuridão junto da base
instance uniform float espalha : hint_range(0.02, 1.0) = 0.22; // até onde a sombra vai, em metros
instance uniform float redonda : hint_range(0.0, 1.0) = 0.0; // 0 = base quadrada, 1 = redonda
uniform vec3 cor : source_color = vec3(0.09, 0.05, 0.03); // sombra quente de boteco, não cinza

varying vec2 p; // ponto do plano, em metros, a partir do centro
varying vec2 meia; // metade da base, em metros

void vertex() {
	meia = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * 0.5;
	p = VERTEX.xz * meia * 2.0 + sign(VERTEX.xz) * espalha;
	VERTEX.xz = p / (meia * 2.0);
	VERTEX.y += 0.004; // um fio acima do chão, sem piscar junto com ele
}

void fragment() {
	float r = mix(min(0.04, min(meia.x, meia.y)), min(meia.x, meia.y), redonda);
	vec2 q = abs(p) - meia + r;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; // < 0 = embaixo do objeto
	float a = 1.0 - clamp(d / espalha, 0.0, 1.0);
	ALBEDO = cor;
	ALPHA = forca * a * a;
}
