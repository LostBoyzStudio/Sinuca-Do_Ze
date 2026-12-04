// Faixa de sombra numa quina (parede com chão, balcão com chão). O lado -Z do plano encosta na
// quina: ali a sombra é mais escura, e some até o lado +Z.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float forca : hint_range(0.0, 1.0) = 0.6;
uniform vec3 cor : source_color = vec3(0.09, 0.05, 0.03);

varying float t; // 0 na quina, 1 na outra ponta da faixa

void vertex() {
	t = VERTEX.z + 0.5;
}

void fragment() {
	float a = 1.0 - t;
	ALBEDO = cor;
	ALPHA = forca * a * a * a;
}
