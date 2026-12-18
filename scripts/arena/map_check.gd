class_name MapCheck
extends RefCounted
## Confere a tabela de um mapa sem montar nada: peças em cima da outra, peça encostada no muro,
## brecha tapada, espaço livre onde o soldado nasce e modelo que não existe.
## Usado pelo teste automático (tools/tests/test_mapas.gd) e pela ferramenta tools/mapa_check.gd.

const FOLGA_ENTRE_PECAS := 0.6 # duas peças não podem ficar coladas: o zumbi tem que passar
const FOLGA_MURO := 1.2
const RAIO_NASCIMENTO := 4.5 # espaço livre em volta de onde o soldado começa
const PROFUNDIDADE_BRECHA := 6 # quantos metros para dentro a boca da brecha tem que estar livre

## Lista dos problemas do mapa (vazia = tudo certo).
## Confere as tabelas de um mapa sem mexer no mapa que está em uso.
static func problems(id: String) -> Array[String]:
	var antes := ArenaLayout.map_id()
	var falhas := _problems(id)
	ArenaLayout.use(antes)
	return falhas

static func _problems(id: String) -> Array[String]:
	ArenaLayout.use(id)
	var out: Array[String] = []
	out.append_array(_pieces(id))
	out.append_array(_gates(id))
	out.append_array(_spawn(id))
	out.append_array(_models(id))
	return out

## Duas peças com colisão não podem se sobrepor, nem encostar no muro.
static func _pieces(id: String) -> Array[String]:
	var out: Array[String] = []
	var obs: Array = ArenaLayout.obstacles()
	var limite := ArenaLayout.HALF_SIZE
	for i in obs.size():
		var a: Dictionary = obs[i]
		var pa: Vector3 = a["pos"]
		var ra := ArenaLayout.footprint_radius(a)
		if maxf(absf(pa.x), absf(pa.z)) + ra > limite - FOLGA_MURO:
			out.append("%s: %s encosta no muro" % [id, a["id"]])
		for j in range(i + 1, obs.size()):
			if _touching(a, obs[j]):
				out.append("%s: %s e %s se encostam" % [id, a["id"], obs[j]["id"]])
	return out

## A boca de cada brecha tem que ficar livre: é por ali que a horda entra.
static func _gates(id: String) -> Array[String]:
	var out: Array[String] = []
	for g in ArenaLayout.gate_list():
		var dir: Vector3 = g["dir"]
		for passo in range(1, PROFUNDIDADE_BRECHA + 1):
			if ArenaLayout.is_blocked((g["pos"] as Vector3) + dir * float(passo), 0.5):
				out.append("%s: brecha do lado %s está tapada" % [id, g["lado"]])
				break
	return out

## O soldado precisa de um círculo livre em volta de onde nasce.
static func _spawn(id: String) -> Array[String]:
	var centro := ArenaLayout.spawn_point()
	for volta in 24:
		var a := TAU * volta / 24.0
		for r in [1.0, 2.0, 3.0, 4.0, RAIO_NASCIMENTO]:
			var p: Vector3 = centro + Vector3(cos(a) * r, 0, sin(a) * r)
			if ArenaLayout.is_blocked(p, 0.0):
				return ["%s: tem peça onde o soldado nasce (%.1f, %.1f)" % [id, p.x, p.z]]
	return []

## Todo modelo citado na tabela tem que existir.
static func _models(id: String) -> Array[String]:
	var out: Array[String] = []
	var refs: Array[String] = []
	for row in ArenaLayout.pieces():
		refs.append(row["modelo"])
	for row in ArenaLayout.posts():
		refs.append(row["modelo"])
	for row in ArenaLayout.scenery():
		refs.append(row["modelo"])
	for r in refs:
		if not ArenaProps.exists(r):
			out.append("%s: modelo não encontrado: %s" % [id, r])
	return out

## Verdadeiro se as pegadas das duas peças chegam a menos de FOLGA_ENTRE_PECAS uma da outra.
## Testa por amostragem: cobre caixa girada e cilindro sem conta de geometria.
static func _touching(a: Dictionary, b: Dictionary) -> bool:
	for p in samples(a):
		if ArenaLayout.in_footprint(b, p, FOLGA_ENTRE_PECAS):
			return true
	for p in samples(b):
		if ArenaLayout.in_footprint(a, p, FOLGA_ENTRE_PECAS):
			return true
	return false

## Pontos espalhados pela pegada de uma peça (grade de 0,5 m, em coordenadas do mundo).
static func samples(o: Dictionary) -> Array[Vector3]:
	var c: Vector3 = o["pos"]
	var s: Vector3 = o.get("tamanho", Vector3.ZERO)
	var rad := deg_to_rad(float(o["rot_y"]))
	var cilindro: bool = o.get("forma", "box") == "cilindro"
	var ez: float = s.x if cilindro else s.z
	var out: Array[Vector3] = []
	var nx := maxi(2, ceili(s.x / 0.5))
	var nz := maxi(2, ceili(ez / 0.5))
	for ix in nx + 1:
		for iz in nz + 1:
			var local := Vector2(
				lerpf(-s.x / 2.0, s.x / 2.0, float(ix) / nx),
				lerpf(-ez / 2.0, ez / 2.0, float(iz) / nz))
			if cilindro and local.length() > s.x / 2.0:
				continue
			local = local.rotated(-rad)
			out.append(Vector3(c.x + local.x, 0, c.z + local.y))
	return out

## Verdadeiro se dá para entrar por esse ponto do muro e andar bem para dentro (sugestões).
static func corridor_free(lado: String, onde: float, folga := 0.8) -> bool:
	var dir := ArenaLayout.gate_inward(lado)
	var base := ArenaLayout.gate_point({"lado": lado, "onde": onde})
	for passo in range(0, PROFUNDIDADE_BRECHA + 2):
		if ArenaLayout.is_blocked(base + dir * float(passo), folga):
			return false
	return true

## Verdadeiro se não há nada dentro do círculo (centro, raio).
static func circle_free(centro: Vector3, raio: float) -> bool:
	if ArenaLayout.is_blocked(centro, 0.0):
		return false
	for volta in 16:
		var a := TAU * volta / 16.0
		for r in [raio * 0.5, raio]:
			if ArenaLayout.is_blocked(centro + Vector3(cos(a) * r, 0, sin(a) * r), 0.0):
				return false
	return true
