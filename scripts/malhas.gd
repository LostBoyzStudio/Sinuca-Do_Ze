extends RefCounted
## Malhas feitas no código que o Godot não tem pronto.
##
## rounded_box: caixa com quinas arredondadas. A ideia é simples: cada face é uma grade cujas
## linhas se concentram perto das bordas; depois cada vértice é "puxado" para a superfície de
## uma caixa menor inflada por uma esfera de raio r (o ponto mais perto na caixa interna + r na
## direção do vértice). O resultado tem sombreado liso nas quinas, e é a quina que pega luz:
## é ela que dá volume (caixa de quina viva fica chapada, desenho de papel).

static var _cache := {}

## size = tamanho total; radius = raio das quinas; seg = fatias em cada quina (4 já fica liso).
static func rounded_box(size: Vector3, radius: float, seg := 4) -> ArrayMesh:
	var key := "%s|%.4f|%d" % [size, radius, seg]
	if _cache.has(key):
		return _cache[key]
	var h := size * 0.5
	var r := minf(radius, minf(h.x, minf(h.y, h.z)) * 0.999)
	var inner := h - Vector3.ONE * r
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Para cada face: eixo normal (n), sinal, e os dois eixos da grade (u, v) em ordem que deixa
	# o triângulo virado para fora.
	var faces := [[0, 1.0, 2, 1], [0, -1.0, 1, 2], [1, 1.0, 0, 2], [1, -1.0, 2, 0], [2, 1.0, 1, 0], [2, -1.0, 0, 1]]
	for f in faces:
		var n: int = f[0]
		var sgn: float = f[1]
		var ua: int = f[2]
		var va: int = f[3]
		var us := _samples(h[ua], inner[ua], r, seg)
		var vs := _samples(h[va], inner[va], r, seg)
		var grid := []
		for i in us.size():
			var row := []
			for j in vs.size():
				var p := Vector3.ZERO
				p[n] = h[n] * sgn
				p[ua] = us[i]
				p[va] = vs[j]
				var q := p.clamp(-inner, inner)
				var d := p - q
				var normal := d.normalized() if d.length() > 0.00001 else Vector3.ZERO
				if normal == Vector3.ZERO:
					normal[n] = sgn
				row.append([q + normal * r, normal, Vector2(us[i] / size[ua] + 0.5, vs[j] / size[va] + 0.5)])
			grid.append(row)
		for i in us.size() - 1:
			for j in vs.size() - 1:
				var a = grid[i][j]
				var b = grid[i + 1][j]
				var c = grid[i + 1][j + 1]
				var d2 = grid[i][j + 1]
				for v in [a, b, c, a, c, d2]:
					st.set_normal(v[1])
					st.set_uv(v[2])
					st.add_vertex(v[0])
	st.generate_tangents()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh

## Coordenadas de um eixo da face: densas nas duas quinas (curva) e uma faixa reta no meio.
static func _samples(half: float, inner: float, r: float, seg: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in seg + 1:
		out.append(-inner - r * cos(PI * 0.5 * k / seg))
	for k in seg + 1:
		out.append(inner + r * sin(PI * 0.5 * k / seg))
	return out
