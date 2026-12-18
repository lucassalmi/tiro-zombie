class_name ArenaFence
extends RefCounted
## A cerca de arame em cima dos muros, em volta da arena toda. Cada vão tem um poste só, no começo, e a tela até a ponta
## solta, onde o vão seguinte põe o poste dele. Os postes de luz valem como poste da cerca (um trecho termina neles e outro
## começa neles) e os cantos do muro também. Tudo numa `MultiMeshInstance3D` só, sem sombra e sem colisão (o tiro já bate
## no muro, que é mais alto). O modelo é o do pacote `cerca-arame`, pelo `PostoKit.fence_span()`.

const NODE_NAME := "Fence"
const LINE := ArenaLayout.HALF_SIZE + ArenaLayout.WALL_THICKNESS / 2.0 # o meio do topo do muro
const NATURAL_LENGTH := 2.63 # do poste até a ponta da tela, em metros (o teste confere com o modelo)
const POST_SINK := 0.02 # o poste entra um pouco no topo do muro, senão fica flutuando
const ANCHOR_HEIGHT := ArenaLayout.WALL_HEIGHT + 1.1 # o meio da cerca, onde se mede a inclinação do poste de luz
const LAMP_ON_LINE := 0.01 # a distância máxima da linha do muro para um poste de luz contar como estando nela

## Os 4 lados, num sentido só: assim a ponta do arame e a inclinação dos postes ficam para fora da arena.
const CORNERS: Array[Vector3] = [
	Vector3(LINE, ArenaLayout.WALL_HEIGHT, -LINE), Vector3(-LINE, ArenaLayout.WALL_HEIGHT, -LINE),
	Vector3(-LINE, ArenaLayout.WALL_HEIGHT, LINE), Vector3(LINE, ArenaLayout.WALL_HEIGHT, LINE),
]

## Os vãos, na ordem da volta: cada um com o poste em "from" e a ponta da tela em "to" (os dois à altura do topo do muro).
static func spans() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side in CORNERS.size():
		var anchors := _side_anchors(CORNERS[side], CORNERS[(side + 1) % CORNERS.size()])
		for i in anchors.size() - 1:
			out.append_array(_run(anchors[i], anchors[i + 1]))
	return out

## Onde um poste de luz segura a cerca: o centro dele na altura do meio da cerca (ele pode estar inclinado), à altura do muro.
static func lamp_anchor(row: Dictionary) -> Vector3:
	var pole := Basis(Vector3.UP, deg_to_rad(row["rot_y"])) * Basis(Vector3.RIGHT, deg_to_rad(row["tilt_deg"])) * Vector3.UP * ANCHOR_HEIGHT
	var centre: Vector3 = (row["pos"] as Vector3) + pole
	return Vector3(centre.x, ArenaLayout.WALL_HEIGHT, centre.z)

## O giro de um vão: o comprimento (+Z do modelo) vai de "from" para "to" e a inclinação do modelo (-X) fica do lado de fora.
static func span_basis(from: Vector3, to: Vector3) -> Basis:
	var d := to - from
	return Basis(Vector3.UP, atan2(d.x, d.z))

## O lugar de um vão no mundo, com a tela esticada ou encolhida para chegar na ponta; `local` vem do `PostoKit.fence_span()`.
static func instance_transform(span: Dictionary, local: Transform3D) -> Transform3D:
	var from: Vector3 = span["from"]
	var length := Vector2(span["to"].x - from.x, span["to"].z - from.z).length()
	var basis := span_basis(from, span["to"]).scaled_local(Vector3(1.0, 1.0, length / NATURAL_LENGTH))
	return Transform3D(basis, from + Vector3.DOWN * POST_SINK) * local

static func build() -> MultiMeshInstance3D:
	var all := spans()
	var piece := PostoKit.fence_span()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = piece["mesh"]
	multi.instance_count = all.size()
	for i in all.size():
		multi.set_instance_transform(i, instance_transform(all[i], piece["local"]))
	var fence := MultiMeshInstance3D.new()
	fence.name = NODE_NAME
	fence.multimesh = multi
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return fence

## Os pontos de um lado: o canto de onde ele sai, os postes de luz que estão nele (na ordem) e o canto onde ele acaba.
static func _side_anchors(a: Vector3, b: Vector3) -> Array[Vector3]:
	var along := b - a
	var found: Array[Dictionary] = []
	for row in ArenaLayout.POSTS:
		var p: Vector3 = row["pos"]
		var t := (p - a).dot(along) / along.length_squared()
		var off := Vector2(p.x - (a.x + along.x * t), p.z - (a.z + along.z * t)).length()
		if off < LAMP_ON_LINE and t > 0.0 and t < 1.0:
			found.append({"t": t, "at": lamp_anchor(row)})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["t"] < y["t"])
	var out: Array[Vector3] = [a]
	for f in found:
		out.append(f["at"])
	out.append(b)
	return out

## Um trecho entre dois postes: vãos de tamanho igual, o mais perto possível do tamanho do modelo.
static func _run(a: Vector3, b: Vector3) -> Array[Dictionary]:
	var count := maxi(1, roundi(a.distance_to(b) / NATURAL_LENGTH))
	var out: Array[Dictionary] = []
	for i in count:
		out.append({"from": a.lerp(b, float(i) / count), "to": a.lerp(b, float(i + 1) / count)})
	return out
